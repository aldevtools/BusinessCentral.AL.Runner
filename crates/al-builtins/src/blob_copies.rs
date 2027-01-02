//! Copies of a Blob buffer: which `BlobBuf` fields a stored row, a read of a row and a record assignment keep. Callers use
//! them through `crate::stream`.

use crate::assumptions::{Assumption, assume};
use crate::record_fields::Fields;
use crate::stream::{BlobBuf, BlobCell, BlobRef, new_blob};
use crate::value::Value;
use std::collections::HashMap;
use std::sync::Arc;
use std::sync::atomic::{AtomicU32, Ordering};

/// The link between buffers that were one buffer before a second holder took its own copy ([`own_content`]). `writes`
/// counts the content writes into all of them, `seen` those this buffer holds. While the two are equal, this buffer shows
/// what the one shared buffer would show.
#[derive(Debug, Clone, Default)]
pub struct SharedBefore {
    writes: Arc<AtomicU32>,
    seen: u32,
}

/// The buffers of one session copied for another (the login image and each session made from it): linked buffers stay linked
/// to each other, with a counter of their own, so a write in one session flags no look in another.
#[derive(Default)]
pub struct SessionCopies(HashMap<*const AtomicU32, Arc<AtomicU32>>);

impl SessionCopies {
    pub fn copy(&mut self, b: &BlobBuf) -> BlobBuf {
        let mut own = b.clone();
        if let Some(s) = &mut own.shared_before {
            let count = s.writes.load(Ordering::Relaxed);
            let writes = self.0.entry(Arc::as_ptr(&s.writes));
            s.writes = writes.or_insert_with(|| Arc::new(count.into())).clone();
        }
        own
    }
}

impl BlobBuf {
    /// A write changed this buffer's content in place: no variable that holds it shows the saved state any more
    /// (`BlobRef::saved`). A new `OutStream` without a write is no content write. The buffers it was one with do not receive the write.
    pub fn content_written(&mut self) {
        self.saved_epoch = self.saved_epoch.wrapping_add(1);
        if let Some(s) = &mut self.shared_before {
            s.writes.fetch_add(1, Ordering::Relaxed);
            s.seen = s.seen.wrapping_add(1);
        }
    }

    /// How many other buffers are one with this one but for the copy a second holder took ([`own_content`]).
    pub fn split_holders(&self) -> usize {
        let linked = self.shared_before.as_ref().map(|s| Arc::strong_count(&s.writes));
        linked.map_or(0, |n| n - 1)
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

    /// The first write, of `len` bytes, into a record's Blob whose stored content nobody loaded (a temporary record read
    /// with Get, or a copy of such a record): as in a database row's, the record held none of the content, so the write is
    /// all of it (corpus PR 2574). Writing over from the start gives the same content unless the write is shorter. The pinned
    /// corpus shows that case for every copy, not for a temporary record's own read ([`BlobBuf::own_temp_read`]): there the
    /// content is marked until a later write reaches the end of the stored content.
    pub(crate) fn replace_unread_content(&mut self, len: usize) {
        let stored = self.bytes.len().max(self.replaced_longer.unwrap_or(0));
        self.replaced_longer = (self.own_temp_read && len < stored).then_some(stored);
        self.bytes.clear();
        self.render_pending = None;
    }

    /// What stands between AL and the content: the mark of content that is refused, or `None`. Every reader of the content
    /// asks here, so content that only `blob-compare-record-states` gives ([`BlobBuf::replaced_longer`]) is flagged where it
    /// becomes visible. A write, a save or a copy is no read.
    pub fn content_mark(&self) -> Option<&Arc<str>> {
        if self.replaced_longer.is_some() {
            assume(Assumption::BlobCompareRecordStates);
        }
        self.render_pending.as_ref()
    }
}

/// The buffer a second holder of the value in `b` takes: Business Central gives every holder its own Blob content, in
/// every state of the value (loaded, saved, written, never loaded, empty), of stored and of temporary records. The copy keeps
/// every mark and the saved state of `b`'s slot, so it shows what `b` shows until one of the two changes; the change does not
/// reach the other, and a look at the other after it is flagged ([`SharedBefore`], `blob-compare-record-states`; corpus PR
/// 2574). The one hand-over that shares is `RecordRef := RecordRef`: both variables hold one record there.
pub fn own_content(b: &BlobRef) -> BlobRef {
    b.borrow_mut().shared_before.get_or_insert_default();
    let copy = b.borrow().clone();
    own_slot(b, copy)
}

/// [`own_content`] without the link, so no later look is flagged: for the hand-overs where the pinned corpus proves that the
/// new holder has its own content. A by-value record parameter and a record put into a Variant:
/// corpus:"LT BC4 ByValue Stored", corpus:"LT BC4 ByValue Temp", corpus:"LT BC4 Sequences". RecordRef.GetTable of a Record,
/// not of a Variant: corpus:"LT BC3 Temp Moves"/ShareMoveTemp, corpus:"LT BC4 RecordRef".
pub fn proven_own_content(b: &BlobRef) -> BlobRef {
    let mut copy = b.borrow().clone();
    copy.shared_before = None;
    own_slot(b, copy)
}

/// `copy` as a buffer of its own that keeps the saved state of `b`'s slot.
fn own_slot(b: &BlobRef, copy: BlobBuf) -> BlobRef {
    let mut own = BlobRef::of(BlobCell::new(BlobBuf {
        own_temp_read: false,
        ..copy
    }));
    own.set_saved(b.saved());
    own
}

/// [`own_content`] for every Blob of `fields`, which a record variable just took over from another one as they are.
pub fn own_contents(fields: &mut Fields) {
    // A shared buffer holds no Blob (`Fields`); walking it mutably would only copy it.
    if fields.is_shared() {
        return;
    }
    for v in fields {
        if let Value::Blob(b) = v {
            *b = own_content(b);
        }
    }
}

/// [`proven_own_content`] for the Blobs of `fields`, at the positions `blobs` of the table's Blob fields: a call hands
/// records over all the time, and a table without a Blob field pays nothing.
pub fn proven_own_contents(fields: &mut Fields, blobs: impl IntoIterator<Item = usize>) {
    if fields.is_shared() {
        return;
    }
    for pos in blobs {
        if let Some(Value::Blob(b)) = fields.get_mut(pos) {
            *b = proven_own_content(b);
        }
    }
}

/// The unloaded copy a Get of a temporary record hands out for a persisted Blob.
pub fn copy_blob_temp_row(b: &BlobRef) -> BlobRef {
    let c = copy_blob(b, false);
    {
        let mut own = c.borrow_mut();
        own.temp_row = true;
        own.own_temp_read = true;
    }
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
        replaced_longer: b.replaced_longer,
        saved_output: b.saved_output.clone(),
        call_stack_text: b.call_stack_text,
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
    copy.replaced = crate::stream::Replaced::No;
    copy.temp_read = false;
    copy.own_temp_read = false;
    copy.shared_pos = None;
    copy.line_breaks = crate::stream_line_breaks::LineBreakHistory::cleared(copy.content_edits);
    BlobRef::of(BlobCell::new(copy))
}

/// The unloaded copy a read of a database row hands out (`BlobBuf::db_row`), of a field whose `Compressed` property is
/// false when `uncompressed`.
pub fn copy_blob_db_row_of(b: &BlobRef, uncompressed: bool) -> BlobRef {
    let c = copy_blob(b, false);
    {
        let mut c = c.borrow_mut();
        c.db_row = true;
        c.uncompressed = uncompressed;
    }
    c
}
