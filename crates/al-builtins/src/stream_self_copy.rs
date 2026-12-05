//! `CopyStream(OutStream, InStream)` and `CopyStream(OutStream, InStream, Count)` where both streams belong to the same Blob
//! (assumption `copystream-same-blob-doubles`). Corpus PR 1848 (merged, not in the pin yet) measured ImageHandlerScale.al:555, where
//! Image Handler Management.ScaleDownFromBlob within its limits runs `TempBlob.CreateInStream`, then `TempBlob.CreateOutStream`, then
//! copies the InStream into the OutStream: the Blob then holds its bytes twice (`png1x1 input length` 69, `blob length` 138; the
//! same for text, a PNG and a TIFF), on BC 27.5, 28.5 and 29.0. The corpus probe ImageHandlerSelfCopy.al (al-runner issue 10021)
//! measured the other orders [`shared_start`] serves. An InStream read from before the copy (measured when the read came before
//! the CreateOutStream, but the runtime does not record that), more writes and an empty Blob keep main's result.
//!
//! Entry point: [`shared_start`].

use crate::assumptions::{Assumption, hit};
use crate::stream::{BlobRef, InState};

/// Where BC's copy starts reading in a measured shape, else `None` (main's copy). BC's InStream and OutStream on one Blob share one
/// position: the copy reads from it and writes after what it read. Measured (corpus probe ImageHandlerSelfCopy.al, on a Temp Blob,
/// a temporary record's Blob field and an inserted database record's Blob field, 33 bytes): `src` reads the Blob `out` writes, it
/// was not read from, the Blob holds bytes, and either
/// - nothing was written since the `Blob.CreateOutStream` that made `out` (`out_edits`, the buffer's
///   [`crate::stream::BlobBuf::content_edits`] after that call) and `src` was created right before it (InAtStart_ThenOut_Copy,
///   with or without an ImageHandler constructor in between: InAtStart_ThenOut_SizeBetween_Copy, InAtStart_SizeBefore_Out_Copy)
///   or right after it (OutFirst_ThenIn_Copy): the copy reads from 0;
/// - `src` was created right before that call and `out` wrote once since (OutWritten_ThenCopy, one `WriteText('X')`): the copy
///   reads from where the write ended.
///
/// `counted`: the byte-count form, measured only in the first shape (CopyCount3).
pub(crate) fn shared_start(out: &BlobRef, out_edits: Option<u32>, src: &InState, counted: bool) -> Option<usize> {
    let src_blob = src.live_blob()?;
    if !std::sync::Arc::ptr_eq(src_blob, out) {
        return None;
    }
    let opened = out_edits?;
    let buf = out.borrow();
    if !(src.pos == 0 && buf.loaded && buf.render_pending.is_none() && !buf.bytes.is_empty()) {
        return None;
    }
    let in_right_before = src.created_edits.wrapping_add(1) == opened;
    let start = if buf.content_edits == opened && buf.write_pos == 0 && (in_right_before || src.created_edits == opened) {
        0
    } else if !counted && in_right_before && buf.content_edits == opened.wrapping_add(1) && buf.write_pos > 0 {
        buf.write_pos
    } else {
        return None;
    };
    hit(Assumption::CopystreamSameBlobDoubles).then_some(start)
}

/// The buffer's edit count right after the `Blob.CreateOutStream` that made the OutStream `v` holds.
pub(crate) fn out_edits(v: &crate::value::Value) -> Option<u32> {
    match v {
        crate::value::Value::Library(_, h) => match &*h.borrow() {
            crate::value::LibraryValue::OutStream(.., opened_at) => *opened_at,
            _ => None,
        },
        _ => None,
    }
}
