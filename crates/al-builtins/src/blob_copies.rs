//! Copies of a Blob buffer: which `BlobBuf` fields a stored row, a read of a row and a record assignment keep. Callers use
//! them through `crate::stream`.

use crate::assumptions::{Assumption, assume};
use crate::stream::{BlobBuf, BlobCell, BlobRef, new_blob};
use crate::value::{RecordState, Value};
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
    /// A write changed this buffer's content in place. The buffers it was one with do not receive it.
    pub fn content_written(&mut self) {
        self.saved_write = false;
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

/// The copy a write of a saved value into one field takes while another holder has the buffer `b`: the target does not take
/// the saved state (`BlobBuf::saved_write`), and one buffer cannot hold both. Everything else stays as the shared buffer has
/// it, and the two stay linked ([`SharedBefore`]).
pub fn copy_for_field_write(b: &BlobRef) -> BlobRef {
    let copy = linked_copy(b);
    copy.borrow_mut().saved_write = false;
    copy
}

/// The saved state belongs to the record variable that saved (`BlobBuf::saved_write`, corpus PR 2497): before a save or a
/// `CalcFields` changes it on the field value `b`, a record whose buffer a second record can hold takes its own, linked
/// ([`SharedBefore`]).
pub fn own_save_state(b: &mut BlobRef) {
    if b.borrow().in_two_records && Arc::strong_count(b) > 1 {
        *b = linked_copy(b);
    }
}

/// A second record takes over the buffers in `fields` without a move of each Blob (`blob_transfer::moved`): each buffer
/// another holder has is in two records from here (`BlobBuf::in_two_records`), so a save or `CalcFields` of one record
/// leaves the other's saved state (corpus, Y49BlobSaveMoves.al: `SetTable(Rec, false)`, `GetTable` of a Variant that
/// holds a RecordRef, `Duplicate`). What is shared stays shared.
pub fn held_by_second_record(fields: &[Value]) {
    for v in fields {
        if let Value::Blob(b) = v
            && Arc::strong_count(b) > 1
        {
            b.borrow_mut().in_two_records = true;
        }
    }
}

/// The clone of a record that a second record variable or page holds ([`held_by_second_record`]).
pub fn second_record(rec: &RecordState) -> RecordState {
    let copy = rec.clone();
    held_by_second_record(&copy.fields);
    copy
}

fn linked_copy(b: &BlobRef) -> BlobRef {
    let mut copy = {
        let mut source = b.borrow_mut();
        source.shared_before.get_or_insert_default();
        source.clone()
    };
    copy.in_two_records = false;
    Arc::new(BlobCell::new(copy))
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
    std::sync::Arc::new(BlobCell::new(BlobBuf {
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
    copy.saved_write = false;
    copy.shared_before = None;
    copy.in_two_records = false;
    copy.assigned_unsaved = false;
    copy.never_loaded_insert = false;
    copy.temp_read = false;
    copy.shared_pos = None;
    copy.line_breaks = crate::stream_line_breaks::LineBreakHistory::cleared(copy.content_edits);
    std::sync::Arc::new(BlobCell::new(copy))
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
