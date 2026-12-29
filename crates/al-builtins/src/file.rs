//! The `File` data type, on the host file system capability (ADR-006, `al-host::FileSystem`).
//!
//! The corpus pins none of this except `Seek`'s positions and errors (below). Its only other reach is Base Application
//! report 91 "Export Consolidation" and the File Management codeunit behind it (corpus:"Precompiled Option Caption"
//! and four more files run the report), which need the calls to lower. What runs is what Microsoft Learn's "File data
//! type" page documents plainly, on a file system that is in memory unless the command line gives a directory; every
//! assumption is a row in docs/probes-needed.md ("File"). Everything else is refused when it runs, never guessed at:
//!
//! - Browser round trips (`Upload`, `Download`, `UploadIntoStream`, `DownloadFromStream`, `View`)
//!   need a client. AL Runner v2 refuses `Upload` and `Download` the same way
//!   (`AlRunner/Patches/FilePatches.cs`, docs/scope.md section 3.4).
//! - Binary mode, reads of other types, `Trunc`, `Pos` and file stamps have no pinned form. `Seek` runs for the shape
//!   corpus:"LT P110 File Read Seek"/P110_Seek pins, and the write after it rests on assumption `file-seek-write-lands`.
//!
//! A file is a buffer ([`crate::stream::BlobRef`]), so `CreateInStream` and `CreateOutStream` are the
//! stream types the corpus already pins for Blob fields. `Create` and `Open` fill it, `Close` writes
//! it to the host file system. A temporary file never reaches the host file system: it is a name and
//! a buffer.
//!
//! Entry points: `FileState`, `native_for`.

use crate::describe::Describe;
use crate::native::{Ctx, NativeFn, Signal, unsupported};
use crate::signature::Signature;
use crate::stream::{BlobRef, Encoding, InState};
use crate::value::{LibraryValue, Value};

type Out = Result<Value, Signal>;

/// Where the names of temporary files live. `IsPathTemporary` is true under it.
pub const TEMP_DIR: &str = "temp/";

/// What an AL File on a file of the host file system (not a temporary file) was between its `Create` or `Open` and its
/// `Close`: the facts `Ctx::fs_closed` hands on. The file state counts them and judges none.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct FileHandle {
    /// Opened by `File.Create` (else by `File.Open`).
    pub created: bool,
    /// `File.Create` made a file that did not exist before.
    pub new_file: bool,
    /// `File.Create` or `File.Open` was given an encoding.
    pub encoding_given: bool,
    /// `WriteMode` and `TextMode` as they stood at the `Close`.
    pub write_mode: bool,
    pub text_mode: bool,
    /// How many times `CreateOutStream` and `CreateInStream` gave a stream on it.
    pub out_streams: u32,
    pub in_streams: u32,
}

/// What a `File` variable holds.
#[derive(Debug)]
pub struct FileState {
    pub name: String,
    pub blob: BlobRef,
    pub text_mode: bool,
    pub write_mode: bool,
    pub enc: Encoding,
    /// Between `Create` / `Open` / `CreateTempFile` and `Close`.
    pub open: bool,
    /// Whether writes are allowed (`Create` and temporary files, or `Open` with `WriteMode`).
    pub writable: bool,
    pub temp: bool,
    /// A `Seek` set the position since `Create`, `Open` or `CreateTempFile`: the next `Write` runs only where it appends
    /// at the end and rests on assumption `file-seek-write-lands`.
    pub seeked: bool,
    /// Where `Seek` left the file and where `Write` writes next: the position of a File handle. An `OutStream` the file
    /// shares keeps its own position in [`crate::stream::BlobBuf::write_pos`], which a seek does not move, and starts at this
    /// position when it is created (probe `P51FileSameOutStreamSeek`).
    pub file_pos: usize,
    /// The position and the length `Seek` found, while no `Write` ran since: the append after a seek runs only where the seek
    /// landed on the length and nothing changed that length since (assumption `file-seek-write-lands`).
    pub seek_landing: Option<(usize, usize)>,
    /// The facts of the handle since its `Create` or `Open` (the two modes are filled in at the `Close`).
    pub handle: FileHandle,
}

impl Default for FileState {
    fn default() -> FileState {
        FileState {
            name: String::new(),
            blob: file_blob(),
            text_mode: false,
            write_mode: false,
            enc: Encoding::default(),
            open: false,
            writable: false,
            temp: false,
            seeked: false,
            file_pos: 0,
            seek_landing: None,
            handle: FileHandle::default(),
        }
    }
}

