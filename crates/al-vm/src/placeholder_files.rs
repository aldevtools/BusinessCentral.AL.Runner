//! The DotNet `System.IO.File.Delete` of a file that holds a placeholder report output, and the session facts about a path
//! that its gate needs. The marks themselves are
//! `Session::render_pending_files` (`ctx.rs`).
//!
//! The delete runs for one call sequence only, the one al-language-onprem/reports/layouts-saveas/HtmlServerFileRoundTrip.al
//! pins (the delete answers Yes and the file is gone, :186-187):
//!
//! 1. `Report.SaveAs` of a report whose default layout is a Word layout, as Html or Pdf, into a stream (:51, :85, :164, :225);
//! 2. the export, File Management.InstreamExportToServerFile or BLOBExportToServerFile on a path that has no file (:160,
//!    :201-204; by hand :314-318): `WriteMode(true)`, `Create(Name)`, one `CreateOutStream`, `CopyStream`, `Close`;
//! 3. the import, File Management.BLOBImportFromServerFile (:139; by hand :322-326): `Open(Name)`, one `CreateInStream`,
//!    `CopyStream`, `Close`;
//! 4. File Management.DeleteServerFile (:149): `Exists`, then the DotNet delete.
//!
//! [`Session::dotnet_delete_placeholder_file`] is the one gate. It requires each fact by equality; every other file that
//! holds a placeholder refuses there, as on main.
//!
//! Every call that reaches a fact kept here:
//!
//! | Call | `chain` of the path | `open` of the path |
//! |---|---|---|
//! | `File.Create` | ended (`Ctx::fs_write` empties the file) | +1 (`Ctx::fs_opened`) |
//! | `File.Open` | kept | +1 (`Ctx::fs_opened`) |
//! | `File.CreateTempFile` | none: a temporary file is not on the host file system | none |
//! | `File.CreateOutStream`, `CreateInStream` | none; counted in the handle (`al_builtins::file::FileHandle`) | none |
//! | `File.WriteMode`, `TextMode` | none; read from the handle at its `Close` | none |
//! | `File.Close` of a writable handle | ended by its write, then `Exported` when the handle is [`EXPORT`] and the file holds a placeholder | -1 |
//! | `File.Close` of a read-only handle | `Exported` to `Imported` when the handle is [`IMPORT`]; any other handle, or a second import, ends it | -1 |
//! | `File.Erase`, `File.Rename` (its remove) | ended (`Ctx::fs_remove`) | kept |
//! | `File.Copy`, `File.Rename` onto the path | ended (`Ctx::fs_write`); from a placeholder file both stop at the read, as on main | kept |
//! | a rendering save, a DotNet document save, the request page's SaveAsXml files to the path | ended ([`PlaceholderFiles::written`]) | kept |
//! | the measured DotNet delete | ended | kept (it is 0) |
//! | a File variable that leaves scope while open | kept | kept: the path counts as held for the rest of the session |
//! | `Clear` of a File variable | refused before this module (`Clear of a File value`) | |
//! | end of the test | kept, as the files and their marks are: the facts live as long as the session's file system | kept |
//!
//! A path that stays counted as held only refuses a later DotNet delete of a placeholder file at that path.
//!
//! Besides, the paths whose bytes the session wrote itself with content it knows (`own_written`, al-runner issue 9139),
//! by their exact spelling and a fingerprint of the bytes they hold (no key folds every spelling the host gives one file):
//! set by `Ctx::fs_write` (`File.Create`, a `File.Close` of a buffer with no mark) and
//! kept by a byte copy from such a path (`File.Copy`, `File.Rename`: `Ctx::fs_write_moved`); every call that ends `chain`
//! above ends it too, for every spelling that folds to the same key, and so do a `File.Close` of a buffer that carries a
//! mark that is no placeholder's, a file a report save or a .NET workbook writer wrote (`Ctx::fs_write_moved` with no source),
//! the DotNet `System.IO.File.Delete` of any file and `System.IO.Directory.Delete` (for every path under the folder).
//! `Session::outside_output_mark` reads it.

use std::collections::HashMap;
use std::hash::{DefaultHasher, Hash, Hasher};
use std::sync::Arc;

