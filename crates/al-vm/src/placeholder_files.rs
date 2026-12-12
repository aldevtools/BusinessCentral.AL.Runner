//! The DotNet `System.IO.File.Delete` of a file that holds a placeholder report output, and the session facts about a path
//! that its gate needs. The marks themselves are
//! `Session::render_pending_files` (`ctx.rs`).
//!
//! The delete runs for one call sequence only, the one corpus:"LT HSF Round Trip"
//! pins (the delete answers Yes and the file is gone, corpus:"LT HSF Round Trip"/HSF_Html_TempBlobToServerFile_RoundTrip):
//!
//! 1. `Report.SaveAs` of a report whose default layout is a Word layout, as Html or Pdf, into a stream (corpus:report:"LT HSF Word Rpt", corpus:"LT HSF Round Trip"/TrySave, corpus:"LT HSF Round Trip"/HSF_Html_TempBlobToServerFile_RoundTrip, corpus:"LT HSF Round Trip"/HSF_Pdf_TempBlobToServerFile_RoundTrip);
//! 2. the export, File Management.InstreamExportToServerFile or BLOBExportToServerFile on a path that has no file (corpus:"LT HSF Round Trip"/TempBlobToServerFile,
//!    corpus:"LT HSF Round Trip"/HSF_Html_BLOBExportToServerFile_RoundTrip; by hand corpus:"LT HSF Round Trip"/HSF_Html_ByHandWithFile_RoundTrip): `WriteMode(true)`, `Create(Name)`, one `CreateOutStream`, `CopyStream`, `Close`;
//! 3. the import, File Management.BLOBImportFromServerFile (corpus:"LT HSF Round Trip"/ImportFacts; by hand corpus:"LT HSF Round Trip"/HSF_Html_ByHandWithFile_RoundTrip): `Open(Name)`, one `CreateInStream`,
//!    `CopyStream`, `Close`;
//! 4. File Management.DeleteServerFile (al-language-onprem/reports/layouts-saveas/HtmlServerFileRoundTrip.al:149): `Exists`, then the DotNet delete.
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
//! Besides, the files whose bytes the session wrote itself with content it knows (`own_written`, al-runner issue 9139), at
//! most one per [`own_class`] (the file name without case). Started by `Ctx::fs_write` (`File.Create`, a `File.Close` of a
//! buffer with no mark) and by a byte copy from an own file (`File.Copy`, `File.Rename`: `Ctx::fs_write_moved`). Every other
//! write or removal of a path of the class ends it: every call that ends `chain` above, a `File.Close` of a buffer that
//! carries a mark that is no placeholder's, a file a report save or a .NET workbook writer wrote (`Ctx::fs_write_moved` with
//! no source), the DotNet `System.IO.File.Delete` of any file. A path with no class and `System.IO.Directory.Delete` end
//! every entry. `Session::outside_output_mark` reads it.
//!
//! A File that `File.Open` opened on an own file holds a copy of its bytes with no mark (`open_own`). The copy is own only
//! while the entry it was opened under lasts: when the entry ends, and when a `File.Close` writes back a copy no write
//! reached, the copy gets the mark main gave it at its open (`Ctx::fs_read_to_open`), so a
//! read through it refuses and its `Close` writes no own file, as on main (review of draft PR 9561, round 4).

use std::collections::HashMap;
use std::hash::{DefaultHasher, Hash, Hasher};
use std::sync::{Arc, Weak};

use al_builtins::file::FileHandle;
use al_builtins::native::Signal;
use al_builtins::placeholder_output as po;
use al_builtins::stream::{BlobCell, BlobRef};

use crate::Session;
use crate::ctx::pending_key;
use crate::report_placeholder::Format;

