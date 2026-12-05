//! `CopyStream(OutStream, InStream)` where both streams belong to the same Blob. Corpus PR 1848 measured one shape
//! (merged, not in the pin yet; assumption `copystream-same-blob-doubles`): ImageHandlerScale.al:555, where Image Handler
//! Management.ScaleDownFromBlob within its limits runs `TempBlob.CreateInStream`, then `TempBlob.CreateOutStream`, then
//! copies the InStream into the OutStream. The Blob then holds its bytes twice (`png1x1 input length` 69,
//! `blob length` 138; the same for text, a PNG and a TIFF), on BC 27.5, 28.5 and 29.0. Every other order of the two
//! streams on one Blob keeps main's result until a probe measures it.
//!
//! Entry point: [`copies_onto_itself`].

use crate::assumptions::{Assumption, hit};
use crate::stream::{BlobRef, InState};

/// Whether a plain `CopyStream(out, src)` is the measured shape: `src` reads the Blob `out` writes, it stands at its start,
/// it was created right before the `Blob.CreateOutStream` that made `out` (`out_edits`, the buffer's
/// [`crate::stream::BlobBuf::content_edits`] after that call) and nothing changed the Blob since. The caller then appends the
/// whole content after itself.
pub(crate) fn copies_onto_itself(out: &BlobRef, out_edits: Option<u32>, src: &InState) -> bool {
    let Some(src_blob) = src.live_blob() else { return false };
    if !std::sync::Arc::ptr_eq(src_blob, out) {
        return false;
    }
    let buf = out.borrow();
    src.pos == 0
        && buf.write_pos == 0
        && buf.render_pending.is_none()
        && out_edits == Some(buf.content_edits)
        && src.created_edits.wrapping_add(1) == buf.content_edits
        && hit(Assumption::CopystreamSameBlobDoubles)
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
