//! The `File` stream state a buffer keeps: the generation of its last `File.CreateOutStream` and whether an `InStream`
//! on it was used before a `Seek`. It decides which stream uses the assumption `file-seek-write-lands` measures and which
//! refuse, so the checks live here and `stream.rs` only calls them.

use crate::native::{Signal, unsupported};
use crate::stream::{BlobBuf, BlobRef};

/// The `File` stream state of a buffer ([`BlobBuf::file_streams`]).
#[derive(Debug, Clone, Default)]
pub struct FileStreams {
    /// The generation of the last `File.CreateOutStream` after a `Seek` on the buffer. A file's `OutStream` carries the
    /// generation it was made in: a stream of an older generation writing after a newer stream was created after a seek
    /// is not measured.
    pub stream_gen: u32,
    /// An `InStream` on this file was used: a `Seek` after that leaves the reads of it unmeasured.
    pub read: bool,
    /// A `Seek` came after a read from an `InStream` on this file: every later read of a stream on it refuses.
    pub refuse_read: bool,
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