use al_builtins::file::FileHandle;
use al_builtins::native::Signal;
use al_builtins::placeholder_output as po;

use crate::Session;
use crate::ctx::pending_key;
use crate::report_placeholder::Format;

/// The handle of File Management.InstreamExportToServerFile and BLOBExportToServerFile at its `Close`
/// (HtmlServerFileRoundTrip.al:160, :204, :314-318).
const EXPORT: FileHandle = FileHandle {
    created: true,
    new_file: true,
    encoding_given: false,
    write_mode: true,
    text_mode: false,
    out_streams: 1,
    in_streams: 0,
};

/// The handle of File Management.BLOBImportFromServerFile at its `Close` (HtmlServerFileRoundTrip.al:139, :322-326). Whether
/// the stream was read is not a fact of the handle.
const IMPORT: FileHandle = FileHandle {
    created: false,
    new_file: false,
    encoding_given: false,
    write_mode: false,
    text_mode: false,
    out_streams: 0,
    in_streams: 1,
};

/// How far the measured sequence has come on a path.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Chain {
    /// An [`EXPORT`] handle wrote a placeholder to the file and closed; nothing wrote the path since.
    Exported,
    /// Then one [`IMPORT`] handle opened and closed.
    Imported,
}

/// The length and a 64-bit hash of the bytes an own write left in a file ([`PlaceholderFiles::is_own`]). Per process: the
/// hasher's keys are fixed, and the fingerprint is never stored past the session.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
struct Fingerprint {
    len: usize,
    hash: u64,
}

impl Fingerprint {
    fn of(bytes: &[u8]) -> Fingerprint {
        let mut h = DefaultHasher::new();
        bytes.hash(&mut h);
        Fingerprint {
            len: bytes.len(),
            hash: h.finish(),
        }
    }

    /// Whether `bytes` have this fingerprint; the length first, so a read of another length hashes nothing.
    fn matches(self, bytes: &[u8]) -> bool {
        self.len == bytes.len() && self == Fingerprint::of(bytes)
    }
}

/// Per session. Paths by the key of `ctx::pending_key`.
#[derive(Debug, Default)]
pub(crate) struct PlaceholderFiles {
    chain: HashMap<String, Chain>,
    /// AL Files open on a path and not closed yet (every `File.Create` and `File.Open`, whatever the file holds).
    open: HashMap<String, usize>,
    /// Per placeholder mark: whether every rendering save of this session that gave the mark was of a report whose default
    /// layout is a Word layout. The mark names the report by name only, so two reports of one name are told apart here.
    word_layout: HashMap<Arc<str>, bool>,
    /// Paths whose bytes this session wrote itself with content it knows ([`PlaceholderFiles::wrote_own`]), or copied from
    /// such a path ([`PlaceholderFiles::moved`]), with the [`Fingerprint`] of those bytes. A placeholder's header at their
    /// start is AL's own text, not a report output an earlier session or another process wrote (al-runner issue 9139;
    /// `Session::outside_output_mark`). Each path as AL code spelled it, not by the key above: the in-memory file system
    /// tells apart paths that differ in case or separator, so another spelling may name another file. Which spellings name
    /// one file is the host's (the disk file system also strips a leading `\` and drops `.` parts and extra separators;
    /// Windows adds more), so no key here clears every spelling of a file: the fingerprint does, as a write through any
    /// other spelling leaves other bytes ([`PlaceholderFiles::is_own`]).
    own_written: HashMap<String, Fingerprint>,
}

impl PlaceholderFiles {
    /// Holds what a new session holds (`install_left.rs`). Every field is named: a new one does not compile here until
    /// it is decided. `own_written` is not held to it: a session that does not know a path as its own only reads a file that
    /// starts with a placeholder's header as written outside it, and refuses its content, as main did.
    pub(crate) fn as_new(&self) -> bool {
        let PlaceholderFiles {
            chain,
            open,
            word_layout,
            own_written: _,
        } = self;
        chain.is_empty() && open.is_empty() && word_layout.is_empty()
    }

