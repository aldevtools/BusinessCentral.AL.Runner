//! The `File` stream state a buffer keeps: the generation of its last `File.CreateOutStream` and whether an `InStream`
//! on it was used before a `Seek`. It decides which stream uses the assumption `file-seek-write-lands` measures and which
//! refuse, so the checks live here and `stream.rs` only calls them.

use crate::native::{Signal, unsupported};
use crate::stream::{BlobBuf, BlobRef};
use crate::value::{LibraryValue, Value};

/// The `File` stream state of a buffer ([`BlobBuf::file_streams`]).
#[derive(Debug, Clone, Default)]
pub struct FileStreams {
    /// The generation of the last `File.CreateOutStream` after a `Seek` on the buffer. A file's `OutStream` carries the
    /// generation it was made in: a stream of an older generation writing after a newer stream was created after a seek
    /// is not measured.
    pub stream_gen: u32,
    /// `Query.SaveAsCsv` wrote into the file's `OutStream` and closed it ([`closed_check`]).
    pub closed: bool,
    /// An `InStream` on this file was used: a `Seek` after that leaves the reads of it unmeasured.
    pub read: bool,
    /// A `Seek` came after a read from an `InStream` on this file: every later read of a stream on it refuses.
    pub refuse_read: bool,
    /// A second `File.CreateOutStream` was made on the file: BC gives each stream its own position (corpus PR 2976,
    /// `File_SecondStream_*`), the runner keeps one. So no position is kept, measured or served from then on: main's result.
    pub second: bool,
}

/// Notes a second `OutStream` on the file of `buf` ([`FileStreams::second`]).
pub(crate) fn second_stream(buf: &mut BlobBuf) {
    buf.file_streams.second = true;
    buf.line_breaks.measured_place = None;
}

/// Whether the stream stands in front of content only because the runner kept it there
/// (`stream_borrowed::keep_position`): on main it is behind the content, where main refuses a second `OutStream`.
pub(crate) fn mains_place_is_behind(buf: &BlobBuf) -> bool {
    buf.xml_position && !buf.bytes.is_empty() && buf.line_breaks.main_end.is_none_or(|(_, end)| end != 0)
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

/// Refuses a write into the `OutStream` of a file that `Query.SaveAsCsv` closed. BC raises an error for each writer; its text and
/// code are measured for `WriteText` alone ([`write_text_check`]). Main writes on, which passes a test that fails in BC.
pub fn closed_check(buf: &BlobBuf) -> Result<(), Signal> {
    if buf.file_streams.closed {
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
    let closed = matches!(&*h.borrow(), LibraryValue::OutStream(b, ..) if b.borrow().file_streams.closed);
    if !closed {
        return Ok(());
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
