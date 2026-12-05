//! `CopyStream(OutStream, InStream)` and `CopyStream(OutStream, InStream, Count)` where both streams belong to the same Blob
//! (assumption `copystream-same-blob-doubles`). BC gives the streams of one Blob one shared position: the place the OutStream
//! writes next ([`crate::stream::BlobBuf::write_pos`]). The copy reads from that position, not from the InStream's own one, and
//! writes what it read right after it. Corpus PR 1848 (merged, not in the pin yet) measured ImageHandlerScale.al:555 (Image
//! Handler Management.ScaleDownFromBlob within its limits: the Blob then holds its bytes twice) on BC 27.5, 28.5 and 29.0. The
//! corpus probe ImageHandlerSelfCopy.al (al-runner issue 10021) measured the orders: the InStream created before or after the
//! OutStream, read from first, one or two writes first, the byte-count form, InStream uses after the CreateOutStream, an InStream
//! created after a write and a JSON WriteTo before the copy. A use of the InStream does not move the shared position.
//!
//! A typed read of the InStream keeps its own position: corpus:"Probe Streams Contracts"/InStream_CreatedBeforeAWrite_SeesTheWrite
//! reads from 0 after a write moved the shared position to 5. So the shared position is read only here.
//!
//! Entry point: [`shared_start`].

use crate::assumptions::{Assumption, hit};
use crate::stream::{BlobRef, InState};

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
/// (OutWritten_ThenInCreated_Copy) and position 0 again after a JSON WriteTo (OutJsonWriteTo_ThenCopy).
/// The Blob holds bytes, all of them loaded and none of them a mark: an empty Blob copies nothing either way.
pub(crate) fn shared_start(out: &BlobRef, src: &InState) -> Option<usize> {
    let src_blob = src.live_blob()?;
    if !std::sync::Arc::ptr_eq(src_blob, out) {
        return None;
    }
    let buf = out.borrow();
    let known = buf.shared_pos_edits == Some(buf.content_edits);
    if !(known && buf.loaded && buf.render_pending.is_none() && !buf.bytes.is_empty()) {
        return None;
    }
    let start = buf.write_pos.min(buf.bytes.len());
    hit(Assumption::CopystreamSameBlobDoubles).then_some(start)
}
