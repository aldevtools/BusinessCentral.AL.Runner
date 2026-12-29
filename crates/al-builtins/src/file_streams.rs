//! The `File` stream state a buffer keeps: where the File's underlying .NET stream stands after `Query.SaveAsCsv` closed it
//! ([`Underlying`]), the generation of its last `File.CreateOutStream` and whether an `InStream` on it was used before a
//! `Seek`. The assumptions `xml-write-declared-encoding` and `file-seek-write-lands` say which uses are served and which
//! refuse, so the checks live here and the callers only call them.

use crate::assumptions::{Assumption, assume};
use crate::native::{Signal, unsupported};
use crate::stream::{BlobBuf, BlobRef, Source};
use crate::stream_state::StreamState;
use crate::value::{LibraryValue, Value};

/// The `File` stream state of a buffer ([`BlobBuf::file_streams`]).
#[derive(Debug, Clone, Default)]
pub struct FileStreams {
    /// The generation of the last `File.CreateOutStream` after a `Seek` on the buffer. A file's `OutStream` carries the
    /// generation it was made in: a stream of an older generation writing after a newer stream was created after a seek
    /// is not measured.
    pub stream_gen: u32,
    pub(crate) underlying: Underlying,
    /// An `InStream` on this file was used: a `Seek` after that leaves the reads of it unmeasured.
    pub read: bool,
    /// A `Seek` came after a read from an `InStream` on this file: every later read of a stream on it refuses.
    pub refuse_read: bool,
    /// Which `OutStream`s the file has (`stream_state::state` answers it).
    pub(crate) state: StreamState,
}

/// The File's underlying .NET stream. `Query.SaveAsCsv` into any `OutStream` of the File closes it and leaves the AL File
/// open. Neither a second `OutStream`, an `InStream` nor old content opens it again.
#[derive(Debug, Clone, Default)]
pub(crate) enum Underlying {
    #[default]
    Open,
    /// Closed by the save. `stream_behind`: `File.CreateOutStream` was called since, which BC accepts and main refuses.
    Closed { stream_behind: bool },
    /// `File.Close` followed. What BC raises for a write now is not served: main's answer, a write that goes nowhere.
    Released { stream_behind: bool },
    /// `File.Create` or `File.Open` of the same path then gave the File this buffer: an old `OutStream` writes into it.
    Reopened(BlobRef),
}

/// Refuses an `OutStream` of an older generation writing after a newer stream was created after a seek on the same file.
pub fn out_write_check(b: &BlobRef, stream_gen: Option<u32>) -> Result<(), Signal> {
    let buf = b.borrow();
    match stream_gen {
        Some(generation) if buf.file && generation < buf.file_streams.stream_gen => unsupported(
            "OutStream.Write on a file after a newer OutStream was created on it (where it writes is not pinned)",
        ),
        _ => Ok(()),
    }
}

pub(crate) fn is_closed(buf: &BlobBuf) -> bool {
    matches!(buf.file_streams.underlying, Underlying::Closed { .. })
}

/// `Query.SaveAsCsv` wrote into an `OutStream` of the File.
pub(crate) fn saved_as_csv(buf: &mut BlobBuf) {
    if matches!(buf.file_streams.underlying, Underlying::Open) {
        buf.file_streams.underlying = Underlying::Closed { stream_behind: false };
    }
}

/// `File.CreateOutStream` gave a stream while the underlying stream was closed, which main refuses without a `Seek`.
pub(crate) fn stream_created(buf: &mut BlobBuf, seeked: bool) {
    if is_closed(buf) && !seeked {
        assume(Assumption::XmlWriteDeclaredEncoding);
        buf.file_streams.underlying = Underlying::Closed { stream_behind: true };
    }
}

/// `File.Seek` while the underlying stream is closed: BC throws an exception that is not served, so main's answer stays
/// and the streams write on.
pub(crate) fn seeked(buf: &mut BlobBuf) {
    if is_closed(buf) {
        buf.file_streams.underlying = Underlying::Open;
    }
}

/// `File.Close`.
pub(crate) fn al_file_closed(buf: &mut BlobBuf) {
    if let Underlying::Closed { stream_behind } = buf.file_streams.underlying {
        buf.file_streams.underlying = Underlying::Released { stream_behind };
    }
}

/// `File.Create` or `File.Open` of the path `File.Close` released gave the File the buffer `new`.
pub(crate) fn al_file_reopened(old: &BlobRef, new: &BlobRef) {
    let mut buf = old.borrow_mut();
    if matches!(buf.file_streams.underlying, Underlying::Released { .. }) {
        buf.file_streams.underlying = Underlying::Reopened(new.clone());
    }
}