/// The handle of File Management.InstreamExportToServerFile and BLOBExportToServerFile at its `Close`
/// (corpus:"LT HSF Round Trip"/TempBlobToServerFile, corpus:"LT HSF Round Trip"/HSF_Html_BLOBExportToServerFile_RoundTrip, corpus:"LT HSF Round Trip"/HSF_Html_ByHandWithFile_RoundTrip).
const EXPORT: FileHandle = FileHandle {
    created: true,
    new_file: true,
    encoding_given: false,
    write_mode: true,
    text_mode: false,
    out_streams: 1,
    in_streams: 0,
};

/// The handle of File Management.BLOBImportFromServerFile at its `Close` (corpus:"LT HSF Round Trip"/ImportFacts, corpus:"LT HSF Round Trip"/HSF_Html_ByHandWithFile_RoundTrip). Whether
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

/// The length and a 64-bit hash of the bytes an own write left in a file ([`PlaceholderFiles::is_own`]). [`own_class`] sees
/// every write of this session; the fingerprint sees a write it cannot: another session on the same `--files-dir` (test
/// sessions run in parallel threads), another process, or a link of another name in the files directory. Such a write that
/// leaves exactly the own bytes is not seen. Per process: the hasher's keys are fixed, and the fingerprint is never stored
/// past the session.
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
    /// Per [`own_class`], the file whose bytes this session wrote itself with content it knows ([`PlaceholderFiles::wrote_own`]),
    /// or copied from such a file ([`PlaceholderFiles::moved`]), when that was the latest write of the class: its path as AL
    /// code spelled it, and the [`Fingerprint`] of those bytes. A placeholder's header at their start is AL's own text, not a
    /// report output an earlier session or another process wrote (al-runner issue 9139; `Session::outside_output_mark`).
    own_written: HashMap<String, (String, Fingerprint)>,
    /// The AL Files open on an own file ([`PlaceholderFiles::opened_own`]).
    open_own: Vec<OpenOwn>,
}

/// The copy of an own file that `File.Open` gave an AL File, with no mark.
#[derive(Debug)]
struct OpenOwn {
    class: String,
    buffer: Weak<BlobCell>,
    /// The mark main gave the copy at its open (`Session::outside_output_mark` of a file not written by the session).
    mark: Arc<str>,
}