fn with_file<R>(r: Option<&mut Value>, f: impl FnOnce(&mut FileState) -> Result<R, Signal>) -> Result<R, Signal> {
    let Some(Value::Library(_, cell)) = r else {
        return unsupported("File method without a receiver");
    };
    let mut lib = cell.borrow_mut();
    if matches!(&*lib, LibraryValue::Empty) {
        *lib = LibraryValue::File(FileState::default());
    }
    match &mut *lib {
        LibraryValue::File(s) => f(s),
        other => unsupported(format!("File method on {}", other.describe())),
    }
}

fn path(a: &[Value], i: usize) -> Result<String, Signal> {
    match a.get(i).and_then(crate::native::text_of) {
        Some(t) => Ok(t.to_string()),
        None => unsupported(format!("a file name, got {}", a.get(i).describe())),
    }
}

fn fs_failure(c: &dyn Ctx, what: &str) -> Out {
    if c.ret_used() {
        Ok(Value::Boolean(false))
    } else {
        unsupported(format!("{what} (error text not pinned)"))
    }
}

fn open_file_needed(s: &FileState, what: &str) -> Result<(), Signal> {
    if s.open {
        Ok(())
    } else {
        unsupported(format!("{what} on a file that is not open (error text not pinned)"))
    }
}

/// `Create` and `Open` with no file name raise `MissingFileName`, and on a variable whose file is still open `FileAlreadyOpened`
/// (corpus:"LT P110 File Errors"/P110_InvalidPaths `create_empty_name`, `open_empty_name`, `open_in_missing_dir`;
/// P110_CreateTwiceWithoutClose). Which of the two wins when both apply is not pinned: the open file is checked first.
fn already_open_or_nameless(r: Option<&Value>, name: &str) -> Result<(), Signal> {
    if let Some(Value::Library(_, cell)) = r {
        if let LibraryValue::File(s) = &*cell.borrow() {
            if s.open {
                return crate::native::raise(
                    "The operation cannot be performed while the file is open.",
                    "FileAlreadyOpened",
                );
            }
        }
    }
    if name.is_empty() {
        return crate::native::raise("File name was not specified.", "MissingFileName");
    }
    Ok(())
}

/// A name in a subfolder of `TemporaryPath()` (`\\TEMP\\`) that does not exist: `Create` and `Open` fail with InvalidPath and
/// "Could not find a part of the path '<path>'." and no folder is made (corpus:"LT P110 File Errors"/P110_InvalidPaths
/// P110_InvalidPaths `create_in_missing_dir`, `open_in_missing_dir`, `exists_in_missing_dir`; Windows BC 29.0). Windows names
/// the path with `\\` for each `/` (corpus:"LT P110 File Errors"/P110_InvalidPaths, corpus:"LT O Blob File"/O_Blob_Export_InvalidPath_Import_MissingFile); the Linux image keeps the
/// `/`, a Linux artifact. The in-memory file system has no folders, so every such subfolder is missing there.
fn missing_folder(c: &dyn Ctx, name: &str) -> Result<(), Signal> {
    let Some(rest) = name.strip_prefix("\\TEMP\\") else {
        return Ok(());
    };
    let Some(cut) = rest.rfind(['/', '\\']) else {
        return Ok(());
    };
    if c.fs_dir_exists(&name[..name.len() - rest.len() + cut]) {
        return Ok(());
    }
    crate::native::raise(
        format!("Could not find a part of the path '{}'.", name.replace('/', "\\")),
        "InvalidPath",
    )
}

/// `Create(Name [, Encoding])`: a new empty file, or an existing one emptied; open for writing.
fn create(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    let name = path(a, 0)?;
    let enc = Encoding::from_arg(a)?;
    already_open_or_nameless(r.as_deref(), &name)?;
    missing_folder(c, &name)?;
    let new_file = matches!(c.fs_exists(&name), Ok(false));
    if let Err(e) = c.fs_write(&name, &[]) {
        return fs_failure(c, &format!("File.Create({name}): {e}"));
    }
    let handle = FileHandle {
        created: true,
        new_file,
        encoding_given: a.len() > 1,
        ..FileHandle::default()
    };
    with_file(r, |s| {
        let blob = file_blob();
        if s.name == name {
            crate::file_streams::al_file_reopened(&s.blob, &blob);
        }
        s.name.clone_from(&name);
        s.blob = blob;
        s.enc = enc;
        s.open = true;
        s.writable = true;
        s.temp = false;
        s.handle = handle;
        s.seeked = false;
        s.file_pos = 0;
        s.seek_landing = None;
        Ok(())
    })?;
    c.fs_opened(&name);
    Ok(Value::Boolean(true))
}