/// `File.Len`, `File.Seek` and `File.Write` on a File that got an `OutStream` while its underlying stream was closed: main
/// refused that `OutStream`, and BC raises for these.
pub(crate) fn behind_check(buf: &BlobBuf, what: &str) -> Result<(), Signal> {
    if matches!(
        buf.file_streams.underlying,
        Underlying::Closed { stream_behind: true }
    ) {
        return unsupported(format!(
            "{what} after File.CreateOutStream behind Query.SaveAsCsv (BC raises an error that is not served)"
        ));
    }
    Ok(())
}

/// Refuses a write into the `OutStream` of a File whose underlying stream is closed, by a writer whose error is not
/// measured: `WriteText` ([`write_text_check`]), `Query.SaveAsCsv` and `XmlDocument.WriteTo` ([`write_mode_check`]) are.
/// Main writes on, which passes a test that fails in BC.
pub fn closed_check(buf: &BlobBuf) -> Result<(), Signal> {
    if matches!(
        buf.file_streams.underlying,
        Underlying::Closed { .. } | Underlying::Released { stream_behind: true }
    ) {
        return unsupported(
            "a write into the OutStream of a File after Query.SaveAsCsv closed it (the error of this writer is not measured)",
        );
    }
    Ok(())
}

fn closed_stream_error(message: &str, code: &str) -> Signal {
    assume(Assumption::XmlWriteDeclaredEncoding);
    Signal::Error(Box::new(crate::native::AlError {
        message: message.into(),
        code: code.into(),
        ..Default::default()
    }))
}

fn write_mode_error() -> Signal {
    closed_stream_error(
        "The current setting of the WriteMode property is incompatible with the operation.",
        "StreamAccess",
    )
}

/// `Query.SaveAsCsv` and `XmlDocument.WriteTo` into the `OutStream` buffer `blob` (assumed `xml-write-declared-encoding`).
pub fn write_mode_check(blob: &BlobRef) -> Result<(), Signal> {
    if is_closed(&blob.borrow()) {
        return Err(write_mode_error());
    }
    Ok(())
}

/// A read from an `InStream` on a File whose underlying stream is closed (assumed `xml-write-declared-encoding`).
pub(crate) fn read_text_check(stream: Option<&Value>) -> Result<(), Signal> {
    let Some(Value::Library(_, h)) = stream else {
        return Ok(());
    };
    match &*h.borrow() {
        LibraryValue::InStream(s) => match &s.source {
            Source::Live(b) => write_mode_check(b),
            Source::Snapshot(_) => Ok(()),
        },
        _ => Ok(()),
    }
}

/// `OutStream.WriteText(Text)`: an old stream of a File that was closed and opened again writes into the new buffer; while
/// the underlying stream is closed it raises (assumed `xml-write-declared-encoding`).
pub fn write_text_check(stream: Option<&Value>) -> Result<(), Signal> {
    let Some(Value::Library(_, h)) = stream else {
        return Ok(());
    };
    let LibraryValue::OutStream(b, ..) = &mut *h.borrow_mut() else {
        return Ok(());
    };
    loop {
        let next = match &b.borrow().file_streams.underlying {
            Underlying::Reopened(next) => next.clone(),
            _ => break,
        };
        assume(Assumption::XmlWriteDeclaredEncoding);
        *b = next;
    }
    if is_closed(&b.borrow()) {
        return Err(closed_stream_error(
            "Unable to write data to stream.",
            "StreamIO:StreamAccess",
        ));
    }
    Ok(())
}

/// A use of an `InStream` on a file: refuses after a seek that followed an earlier use, and notes the use.
pub fn in_use_check(buf: &mut BlobBuf) -> Result<(), Signal> {
    if !buf.file {
        return Ok(());
    }
    if buf.file_streams.refuse_read {
        return unsupported(
            "read of an InStream on a file after a Seek that followed a read (where it reads is not pinned)",
        );
    }
    buf.file_streams.read = true;
    Ok(())
}

/// [`in_use_check`] for the fast read path, whose stream guard is an `Option`.
pub fn read_check(live: &mut Option<std::sync::RwLockWriteGuard<'_, BlobBuf>>) -> Result<(), Signal> {
    match live.as_mut() {
        Some(buf) => in_use_check(buf),
        None => Ok(()),
    }
}