    /// A rendering save wrote a placeholder with `mark` for a report whose default layout is of `layout_kind`.
    pub(crate) fn saved(&mut self, mark: &Arc<str>, layout_kind: &str) {
        let word = layout_kind == "word";
        self.word_layout
            .entry(mark.clone())
            .and_modify(|w| *w &= word)
            .or_insert(word);
    }

    /// Something wrote or removed the file at `path`: the sequence ends there, and the path is no longer known as the
    /// session's own until [`PlaceholderFiles::wrote_own`] or [`PlaceholderFiles::moved`] says so again.
    pub(crate) fn written(&mut self, path: &str) {
        if self.chain.is_empty() && self.own_written.is_empty() {
            return;
        }
        let key = pending_key(path);
        self.forget(|k| k == key);
    }

    /// `System.IO.Directory.Delete` removed the folder `dir` and what is in it: as [`PlaceholderFiles::written`] for every
    /// path under it.
    pub(crate) fn removed_dir(&mut self, dir: &str) {
        let under = format!("{}/", pending_key(dir).trim_end_matches('/'));
        self.forget(|k| k.starts_with(&under));
    }

    /// Ends `chain` and own for every path whose key `gone` matches. For own this clears the spellings that fold to the
    /// key; a spelling of the same file that folds otherwise keeps its entry, and [`PlaceholderFiles::is_own`] refuses it
    /// by its fingerprint.
    fn forget(&mut self, gone: impl Fn(&str) -> bool) {
        self.chain.retain(|k, _| !gone(k));
        self.own_written.retain(|p, _| !gone(&pending_key(p)));
    }

    /// AL code wrote `bytes`, content it knows, to `path` (`Ctx::fs_write`). Bytes that start with a whole placeholder image
    /// are not own: a placeholder save over them through another spelling would leave the same bytes
    /// (`report_placeholder::starts_with_image`); they read as on main.
    pub(crate) fn wrote_own(&mut self, path: &str, bytes: &[u8]) {
        self.written(path);
        if crate::report_placeholder::starts_with_image(bytes) {
            return;
        }
        self.own_written.insert(path.to_string(), Fingerprint::of(bytes));
    }

    /// `bytes`, a byte copy of the file at `from`, were written to `to`, or bytes from no file AL code knows when `from` is
    /// `None` (`Ctx::fs_write_moved`): `to` is the session's own when `from` was, with those bytes.
    pub(crate) fn moved(&mut self, from: Option<&str>, to: &str, bytes: &[u8]) {
        let own = from
            .and_then(|f| self.own_written.get(f).copied())
            .filter(|fp| fp.matches(bytes));
        self.written(to);
        if let Some(fp) = own {
            self.own_written.insert(to.to_string(), fp);
        }
    }

    /// Whether the session wrote `bytes`, the bytes now in the file at `path`, itself, with content it knows: `path` is
    /// spelled exactly as the own write spelled it, and `bytes` are the bytes that write left there.
    pub(crate) fn is_own(&self, path: &str, bytes: &[u8]) -> bool {
        self.own_written.get(path).is_some_and(|fp| fp.matches(bytes))
    }

    pub(crate) fn opened(&mut self, path: &str) {
        *self.open.entry(pending_key(path)).or_default() += 1;
    }

    /// `File.Close` closed `handle` on `path`, after its write; `holds_placeholder` is whether the file holds a placeholder
    /// now.
    pub(crate) fn closed(&mut self, path: &str, handle: &FileHandle, holds_placeholder: bool) {
        let key = pending_key(path);
        if let Some(n) = self.open.get_mut(&key) {
            *n -= 1;
            if *n == 0 {
                self.open.remove(&key);
            }
        }
        let next = match self.chain.get(&key) {
            None if *handle == EXPORT && holds_placeholder => Some(Chain::Exported),
            Some(Chain::Exported) if *handle == IMPORT => Some(Chain::Imported),
            _ => None,
        };
        match next {
            Some(step) => self.chain.insert(key, step),
            None => self.chain.remove(&key),
        };
    }
}