/// `Open(Name [, Encoding])`: an existing file, for reading, and for writing if `WriteMode` is on.
fn open(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    let name = path(a, 0)?;
    let enc = Encoding::from_arg(a)?;
    already_open_or_nameless(r.as_deref(), &name)?;
    missing_folder(c, &name)?;
    // A file of content carried unread in the company build (owner decision 2026-10-23 "Carry bytes unread"): the open file is
    // an opaque buffer, so its streams only move it on (CopyStream) and any look at it is refused.
    let carried = c.fs_carried_mark(&name);
    // A placeholder report output opens with its bytes and its mark: only a read of the content is refused
    // (`placeholder_output`).
    let (bytes, placeholder) = match (&carried, c.fs_placeholder(&name)) {
        (Some(_), _) => (Vec::new(), None),
        (None, Some((mark, bytes))) => (bytes, Some(mark)),
        (None, None) => match c.fs_read_to_open(&name)? {
            Some(read) => read,
            None => return fs_failure(c, &format!("File.Open of the missing file {name}")),
        },
    };
    let handle = FileHandle {
        encoding_given: a.len() > 1,
        ..FileHandle::default()
    };
    with_file(r, |s| {
        let blob = file_blob();
        blob.borrow_mut().bytes = bytes;
        if let Some(mark) = carried {
            crate::stream::mark_carried(&blob, mark);
            blob.borrow_mut().written = false;
        } else if let Some(mark) = placeholder {
            blob.borrow_mut().put_mark(mark);
        }
        if s.name == name {
            crate::file_streams::al_file_reopened(&s.blob, &blob);
        }
        s.name.clone_from(&name);
        s.blob = blob;
        s.enc = enc;
        s.open = true;
        s.writable = s.write_mode;
        s.temp = false;
        s.handle = handle;
        s.seeked = false;
        s.file_pos = 0;
        s.seek_landing = None;
        Ok(s.blob.clone())
    })
    .map(|blob| c.fs_opened_buffer(&name, &blob))?;
    c.fs_opened(&name);
    Ok(Value::Boolean(true))
}

/// `CreateTempFile([Encoding])`: a file that lives in memory and is gone on `Close`.
fn create_temp(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    let enc = match a.first() {
        None => Encoding::default(),
        Some(_) => {
            // The encoding is the first argument here, not the second.
            let shifted = [Value::Null, a[0].clone()];
            Encoding::from_arg(&shifted)?
        }
    };
    let name = c.fs_temp_name();
    with_file(r, |s| {
        s.name = name;
        s.blob = file_blob();
        s.enc = enc;
        s.open = true;
        s.writable = true;
        s.temp = true;
        s.handle = FileHandle::default();
        s.seeked = false;
        s.file_pos = 0;
        s.seek_landing = None;
        Ok(())
    })?;
    Ok(Value::Boolean(true))
}

