//! The `File` stream state a buffer keeps: whether `Query.SaveAsCsv` closed the File's underlying .NET stream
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

/// The File's underlying .NET stream. `Query.SaveAsCsv` into an `OutStream` of the File closes it and leaves the AL File
/// open. What BC does behind `File.Seek`, `File.Close` or a `File.CreateOutStream` that follows is not served (al-runner
/// issue 12506): from there on the File keeps the answer it had without this state.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub(crate) enum Underlying {
    #[default]
    Open,
    Closed,
    /// No later save closes it.
    Unserved,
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
    buf.file_streams.underlying == Underlying::Closed
}

/// `Query.SaveAsCsv` wrote into an `OutStream` of the File: no position rule is measured behind it.
pub(crate) fn saved_as_csv(buf: &mut BlobBuf) {
    buf.file_streams.state = StreamState::Unmeasured;
    if buf.file_streams.underlying == Underlying::Open {
        buf.file_streams.underlying = Underlying::Closed;
    }
}

/// `File.Seek` or `File.Close` (and a `File.CreateOutStream` behind the save): no error of a closed stream from here on.
pub(crate) fn unserved(buf: &mut BlobBuf) {
    buf.file_streams.underlying = Underlying::Unserved;
}

fn closed_stream_error(message: &str, code: &str) -> Signal {
    assume(Assumption::XmlWriteDeclaredEncoding);
    Signal::Error(Box::new(crate::native::AlError {
        message: message.into(),
        code: code.into(),
        ..Default::default()
    }))
}

/// `Query.SaveAsCsv` and `XmlDocument.WriteTo` into the `OutStream` buffer `blob` (assumed `xml-write-declared-encoding`).
pub fn write_mode_check(blob: &BlobRef) -> Result<(), Signal> {
    if is_closed(&blob.borrow()) {
        return Err(closed_stream_error(
            "The current setting of the WriteMode property is incompatible with the operation.",
            "StreamAccess",
        ));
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

/// `OutStream.WriteText(Text)` while the File's underlying stream is closed (assumed `xml-write-declared-encoding`).
pub fn write_text_check(stream: Option<&Value>) -> Result<(), Signal> {
    let Some(Value::Library(_, h)) = stream else {
        return Ok(());
    };
    match &*h.borrow() {
        LibraryValue::OutStream(b, ..) if is_closed(&b.borrow()) => Err(closed_stream_error(
            "Unable to write data to stream.",
            "StreamIO:StreamAccess",
        )),
        _ => Ok(()),
    }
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