impl Session {
    /// DotNet `System.IO.File.Delete` of a file that holds a placeholder report output: `Ok(true)` when it was one and the
    /// delete may go on, `Ok(false)` when the path holds none. Only the sequence of the module comment runs
    /// (HtmlServerFileRoundTrip.al:149 with :186-187); every other file holding a placeholder refuses.
    pub(crate) fn dotnet_delete_placeholder_file(&mut self, path: &str) -> Result<bool, Signal> {
        let Some(mark) = self.placeholder_file_mark(path) else {
            return Ok(false);
        };
        let key = pending_key(path);
        // Html and Pdf (HtmlServerFileRoundTrip.al:164, :225), and the bytes the stream copy alone leaves in the file.
        let format = match () {
            () if po::is_html(&mark) => Some(Format::Html),
            () if po::is_pdf(&mark) => Some(Format::Pdf),
            () => None,
        };
        let measured = format.is_some_and(|f| self.host.files.read(path) == Some(f.bytes()))
            // The report's default layout is a Word layout (:51).
            && self.placeholder_files.word_layout.get(&mark) == Some(&true)
            // One export to a new file, then one import (:160, :139).
            && self.placeholder_files.chain.get(&key) == Some(&Chain::Imported)
            // Every AL File that opened the path closed it (:318, :326).
            && !self.placeholder_files.open.contains_key(&key);
        if !measured {
            return Err(refusal(&mark));
        }
        self.placeholder_files.written(path);
        Ok(self.forget_placeholder_file(path))
    }
}

fn refusal(mark: &Arc<str>) -> Signal {
    let mark = al_builtins::rendered_text::shown(mark);
    Signal::unsupported(format!(
        "DotNet System.IO.File.Delete of a file holding {mark}: only the Html or Pdf of a Word layout report that one File \
         wrote to a new file from a stream copy and one File then opened with an InStream, both closed, is measured"
    ))
}

#[cfg(test)]
mod tests {
    use super::*;
    use al_builtins::native::Signal;
    use al_builtins::rendered_text::html_mark;

    /// A placeholder's header and one byte more: AL text, not a whole placeholder image.
    const HEAD: &[u8] = b"<!DOCTYPE html>\n<html><head><meta charset=\"utf-8\"><title></title>x";

    fn why(s: Signal) -> String {
        match s {
            Signal::Unsupported(w) => w.to_string(),
            other => panic!("not a refusal: {other:?}"),
        }
    }

    /// A path is the session's own after a write of known content, and after a byte copy from an own path; any other write
    /// to it, a copy from another path or a removal ends that (al-runner issue 9139). Own is the exact path: the host file
    /// systems tell paths apart by case and separator (review of draft PR 9561, HIGH-1); a write or removal clears every path
    /// that folds the same way.
    #[test]
    fn own_paths_follow_writes_and_copies() {
        const B: &[u8] = b"own";
        let mut f = PlaceholderFiles::default();
        f.wrote_own("a.html", B);
        assert!(f.is_own("a.html", B));
        assert!(!f.is_own("A.HTML", B));
        f.moved(Some("a.html"), "dir\\b.html", B);
        assert!(f.is_own("dir\\b.html", B));
        assert!(!f.is_own("dir/b.html", B));
        f.moved(Some("outside.html"), "dir\\b.html", B);
        assert!(!f.is_own("dir\\b.html", B));
        f.moved(Some("outside.html"), "outside.html", B);
        assert!(!f.is_own("outside.html", B));
        f.wrote_own("c.html", B);
        f.moved(None, "c.html", B);
        assert!(!f.is_own("c.html", B));
        f.wrote_own("TEMP\\x.html", B);
        f.wrote_own("TEMP/X.HTML", B);
        f.written("temp/x.html");
        assert!(!f.is_own("TEMP\\x.html", B) && !f.is_own("TEMP/X.HTML", B));
        f.wrote_own("dir/d.html", B);
        f.wrote_own("DIR\\sub\\e.html", B);
        f.wrote_own("dir2/f.html", B);
        f.removed_dir("Dir\\");
        assert!(!f.is_own("dir/d.html", B) && !f.is_own("DIR\\sub\\e.html", B));
        assert!(f.is_own("dir2/f.html", B));
        f.written("a.html");
        assert!(!f.is_own("a.html", B));
        assert!(f.as_new());
    }