impl OpenOwn {
    /// The copy reads as main reads it: it gets the mark main gave it at its open, unless it holds another mark now.
    fn end(&self) {
        if let Some(buffer) = self.buffer.upgrade() {
            let mut b = buffer.borrow_mut();
            if b.render_pending.is_none() {
                b.render_pending = Some(self.mark.clone());
            }
        }
    }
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
            open_own: _,
        } = self;
        chain.is_empty() && open.is_empty() && word_layout.is_empty()
    }

    /// The fields [`PlaceholderFiles::as_new`] names, by value, for stopped Company Triggers (`stop_left.rs`). An AL File
    /// dropped without `Close` stays in `open`, so a stop that leaves one differs.
    pub(crate) fn stop_form(&self) -> String {
        use crate::login_image::fields::Canon;
        format!(
            "{} {} {}",
            self.chain.canon(),
            self.open.canon(),
            self.word_layout.canon()
        )
    }

    /// A rendering save wrote a placeholder with `mark` for a report whose default layout is of `layout_kind`.
    pub(crate) fn saved(&mut self, mark: &Arc<str>, layout_kind: &str) {
        let word = layout_kind == "word";
        self.word_layout
            .entry(mark.clone())
            .and_modify(|w| *w &= word)
            .or_insert(word);
    }

    /// Something wrote or removed the file at `path`: the sequence ends there, and the latest write of its [`own_class`] is
    /// no own write until [`PlaceholderFiles::wrote_own`] or [`PlaceholderFiles::moved`] says so again.
    pub(crate) fn written(&mut self, path: &str) {
        if !self.chain.is_empty() {
            self.chain.remove(&pending_key(path));
        }
        if self.own_written.is_empty() && self.open_own.is_empty() {
            return;
        }
        let class = own_class(path);
        match &class {
            Some(class) => drop(self.own_written.remove(class)),
            None => self.own_written.clear(),
        }
        self.end_open_own(class.as_deref());
    }

    /// The own entry of `class` ended, or every entry when `None`: the Files open under it read as main reads them.
    fn end_open_own(&mut self, class: Option<&str>) {
        self.open_own.retain(|o| {
            let ends = class.is_none_or(|c| c == o.class);
            if ends {
                o.end();
            }
            !ends
        });
    }

    /// `File.Open` gave `buffer` the bytes of `path`, an own file, with no mark; main gave it `mark`.
    pub(crate) fn opened_own(&mut self, path: &str, buffer: &BlobRef, mark: Arc<str>) {
        let Some(class) = own_class(path) else {
            return;
        };
        self.open_own.retain(|o| o.buffer.strong_count() > 0);
        self.open_own.push(OpenOwn {
            class,
            buffer: Arc::downgrade(buffer),
            mark,
        });
    }

    /// `File.Close` is about to write `buffer`: a copy of an own file that no write reached gets main's mark, so the close
    /// writes it back as main does (no line pins a close that wrote nothing).
    pub(crate) fn closing_write(&mut self, buffer: &BlobRef) {
        let ptr = Arc::as_ptr(buffer);
        let Some(i) = self.open_own.iter().position(|o| std::ptr::eq(o.buffer.as_ptr(), ptr)) else {
            return;
        };
        let o = self.open_own.swap_remove(i);
        if !buffer.borrow().written {
            o.end();
        }
    }

    /// `System.IO.Directory.Delete` removed the folder `dir` and what is in it: `chain` ends for every path under it, and
    /// every own entry ends (a file name does not tell which folder holds the file).
    pub(crate) fn removed_dir(&mut self, dir: &str) {
        let under = format!("{}/", pending_key(dir).trim_end_matches('/'));
        self.chain.retain(|k, _| !k.starts_with(&under));
        self.own_written.clear();
        self.end_open_own(None);
    }

    /// AL code wrote `bytes`, content it knows, to `path` (`Ctx::fs_write`). Only bytes that start with a placeholder's header
    /// need the entry (`Session::outside_output_mark`): for any other bytes the write only ends the class's entry.
    pub(crate) fn wrote_own(&mut self, path: &str, bytes: &[u8]) {
        self.written(path);
        if crate::report_placeholder::outside_format(bytes).is_some() {
            self.own(path, Fingerprint::of(bytes));
        }
    }

    /// `bytes`, a byte copy of the file at `from`, were written to `to`, or bytes from no file AL code knows when `from` is
    /// `None` (`Ctx::fs_write_moved`): `to` is the session's own when `from` was, with those bytes.
    pub(crate) fn moved(&mut self, from: Option<&str>, to: &str, bytes: &[u8]) {
        let own = from.and_then(|f| self.own_entry(f, bytes));
        self.written(to);
        if let Some(fp) = own {
            self.own(to, fp);
        }
    }

    /// Whether the session wrote `bytes`, the bytes now in the file at `path`, itself, with content it knows: the latest
    /// write of the path's [`own_class`] was an own write, spelled exactly as `path`, and `bytes` are the bytes it left.
    pub(crate) fn is_own(&self, path: &str, bytes: &[u8]) -> bool {
        self.own_entry(path, bytes).is_some()
    }

    fn own_entry(&self, path: &str, bytes: &[u8]) -> Option<Fingerprint> {
        let (spelled, fp) = self.own_written.get(&own_class(path)?)?;
        (spelled == path && fp.matches(bytes)).then_some(*fp)
    }

    /// The latest write of the class of `path` was an own write of bytes with `fp` (after [`PlaceholderFiles::written`]).
    fn own(&mut self, path: &str, fp: Fingerprint) {
        if let Some(class) = own_class(path) {
            self.own_written.insert(class, (path.to_string(), fp));
        }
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

/// The class of own entries of `path` ([`PlaceholderFiles::is_own`]): its file name (the text after the last `\` or `/`)
/// without ASCII case. Which paths name one file is the host's and BC's, and they differ: the in-memory file system takes
/// the exact text; `--files-dir` (al-testrun `DirFileSystem::resolve`) also strips a leading `\`, drops `.` parts and extra
/// separators and reads `\` as `/`, and the OS adds its links; BC on Windows also ignores case, trailing dots and spaces,
/// and reads short 8.3 names, alternate data streams and drive letters. None of these changes the file name beyond ASCII
/// case unless the name ends in a dot or a space or holds a `~`, a `:` or a letter outside ASCII, so every path that may
/// name the file shares the class (a link of another name: [`Fingerprint`]). Such a name is not plain: it has no class, and
/// a write to it ends every own entry. Two files of one name in two folders share the class: only the later own write is
/// own, and the other reads as on main.
fn own_class(path: &str) -> Option<String> {
    let name = path.rsplit(['\\', '/']).next().unwrap_or(path);
    let plain =
        |c: char| c == ' ' || (c.is_ascii_graphic() && !matches!(c, '~' | ':' | '*' | '?' | '"' | '<' | '>' | '|'));
    (!name.is_empty() && name.chars().all(plain) && !name.ends_with(['.', ' '])).then(|| name.to_ascii_lowercase())
}

impl Session {
    /// DotNet `System.IO.File.Delete` of a file that holds a placeholder report output: `Ok(true)` when it was one and the
    /// delete may go on, `Ok(false)` when the path holds none. Only the sequence of the module comment runs
    /// (corpus:"LT HSF Round Trip"/DeleteFacts with corpus:"LT HSF Round Trip"/HSF_Html_TempBlobToServerFile_RoundTrip); every other file holding a placeholder refuses.
    pub(crate) fn dotnet_delete_placeholder_file(&mut self, path: &str) -> Result<bool, Signal> {
        let Some(mark) = self.placeholder_file_mark(path) else {
            return Ok(false);
        };
        let key = pending_key(path);
        // Html and Pdf (corpus:"LT HSF Round Trip"/HSF_Html_TempBlobToServerFile_RoundTrip, corpus:"LT HSF Round Trip"/HSF_Pdf_TempBlobToServerFile_RoundTrip), and the bytes the stream copy alone leaves in the file.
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

    /// A file is the session's own after a write of known content, and after a byte copy from an own file, while that is the
    /// latest write of its file name without case (al-runner issue 9139). Every other write, a copy from another path or a
    /// removal of a path of that name ends it; a path whose name is not plain ends every entry (review of draft PR 9561,
    /// rounds 1-3: the host and BC give one file to spellings no other key folds together). Own is read by the exact path.
    #[test]
    fn own_files_follow_the_latest_write_of_their_name() {
        let mut f = PlaceholderFiles::default();
        f.wrote_own("a.html", HEAD);
        assert!(f.is_own("a.html", HEAD));
        assert!(!f.is_own("A.HTML", HEAD) && !f.is_own("./a.html", HEAD));
        f.moved(Some("a.html"), "dir\\b.html", HEAD);
        assert!(f.is_own("dir\\b.html", HEAD) && f.is_own("a.html", HEAD));
        assert!(!f.is_own("dir/b.html", HEAD));
        f.moved(Some("outside.html"), "dir\\b.html", HEAD);
        assert!(!f.is_own("dir\\b.html", HEAD));
        f.wrote_own("c.html", HEAD);
        f.moved(None, "c.html", HEAD);
        assert!(!f.is_own("c.html", HEAD));
        // Every spelling of the name ends it: a leading `\`, `.` parts, extra separators, `/` against `\`, case.
        for other in ["TEMP\\x.html", "./TEMP//x.html", "\\TEMP/./X.HTML", "C:\\TEMP\\x.html"] {
            f.wrote_own("\\TEMP\\x.html", HEAD);
            f.written(other);
            assert!(!f.is_own("\\TEMP\\x.html", HEAD), "{other}");
        }
        // A name that is not plain ends every entry, and is never own itself.
        for other in [
            "y.html.",
            "y.html ",
            "LONGNA~1.HTM",
            "y.html::$DATA",
            "dir\\",
            "dir\\.",
            "ÿ.html",
        ] {
            f.wrote_own("y.html", HEAD);
            f.written(other);
            assert!(!f.is_own("y.html", HEAD), "{other}");
            f.wrote_own(other, HEAD);
            assert!(!f.is_own(other, HEAD), "{other}");
        }
        // Bytes without a placeholder's header need no entry.
        f.wrote_own("p.html", b"own");
        assert!(f.own_written.is_empty());
        // Two files of one name: only the later write is own.
        f.wrote_own("one\\s.html", HEAD);
        f.wrote_own("two\\s.html", HEAD);
        assert!(!f.is_own("one\\s.html", HEAD) && f.is_own("two\\s.html", HEAD));
        f.wrote_own("d.html", HEAD);
        f.removed_dir("elsewhere");
        assert!(f.own_written.is_empty());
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

    /// A placeholder save under another spelling of the file ends own, also when AL then writes the own bytes over it from
    /// the first byte, so the disk holds them again (review of draft PR 9561, round 3: BC holds its rendering there). A write
    /// the session does not see (another session on the same files directory) ends own by the bytes it leaves. A whole
    /// placeholder image AL wrote itself reads as written.
    #[test]
    fn own_ends_with_every_write_of_the_name() {
        use al_builtins::native::Ctx;
        let mut a = HEAD.to_vec();
        a.extend_from_slice(&[b'y'; 60]);
        let mut s = crate::session_fields::tests::session();
        s.fs_write("\\TEMP\\x.html", &a).expect("written");
        assert_eq!(s.outside_output_mark("\\TEMP\\x.html", &a), None);
        let mark = al_builtins::placeholder_output::mark("Html", "R");
        s.fs_write_placeholder("TEMP/x.html", &a, mark).expect("written");
        assert!(s.outside_output_mark("\\TEMP\\x.html", &a).is_some());
        s.fs_write("f.html", &a).expect("written");
        s.host.files.write("f.html", HEAD).expect("written");
        assert!(s.outside_output_mark("f.html", HEAD).is_some());
        let image = Format::Html.bytes();
        s.fs_write("img.html", &image).expect("written");
        assert_eq!(s.outside_output_mark("img.html", &image), None);
    }

    /// A File opened on an own file keeps its copy unmarked only while no write of the file name came after its open, and
    /// gets main's mark when a `Close` writes back a copy no write reached (review of draft PR 9561, round 4: a later save or own
    /// write left the File reading, and its Close writing back, the old own bytes).
    #[test]
    fn a_file_open_on_an_own_file_ends_with_the_entry() {
        let opened = |f: &mut PlaceholderFiles, path: &str| {
            f.wrote_own(path, HEAD);
            let blob = al_builtins::stream::new_blob();
            blob.borrow_mut().bytes = HEAD.to_vec();
            f.opened_own(path, &blob, al_builtins::placeholder_output::outside_mark("Html"));
            blob
        };
        let marked = |b: &BlobRef| b.borrow().render_pending.as_deref().is_some_and(po::is_outside);
        let mut f = PlaceholderFiles::default();
        for other in ["s.html", "./S.HTML", "s.html.", "dir\\"] {
            let a = opened(&mut f, "s.html");
            let b = opened(&mut f, "s.html");
            f.written(other);
            assert!(marked(&a) && marked(&b), "{other}");
        }
        let a = opened(&mut f, "t.html");
        f.removed_dir("elsewhere");
        assert!(marked(&a));
        // A write of another name keeps it; a Close that wrote nothing ends it, one after a write does not.
        let a = opened(&mut f, "u.html");
        f.written("v.html");
        assert!(!marked(&a));
        f.closing_write(&a);
        assert!(marked(&a));
        let a = opened(&mut f, "u.html");
        a.borrow_mut().written = true;
        f.closing_write(&a);
        assert!(!marked(&a) && f.open_own.is_empty());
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
