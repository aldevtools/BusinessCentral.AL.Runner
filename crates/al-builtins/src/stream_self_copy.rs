//! `CopyStream(OutStream, InStream)` and `CopyStream(OutStream, InStream, Count)` where both streams belong to the same Blob
//! (assumption `copystream-same-blob-doubles`). BC gives the streams of one Blob one shared position: the place the OutStream
//! writes next ([`crate::stream::BlobBuf::write_pos`]). The copy reads from that position, not from the InStream's own one, and
//! writes what it read right after it. Corpus PR 1848 (merged, not in the pin yet) measured ImageHandlerScale.al:555 (Image
//! Handler Management.ScaleDownFromBlob within its limits: the Blob then holds its bytes twice) on BC 27.5, 28.5 and 29.0. The
//! corpus probe ImageHandlerSelfCopy.al (al-runner issue 10021) measured the orders: the InStream created before or after the
//! OutStream, read from first, one or two writes first, the byte-count form, InStream uses after the CreateOutStream, an InStream
//! created after a write, a JSON or XML document WriteTo before the copy, two copies and a count past the end after a write. A use
//! of the InStream does not move the shared position.
//!
//! A typed read of the InStream keeps its own position: corpus:"Probe Streams Contracts"/InStream_CreatedBeforeAWrite_SeesTheWrite
//! reads from 0 after a write moved the shared position to 5. So the shared position is read only here.
//!
//! The shared position is [`SharedPos`] on the Blob ([`crate::stream::BlobBuf::shared_pos`]). `CreateOutStream` sets it at
//! the write position ([`open`]). Only the measured writers carry it on ([`carry`]): `WriteText(Text)`, a same-Blob copy, a JSON
//! WriteTo and an XML document WriteTo (both put it back to 0: OutJsonWriteTo_ThenCopy, OutXmlWriteTo_ThenCopy). Every other
//! change of the bytes leaves it behind, and the copy then reads from the InStream's own position, as on main.
//!
//! Entry points: [`shared_start`], [`open`], [`carry`].

use crate::assumptions::{Assumption, hit};
use crate::native::Ctx;
use crate::stream::{BlobBuf, BlobRef, InState};

/// The position the streams of one Blob share, valid while the Blob is at the content edit and byte count it was set at.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct SharedPos {
    edits: u32,
    len: usize,
    at: usize,
}

impl SharedPos {
    pub(crate) fn parts(self) -> (u32, usize, usize) {
        (self.edits, self.len, self.at)
    }

    pub(crate) fn from_parts(edits: u32, len: usize, at: usize) -> Self {
        Self { edits, len, at }
    }
}

/// Where a measured writer leaves the shared position.
#[derive(Clone, Copy)]
pub(crate) enum After {
    /// After what it wrote: `WriteText(Text)` (OutWritten_ThenCopy, OutWrittenTwice_ThenCopy) and a same-Blob copy
    /// (OutCreated_CopyTwice: a second copy adds nothing).
    Written,
    /// Back at 0: a JSON WriteTo (OutJsonWriteTo_ThenCopy) and an XML document WriteTo (OutXmlWriteTo_ThenCopy: 96 bytes).
    Start,
}

fn set(buf: &mut BlobBuf, at: usize) {
    buf.shared_pos = Some(SharedPos {
        edits: buf.content_edits,
        len: buf.bytes.len(),
        at,
    });
}

fn current(buf: &BlobBuf) -> Option<usize> {
    let p = buf.shared_pos?;
    ((p.edits, p.len) == (buf.content_edits, buf.bytes.len())).then_some(p.at)
}

/// `CreateOutStream`: the streams of the Blob share the new stream's write position.
pub(crate) fn open(buf: &mut BlobBuf) {
    let at = buf.write_pos;
    set(buf, at);
}

/// Runs a measured writer on `b` and carries the shared position past it, when the Blob had one before.
pub(crate) fn carry<T>(
    b: &BlobRef,
    after: After,
    write: impl FnOnce() -> Result<T, crate::native::Signal>,
) -> Result<T, crate::native::Signal> {
    let shared = current(&b.borrow()).is_some();
    let done = write()?;
    if shared {
        let mut buf = b.borrow_mut();
        let at = match after {
            After::Written => buf.write_pos,
            After::Start => 0,
        };
        set(&mut buf, at);
    }
    Ok(done)
}

/// Where the copy from `src` into `out` starts reading, when both are streams of one Blob, else `None` (main's copy from the
/// InStream's own position). The answer is the Blob's shared position: the copy reads the bytes from there, the caller then sets
/// the write position after them and writes them there. Measured (corpus probe ImageHandlerSelfCopy.al, on a Temp Blob, a
/// temporary record's Blob field and an inserted database record's Blob field, 33 bytes): position 0 after `CreateOutStream`
/// with the InStream created before it, at its start or 2 characters on (InAtStart_ThenOut_Copy, InRead_ThenOut_Copy, also with
/// an ImageHandler constructor between: InAtStart_ThenOut_SizeBetween_Copy, InAtStart_SizeBefore_Out_Copy and their InRead_
/// forms), created after it (OutFirst_ThenIn_Copy), after one or two writes (OutWritten_ThenCopy, OutWrittenTwice_ThenCopy), and
/// the byte-count form from 0, after a read and after a write (CopyCount3, InRead_CopyCount3, OutWritten_ThenCopyCount3); after
/// a read, an EOS or a copy elsewhere of the InStream following the CreateOutStream (OutCreated_InRead_ThenCopy,
/// OutCreated_InEos_ThenCopy, OutCreated_InCopiedElsewhere_ThenCopy), the InStream created after a write
/// (OutWritten_ThenInCreated_Copy), position 0 again after a JSON WriteTo (OutJsonWriteTo_ThenCopy) and an XML document WriteTo
/// (OutXmlWriteTo_ThenCopy), and the end after a full copy (OutCreated_CopyTwice).
/// The Blob holds bytes, all of them loaded and none of them a mark: an empty Blob copies nothing either way.
pub(crate) fn shared_start(ctx: &dyn Ctx, out: &BlobRef, src: &InState) -> Option<usize> {
    let src_blob = src.live_blob()?;
    if !std::sync::Arc::ptr_eq(src_blob, out) {
        return None;
    }
    let buf = out.borrow();
    let at = current(&buf)?;
    if !(buf.loaded && buf.render_pending.is_none() && !buf.bytes.is_empty()) {
        return None;
    }
    let start = at.min(buf.bytes.len());
    // The version last: a major that inherits the answer marks the read only for the measured shape; a target with no measured
    // or inherited major keeps the copy from the InStream's own position.
    (ctx.copystream_self_copy_measured() && hit(Assumption::CopystreamSameBlobDoubles)).then_some(start)
}