    /// `File.Close` of a File whose buffer carries a mark that is no placeholder's (here the report name a Discard save of
    /// an ADR-040 allow-listed report sets) writes bytes AL code does not know: the path is not the session's own, so a
    /// placeholder's header in it still refuses its content, as on main (review of draft PR 9561, MED-1). Without a mark the
    /// path is own.
    #[test]
    fn a_close_of_a_marked_buffer_writes_no_own_file() {
        use al_builtins::native::Ctx;
        let close = al_builtins::file::native_for(&al_builtins::signature::Signature {
            receiver: "File".into(),
            name: "Close".into(),
            instance: true,
            params: vec![],
            ret: String::new(),
            ret_optional: false,
            since: None,
        })
        .expect("File.Close");
        let html = HEAD.to_vec();
        for (mark, own) in [(Some("Post Inventory Cost to G/L"), false), (None, true)] {
            let mut s = crate::session_fields::tests::session();
            let blob = al_builtins::stream::new_blob();
            {
                let mut b = blob.borrow_mut();
                b.file = true;
                b.bytes = html.clone();
                b.written = true;
                b.render_pending = mark.map(Arc::from);
            }
            let state = al_builtins::file::FileState {
                name: "d.html".into(),
                blob,
                open: true,
                writable: true,
                write_mode: true,
                ..Default::default()
            };
            let mut file = al_builtins::value::Value::Library(
                al_builtins::library_kind::LibraryKind::File,
                std::rc::Rc::new(std::cell::RefCell::new(al_builtins::value::LibraryValue::File(state))),
            );
            close(&mut s, Some(&mut file), &mut []).expect("closed");
            assert_eq!(s.placeholder_files.is_own("d.html", &html), own, "mark {mark:?}");
            assert_eq!(s.fs_read("d.html").is_ok(), own, "mark {mark:?}");
        }
    }

    /// Own holds only for the bytes the own write left at the path: a disk file system gives one file to spellings the
    /// folded key tells apart (`\TEMP\x.html` and `TEMP\x.html`, `./x.html` and `x.html`), so a placeholder written under
    /// the other spelling is read as written outside this session, as on main (review of draft PR 9561, round 2). An own
    /// write of a whole placeholder image is not own: a placeholder written over it leaves the same bytes.
    #[test]
    fn own_holds_only_for_the_bytes_the_own_write_left() {
        use al_builtins::native::Ctx;
        let image = Format::Html.bytes();
        let head = HEAD.to_vec();
        let mut s = crate::session_fields::tests::session();
        s.fs_write("\\TEMP\\x.html", &head).expect("written");
        assert_eq!(s.outside_output_mark("\\TEMP\\x.html", &head), None);
        // Another spelling of the same disk file wrote the placeholder; the folded key does not clear `\TEMP\x.html`.
        s.placeholder_files.written("TEMP/x.html");
        assert!(s.outside_output_mark("\\TEMP\\x.html", &image).is_some());
        s.fs_write("./y.html", &head).expect("written");
        s.fs_write_moved(Some("./y.html"), "./z.html", &head).expect("copied");
        assert_eq!(s.outside_output_mark("./z.html", &head), None);
        assert!(s.outside_output_mark("./z.html", &image).is_some());
        s.fs_write("img.html", &image).expect("written");
        assert!(s.outside_output_mark("img.html", &image).is_some());
        let mut longer = image.clone();
        longer.extend_from_slice(b"more");
        s.fs_write("img2.html", &longer).expect("written");
        assert!(s.outside_output_mark("img2.html", &longer).is_some());
    }

    /// The Delete refusal names an Html placeholder without its process-wide render number, like every other refusal
    /// (review of draft PR 8614, LOW-1).
    #[test]
    fn the_delete_refusal_is_the_same_for_every_render_number() {
        let want = why(refusal(&html_mark("RX Word Default", None)));
        assert_eq!(why(refusal(&html_mark("RX Word Default", Some(1)))), want);
        assert_eq!(why(refusal(&html_mark("RX Word Default", Some(56)))), want);
    }
}
