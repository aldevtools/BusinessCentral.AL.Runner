//! The `File` stream state a buffer keeps: the generation of its last `File.CreateOutStream` and whether an `InStream`
//! on it was used before a `Seek`. It decides which stream uses the assumption `file-seek-write-lands` measures and which
//! refuse, so the checks live here and `stream.rs` only calls them.

use crate::native::{Signal, unsupported};
use crate::stream::{BlobBuf, BlobRef};
use crate::stream_state::StreamState;
use crate::value::{LibraryValue, Value};

/// The `File` stream state of a buffer ([`BlobBuf::file_streams`]).
#[derive(Debug, Clone, Default)]
pub struct FileStreams {
    /// The generation of the last `File.CreateOutStream` after a `Seek` on the buffer. A file's `OutStream` carries the
    /// generation it was made in: a stream of an older generation writing after a newer stream was created after a seek
    /// is not measured.
    pub stream_gen: u32,
    /// `Query.SaveAsCsv` wrote into an `OutStream` of the file ([`closed_check`]). Only a new `Create` or `Open`, which
    /// gives a new buffer, clears it.
    pub closed: bool,
    /// The File has had a second `OutStream` (`stream_state::file_out_opened`).
    pub(crate) second_out: bool,
    /// An `InStream` on this file was used: a `Seek` after that leaves the reads of it unmeasured.
    pub read: bool,
    /// A `Seek` came after a read from an `InStream` on this file: every later read of a stream on it refuses.
    pub refuse_read: bool,
    /// Which `OutStream`s the file has (`stream_state::state` answers it).
    pub(crate) state: StreamState,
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

/// Whether `Query.SaveAsCsv` closed the one `OutStream` of the file. With a second one no cell measures the error. Neither
/// fact depends on [`crate::stream_state::state`]: old content and an `InStream` do not open the stream again.
fn is_closed(buf: &BlobBuf) -> bool {
    buf.file_streams.closed && !buf.file_streams.second_out
}

/// Refuses a write into the `OutStream` of a file that `Query.SaveAsCsv` closed. BC raises an error for each writer; its text and
/// code are measured for `WriteText` alone ([`write_text_check`]). Main writes on, which passes a test that fails in BC.
pub fn closed_check(buf: &BlobBuf) -> Result<(), Signal> {
    if is_closed(buf) {
        return unsupported(
            "a write into the OutStream of a File after Query.SaveAsCsv closed it (the error is measured for WriteText only)",
        );
    }
    Ok(())
}

/// The error of `OutStream.WriteText` where [`closed_check`] refuses (assumed `xml-write-declared-encoding`).
pub fn write_text_check(stream: Option<&Value>) -> Result<(), Signal> {
    let Some(Value::Library(_, h)) = stream else {
        return Ok(());
    };
    match &*h.borrow() {
        LibraryValue::OutStream(b, ..) if is_closed(&b.borrow()) => {}
        _ => return Ok(()),
    }
    crate::assumptions::assume(crate::assumptions::Assumption::XmlWriteDeclaredEncoding);
    Err(Signal::Error(Box::new(crate::native::AlError {
        message: "Unable to write data to stream.".into(),
        code: "StreamIO:StreamAccess".into(),
        ..Default::default()
    })))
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