/// `Close()`: writes a file opened for writing to the host. Closing a file that is not open does
/// nothing (assumed, docs/probes-needed.md).
fn close(c: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Out {
    let (closed, pending) = with_file(r, |s| {
        let was = std::mem::take(&mut s.open);
        if was {
            crate::file_streams::al_file_closed(&mut s.blob.borrow_mut());
        }
        let closed = (was && !s.temp).then(|| {
            let handle = FileHandle {
                write_mode: s.write_mode,
                text_mode: s.text_mode,
                ..s.handle
            };
            (s.name.clone(), handle)
        });
        Ok((
            closed,
            (was && s.writable && !s.temp).then(|| {
                c.fs_closing_write(&s.blob);
                let b = s.blob.borrow();
                (s.name.clone(), b.bytes.clone(), b.render_pending.clone(), b.written)
            }),
        ))
    })?;
    let wrote = match pending {
        // Content carried unread in the company build stays unread in the file it is written to.
        Some((name, _, Some(mark), _)) if c.company_build() && crate::stream::is_carried_mark(&mark) => {
            c.fs_write_unproduced(&name, &mark).map_err(|e| (name, e))
        }
        // A file another session wrote, opened for writing, and nothing written to it: its bytes go back as they were,
        // with no mark, and get the outside mark again when they are read (`Ctx::fs_read_to_open`).
        Some((name, bytes, Some(mark), false)) if crate::placeholder_output::is_outside(&mark) => {
            c.fs_write_moved(None, &name, &bytes).map_err(|e| (name, e))
        }
        // A placeholder report output copied into the file keeps its mark there.
        Some((name, bytes, Some(mark), _)) if crate::placeholder_output::is_placeholder(&mark) => {
            c.fs_write_placeholder(&name, &bytes, mark).map_err(|e| (name, e))
        }
        // Content AL code knows.
        Some((name, bytes, None, _)) => c.fs_write(&name, &bytes).map_err(|e| (name, e)),
        // Any other mark (a Discard save's report name, an unmeasured .NET write): the bytes go to the file without it, as on
        // main, but they are no content AL code knows.
        Some((name, bytes, Some(_), _)) => c.fs_write_moved(None, &name, &bytes).map_err(|e| (name, e)),
        None => Ok(()),
    };
    // After the write, so the context sees the file as this handle left it.
    if let Some((name, handle)) = closed {
        c.fs_closed(&name, &handle);
    }
    if let Err((name, e)) = wrote {
        return unsupported(format!("File.Close({name}): {e}"));
    }
    Ok(Value::Null)
}

/// `Write(Text)` in text mode: the text in the file's encoding, then a carriage return and line
/// feed. Other values and binary mode have no pinned form.
fn write(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    with_file(r, |s| {
        open_file_needed(s, "File.Write")?;
        crate::file_streams::behind_check(&s.blob.borrow(), "File.Write")?;
        s.blob.borrow().observe()?;
        if !s.writable {
            return unsupported("File.Write on a file opened without WriteMode (error text not pinned)");
        }
        if !s.text_mode {
            return unsupported("File.Write in binary mode (the binary form of the value is not pinned)");
        }
        // The one write after a seek that evidence measures is the append a test framework's log makes on a file it opened
        // for writing: an existing, non-empty text file, default or UTF-8 encoding, where the seek landed on the length and
        // nothing changed that length since (al-runner issue 10455, assumption `file-seek-write-lands`). Any other position a
        // seek set (over content, past the end, or after a stream moved the length) has no measured write.
        let at = if s.seeked {
            let len = s.blob.borrow().bytes.len();
            let served = matches!(
                s.seek_landing,
                Some((pos, landing)) if pos == landing && pos > 0 && pos == len
            ) && s.file_pos == len
                && !s.temp
                && !s.handle.created
                && matches!(s.enc, Encoding::MsDos | Encoding::Utf8);
            if !served {
                return unsupported(
                    "File.Write after File.Seek to a position that is not the end of an opened text file (what BC writes there is not pinned)",
                );
            }
            crate::assumptions::assume(crate::assumptions::Assumption::FileSeekWriteLands);
            s.file_pos
        } else {
            // Without a seek the write lands on the buffer position `main` writes at, which an OutStream on the file moved on.
            s.blob.borrow().write_pos
        };
        let Some(mut text) = a.first().and_then(crate::native::text_of) else {
            return unsupported(format!(
                "File.Write of {} (only a text is documented plainly)",
                a.first().describe()
            ));
        };
        text.push_str("\r\n");
        let (_, end) = crate::stream::write_bytes_at_pos(&s.blob, at, &s.enc.encode(&text));
        s.file_pos = end;
        Ok(Value::Null)
    })
}

fn len(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Out {
    with_file(r, |s| {
        open_file_needed(s, "File.Len")?;
        crate::file_streams::behind_check(&s.blob.borrow(), "File.Len")?;
        // The length of content carried unread (`stream::is_carried_mark`) is a look at it; a placeholder report output's is
        // known only to be greater than 0 (`placeholder_output::size`).
        let buf = s.blob.borrow();
        if let Some(mark) = crate::placeholder_output::of(&buf) {
            return Ok(crate::placeholder_output::size(mark));
        }
        buf.observe()?;
        Ok(Value::Integer(buf.bytes.len() as i32))
    })
}

/// `Seek(Position)`: moves the byte position from the start, which a later `Write` uses. The position may be the length or
/// beyond it, and the length does not change then (corpus:"LT P110 File Read Seek"/P110_Seek `pos_seek_len`,
/// `pos_seek_beyond`, `len_after_seek_beyond`). A negative position raises `StreamIO:IO` with the text the same cell pins
/// only up to its first quote, so the text is raised as unpinned (`seek_negative`). On a file that is not open it raises
/// the error corpus:"LT P110 File Errors"/P110_ClosedFileUse and P110_NeverOpenedUse pin.
fn seek(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    let pos = match a.first() {
        Some(Value::Integer(p)) => i64::from(*p),
        other => return unsupported(format!("File.Seek with {}", other.describe())),
    };
    with_file(r, |s| {
        // Only the binary named `Create` cell with bytes (corpus:"LT P110 File Read Seek"/P110_Seek) and the never-opened
        // and closed binary `Create` cells (corpus:"LT P110 File Errors"/P110_ClosedFileUse, P110_NeverOpenedUse) are pinned.
        // Every other file state runs through assumption `file-seek-write-lands`.
        let pinned = s.handle.created
            && !s.text_mode
            && !s.temp
            && s.handle.in_streams == 0
            && s.handle.out_streams == 0
            && !s.blob.borrow().bytes.is_empty();
        let closed_pinned = s.name.is_empty() || (s.handle.created && !s.temp && !s.text_mode && !s.write_mode);
        if !s.open {
            if !closed_pinned {
                crate::assumptions::assume(crate::assumptions::Assumption::FileSeekWriteLands);
            }
            return crate::native::raise("The file is not open.", "FileNotOpened");
        }
        if pos < 0 {
            if !pinned {
                crate::assumptions::assume(crate::assumptions::Assumption::FileSeekWriteLands);
            }
            return Err(Signal::Error(Box::new(crate::native::unpinned_text_error(
                "StreamIO:IO",
                "the rest of the text of File.Seek's negative-position error (corpus:\"LT P110 File Read Seek\"/P110_Seek `seek_negative` pins it up to its first quote)",
            ))));
        }
        crate::file_streams::behind_check(&s.blob.borrow(), "File.Seek")?;
        // An OutStream that already exists keeps writing at its own place; only a seek to the start of such a file is measured.
        if s.handle.out_streams > 0 && pos != 0 {
            return unsupported(
                "File.Seek on a file that has an OutStream, to a position other than the start (not pinned)",
            );
        }
        if !pinned {
            crate::assumptions::assume(crate::assumptions::Assumption::FileSeekWriteLands);
        }
        let len = s.blob.borrow().bytes.len();
        // An InStream that already read from this file is not measured across a seek: its later reads refuse.
        {
            let mut buf = s.blob.borrow_mut();
            if buf.file && buf.file_streams.read && s.handle.in_streams > 0 {
                buf.file_streams.refuse_read = true;
            }
            crate::file_streams::seeked(&mut buf);
        }
        s.file_pos = pos as usize;
        s.seeked = true;
        s.seek_landing = Some((pos as usize, len));
        Ok(Value::Null)
    })
}

fn name(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Out {
    with_file(r, |s| Ok(Value::Text(s.name.clone().into())))
}

fn create_out_stream(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    let (blob, enc, stream_gen) = with_file(r, |s| {
        open_file_needed(s, "File.CreateOutStream")?;
        if !s.writable {
            return unsupported("File.CreateOutStream on a file opened without WriteMode (error text not pinned)");
        }
        let stream_gen = {
            let second = s.handle.out_streams > 0;
            // While Query.SaveAsCsv holds the underlying stream closed BC still gives a stream, and a write into it raises.
            let closed = crate::file_streams::is_closed(&s.blob.borrow());
            // On main the first stream stands behind what it wrote: the guard below asks about that place.
            let mains_place_is_unknown =
                second && !s.seeked && !closed && crate::stream_borrowed::to_mains_place(&s.blob).is_err();
            let mut buf = s.blob.borrow_mut();
            let at = if closed && !s.seeked {
                buf.write_pos
            } else if s.seeked {
                if s.file_pos != 0 {
                    return unsupported(
                        "File.CreateOutStream after the file was written (where it writes is not pinned)",
                    );
                }
                s.file_pos
            } else {
                // Without a seek `main` refuses a stream once anything wrote at the shared position. Keep that guard: a
                // second stream on a file a first stream wrote to is not measured.
                if buf.write_pos != 0 || mains_place_is_unknown {
                    return unsupported(
                        "File.CreateOutStream after the file was written (where it writes is not pinned)",
                    );
                }
                0
            };
            buf.write_pos = at;
            crate::stream_state::file_out_opened(&mut buf, second, s.seeked);
            crate::file_streams::stream_created(&mut buf, s.seeked);
            // Without a Seek both streams write in turn, as on main; after a Seek an older stream's place is not measured.
            if s.seeked {
                // The Seek chose the position, not a writer (`stream_borrowed::position_measured`, `to_mains_place`).
                buf.xml_position = false;
                buf.line_breaks.measured_place = None;
                buf.line_breaks.main_end = None;
                buf.file_streams.stream_gen = buf.file_streams.stream_gen.wrapping_add(1);
            }
            buf.file_streams.stream_gen
        };
        if s.seeked {
            crate::assumptions::assume(crate::assumptions::Assumption::FileSeekWriteLands);
        }
        s.handle.out_streams += 1;
        Ok((s.blob.clone(), s.enc, stream_gen))
    })?;
    match &a[0] {
        Value::Library(_, h) => {
            *h.borrow_mut() = LibraryValue::OutStream(blob, enc, None, Some(stream_gen), Default::default())
        }
        other => return unsupported(format!("a stream variable was expected, got {}", other.describe())),
    }
    Ok(Value::Null)
}

fn create_in_stream(_: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    let (blob, enc) = with_file(r, |s| {
        open_file_needed(s, "File.CreateInStream")?;
        if s.seeked {
            crate::assumptions::assume(crate::assumptions::Assumption::FileSeekWriteLands);
        }
        s.handle.in_streams += 1;
        crate::stream_state::file_in_opened(&mut s.blob.borrow_mut());
        Ok((s.blob.clone(), s.enc))
    })?;
    match &a[0] {
        Value::Library(_, h) => *h.borrow_mut() = LibraryValue::InStream(InState::live(blob, enc)),
        other => return unsupported(format!("a stream variable was expected, got {}", other.describe())),
    }
    Ok(Value::Null)
}

/// `TextMode` and `WriteMode`: with an argument they set the mode (and the result is not pinned),
/// without one they answer it. Both only matter before the file is opened.
fn flag(
    which: fn(&mut FileState) -> &mut bool,
    what: &'static str,
) -> impl Fn(&mut dyn Ctx, Option<&mut Value>, &mut [Value]) -> Out {
    move |c, r, a| {
        with_file(r, |s| match a.first() {
            None => Ok(Value::Boolean(*which(s))),
            Some(Value::Boolean(b)) => {
                if c.ret_used() {
                    return unsupported(format!("the result of File.{what}(Mode) (not pinned)"));
                }
                *which(s) = *b;
                Ok(Value::Null)
            }
            Some(other) => unsupported(format!("File.{what} with {}", other.describe())),
        })
    }
}

fn text_mode(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    flag(|s| &mut s.text_mode, "TextMode")(c, r, a)
}

fn write_mode(c: &mut dyn Ctx, r: Option<&mut Value>, a: &mut [Value]) -> Out {
    flag(|s| &mut s.write_mode, "WriteMode")(c, r, a)
}

fn exists(c: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> Out {
    let name = path(a, 0)?;
    Ok(Value::Boolean(c.fs_exists(&name)?))
}

fn erase(c: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> Out {
    let name = path(a, 0)?;
    // The full text is pinned (corpus:"LT File Erase And Temp Path"/Erase_EmptyName_FullErrorText; the shorter
    // corpus:"LT P110 File Errors"/P110_InvalidPaths `erase_empty_name` cuts it at the quote).
    if name.is_empty() {
        return crate::native::raise("The value cannot be an empty string. (Parameter 'path')", "InvalidPath");
    }
    if c.fs_remove(&name)? {
        Ok(Value::Boolean(true))
    } else {
        fs_failure(c, &format!("File.Erase of the missing file {name}"))
    }
}

fn copy(c: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> Out {
    let (from, to) = (path(a, 0)?, path(a, 1)?);
    let Some(bytes) = c.fs_read_to_move(&from)? else {
        return fs_failure(c, &format!("File.Copy of the missing file {from}"));
    };
    if c.fs_exists(&to)? {
        return unsupported(format!("File.Copy onto the existing file {to} (not pinned)"));
    }
    match c.fs_write_moved(Some(&from), &to, &bytes) {
        Ok(()) => Ok(Value::Boolean(true)),
        Err(e) => fs_failure(c, &format!("File.Copy to {to}: {e}")),
    }
}

fn rename(c: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> Out {
    let (from, to) = (path(a, 0)?, path(a, 1)?);
    let Some(bytes) = c.fs_read_to_move(&from)? else {
        return fs_failure(c, &format!("File.Rename of the missing file {from}"));
    };
    if c.fs_exists(&to)? {
        return unsupported(format!("File.Rename onto the existing file {to} (not pinned)"));
    }
    if let Err(e) = c.fs_write_moved(Some(&from), &to, &bytes) {
        return fs_failure(c, &format!("File.Rename to {to}: {e}"));
    }
    c.fs_remove(&from)?;
    Ok(Value::Boolean(true))
}

/// Yes only where real BC on Windows and the Linux container agree (Windows runs 39125184978 BC 27.5 and 39125190236 BC 29.0 of
/// the corpus repo): a name under `TemporaryPath()` (`\TEMP\`, without `..`), the empty and blank text, and a relative path with
/// or without a subfolder (corpus:"LT P110 File Temp"/P110_IsPathTemporary, corpus:"LT File Erase And Temp Path"/IsPathTemporary_Paths).
/// Windows answers No for drive-letter paths, UNC paths and `/`, while the Linux container answers Yes for them: that Yes is a
/// Linux artifact, not BC behavior, so those forms (and every other absolute path) are refused.
fn is_path_temporary(_: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> Out {
    let p = path(a, 0)?;
    let pinned = p.starts_with(TEMP_DIR)
        || (p.starts_with("\\TEMP\\") && !p.contains(".."))
        || p.trim().is_empty()
        || (!p.starts_with(['/', '\\']) && !p.contains(':'));
    if pinned {
        Ok(Value::Boolean(true))
    } else {
        unsupported(format!(
            "File.IsPathTemporary of `{p}` (Windows and Linux BC differ for absolute, drive-letter and UNC paths)"
        ))
    }
}

/// `Download(FromFile, ...)` and `View(FromFile, ...)` send a file from the server to the client: the file is read
/// first, so the output of a report that was never produced is refused before the round trip is.
fn download_file(c: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> Out {
    let name = path(a, 0)?;
    c.fs_exists(&name)?;
    unsupported("File.Download needs a client (a browser round trip), which a headless run has not")
}

fn view_file(c: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> Out {
    let name = path(a, 0)?;
    c.fs_exists(&name)?;
    unsupported("File.View needs a client (a browser round trip), which a headless run has not")
}

/// `DownloadFromStream` and `ViewFromStream` send a stream to the client: the stream is read first.
fn download_stream(c: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> Out {
    let _ = c;
    if let Some(stream) = a.first_mut() {
        crate::stream::refuse_pending_in(stream)?;
    }
    unsupported("File.DownloadFromStream needs a client (a browser round trip), which a headless run has not")
}

/// A call that needs a client on the other side of the browser.
macro_rules! client_round_trip {
    ($name:literal) => {
        |_, _, _| {
            unsupported(concat!(
                $name,
                " needs a client (a browser round trip), which a headless run has not"
            ))
        }
    };
}

pub fn native_for(sig: &Signature) -> Option<NativeFn> {
    if sig.receiver != "File" {
        return None;
    }
    let f: NativeFn = match sig.name.as_str() {
        "Create" => create,
        "Open" => open,
        "CreateTempFile" => create_temp,
        "Close" => close,
        "Write" => write,
        "Len" => len,
        "Seek" => seek,
        "Name" => name,
        "CreateOutStream" => create_out_stream,
        "CreateInStream" => create_in_stream,
        "TextMode" => text_mode,
        "WriteMode" => write_mode,
        "Exists" => exists,
        "Erase" => erase,
        "Copy" => copy,
        "Rename" => rename,
        "IsPathTemporary" => is_path_temporary,
        "Upload" => client_round_trip!("File.Upload"),
        "UploadIntoStream" => client_round_trip!("File.UploadIntoStream"),
        "Download" => download_file,
        "DownloadFromStream" => download_stream,
        "View" => view_file,
        "ViewFromStream" => download_stream,
        _ => return None,
    };
    Some(f)
}

/// A buffer that holds a file's content (see `BlobBuf::file`).
fn file_blob() -> BlobRef {
    let b = crate::stream::new_blob();
    b.borrow_mut().file = true;
    b
}
