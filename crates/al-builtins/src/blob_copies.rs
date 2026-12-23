//! Copies of a Blob buffer: which `BlobBuf` fields a stored row, a read of a row and a record assignment keep. Callers use
//! them through `crate::stream`.

use crate::assumptions::{Assumption, assume};
use crate::stream::{BlobBuf, BlobCell, BlobRef, new_blob};
use std::sync::Arc;
use std::sync::atomic::{AtomicU32, Ordering};

/// The link between buffers that were one buffer before a field write took its own copy ([`copy_for_field_write`]). `writes`
/// counts the content writes into all of them, `seen` those this buffer holds. While the two are equal, this buffer shows
/// what the one shared buffer would show.
#[derive(Debug, Clone, Default)]
pub struct SharedBefore {
    writes: Arc<AtomicU32>,
    seen: u32,
}

impl BlobBuf {
    /// A write changed this buffer's content in place, or a new `OutStream` was created on it: no variable that holds it
    /// shows the saved state any more (`BlobRef::saved`). The buffers it was one with do not receive the write.
    pub fn content_written(&mut self) {
        self.saved_epoch = self.saved_epoch.wrapping_add(1);
        if let Some(s) = &mut self.shared_before {
            s.writes.fetch_add(1, Ordering::Relaxed);
            s.seen = s.seen.wrapping_add(1);
        }
    }

    /// Every look at a buffer comes here ([`BlobCell::borrow`], [`BlobCell::borrow_mut`]). Where another buffer of the link
    /// was written, the one shared buffer would show that write and this one does not: the copy is what
    /// `blob-compare-record-states` assumes, so the test is flagged here, and nowhere while the two states are the same.
    pub(crate) fn looked_at(&self) {
        if let Some(s) = &self.shared_before
            && s.writes.load(Ordering::Relaxed) != s.seen
        {
            assume(Assumption::BlobCompareRecordStates);
        }
    }
}

/// The copy a write of a saved value into one field takes while another holder has the buffer `b` (corpus PR 2497,
/// Y49BlobSaveMoves.al: a later write into the source does not reach the target, and the reverse). The slot starts
/// without the saved state; everything else stays as the shared buffer has it, and the two stay linked ([`SharedBefore`]).
pub fn copy_for_field_write(b: &BlobRef) -> BlobRef {
    let copy = {
        let mut source = b.borrow_mut();
        source.shared_before.get_or_insert_default();
        source.clone()
    };
    BlobRef::of(BlobCell::new(copy))
}

/// The unloaded copy a Get of a temporary record hands out for a persisted Blob.
pub fn copy_blob_temp_row(b: &BlobRef) -> BlobRef {
    let c = copy_blob(b, false);
    c.borrow_mut().temp_row = true;
    c
}

/// The value `FieldRef.Value` hands out for a stored row's Blob with content that was not read with CalcFields: empty
/// (`HasValue` No, `Length` 0, corpus:"LT RfT Values"/QP_Blob_GetTable_ValueWithoutCalcFields), marked `unread_content`.
pub fn unread_content_blob() -> BlobRef {
    let b = new_blob();
    b.borrow_mut().unread_content = true;
    b
}

/// A copy with its own buffer (what a database table stores and returns).
pub fn copy_blob(b: &BlobRef, loaded: bool) -> BlobRef {
    let b = b.borrow();
    // The marks a copy keeps; every other field starts as a buffer's default (not written, not a row's, no stream).
    BlobRef::of(BlobCell::new(BlobBuf {
        bytes: b.bytes.clone(),
        loaded,
        fetched: loaded,
        render_pending: b.render_pending.clone(),
        inserted: b.inserted,
        utf16_binary: b.utf16_binary,
        ..Default::default()
    }))
}

/// The value `Target.Field := Source` stores when the source Blob is held elsewhere too (a field of another record, a
/// Variant): a buffer of its own with everything the source shows, so a later Clear of the source or a new write to it does
/// not reach the target, and the reverse (al-runner issue 7128): corpus:"LT BFA Blob Assign Copy"/RunCase
/// RunCase, corpus:"LT BFA Blob Assign Copy"/Importer, expected at corpus:"LT BFA Blob Assign Copy"/ExpectAll (temporary and stored tables). A record assignment copies its Blobs as
/// well (corpus:"LT PnA Blob AssignRename"/Assign_Temporary `copy-after-source-change`).
pub fn copy_for_assignment(b: &BlobRef) -> BlobRef {
    let mut copy = b.borrow().clone();
    copy.dotnet_view = 0;
    copy.dotnet_rewritten = false;
    copy.temp_inserted = false;
    copy.shared_before = None;
    copy.assigned_unsaved = false;
    copy.never_loaded_insert = false;
    copy.temp_read = false;
    copy.shared_pos = None;
    copy.line_breaks = crate::stream_line_breaks::LineBreakHistory::cleared(copy.content_edits);
    BlobRef::of(BlobCell::new(copy))
}

/// The unloaded copy a read of a database row hands out (`BlobBuf::db_row`).
pub fn copy_blob_db_row(b: &BlobRef) -> BlobRef {
    copy_blob_db_row_of(b, false)
}

/// [`copy_blob_db_row`] of a field whose `Compressed` property is false when `uncompressed`.
pub fn copy_blob_db_row_of(b: &BlobRef, uncompressed: bool) -> BlobRef {
    let c = copy_blob(b, false);
    {
        let mut c = c.borrow_mut();
        c.db_row = true;
        c.uncompressed = uncompressed;
    }
    c
}
