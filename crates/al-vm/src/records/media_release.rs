//! WHEN a Delete or a Modify lets go of Media and MediaSet items (al-runner issue 12828; assumption
//! `media-released-after-delete-events`). BC lets go after the code that runs behind the write: a `Delete` of one row after
//! the extensions' OnAfterDelete and OnAfterDeleteEvent, a `Modify` that replaced a media after OnAfterModifyEvent, a
//! `DeleteAll` after its last row (`delete_all_media.rs`). Who holds a media or set is asked at that moment, and an error
//! before it releases nothing. The refusals of a release stay where the row is written.
//!
//! A deleted row of any other route (a RecordRef or FlowField-filtered `DeleteAll`, a statement `Session::set_rule` does
//! not take) releases at its store delete, as before: those shapes are not measured.
//!
//! The assumption is noted where the later release shows: at a read of a held back media (`hold_back`,
//! `MediaStore::note_read`) or of a set this emptied (`MediaStore::note_members_read`), not at the write.

use super::delete_all_media::{MediaHeld, StatementMedia};
use super::*;

/// What one row's write still has to let go of once the code behind it has run.
#[derive(Default)]
pub(super) struct PendingMedia {
    media: Vec<(usize, [u8; 16])>,
    sets: Vec<(usize, [u8; 16])>,
}

impl Session {
    /// The store deleted a row of `t` that held `held`. A row of a `DeleteAll` with `rule` is noted for the end of the
    /// statement. A `Delete` of one row (`own_delete`, `Delete(run)`) checks the refusals now and gives back what
    /// `release_pending` lets go of. Any other row releases at once.
    pub(super) fn media_at_store_delete(
        &mut self,
        cx: &al_data::AccessContext,
        t: &TableDef,
        held: MediaHeld,
        rule: Option<&StatementMedia>,
        own_delete: bool,
    ) -> Result<PendingMedia, Signal> {
        if let Some(rule) = rule {
            if rule.runs_after_code {
                self.hold_back(cx, t, &held.media, &held.sets)?;
            }
            self.note_row(rule, held);
            return Ok(PendingMedia::default());
        }
        if !own_delete {
            for (i, id) in held.media {
                self.release_media(cx, t, i, id)?;
            }
            for (i, set) in held.sets {
                self.refuse_shared_set(cx, t, i, set)?;
                let items = self.media.sets.borrow().get(&set).cloned().unwrap_or_default();
                self.remove_media_items(items);
            }
            return Ok(PendingMedia::default());
        }
        for &(_, id) in &held.media {
            self.refuse_stored_tenant_media(id)?;
        }
        for &(i, set) in &held.sets {
            self.refuse_shared_set(cx, t, i, set)?;
        }
        self.hold_back(cx, t, &held.media, &held.sets)?;
        Ok(PendingMedia {
            media: held.media,
            sets: held.sets,
        })
    }

    /// Marks the media and the set items of a written row that no row holds any more: a release at this write would take
    /// them out here, so a read of one until they go (or after, when they stay) is a flagged pass (`MediaStore::note_read`).
    fn hold_back(
        &mut self,
        cx: &al_data::AccessContext,
        t: &TableDef,
        media: &[(usize, [u8; 16])],
        sets: &[(usize, [u8; 16])],
    ) -> Result<(), Signal> {
        let mut gone = Vec::new();
        for &(i, id) in media {
            if !self.row_holds_guid(cx, t, i, id)? {
                gone.push(id);
            }
        }
        for &(i, set) in sets {
            if !self.row_holds_guid(cx, t, i, set)? {
                gone.extend(self.media.sets.borrow().get(&set).into_iter().flatten());
            }
        }
        let mut held_back = self.media.held_back.borrow_mut();
        for id in gone {
            held_back.entry(id).or_insert(false);
        }
        Ok(())
    }

    /// Lets go of `pending`: a media or set that a row holds by now stays (a copy or re-insert of the row by the code
    /// behind the write). The items of a released set leave its membership too, which `MediaStore` marks.
    pub(super) fn release_pending(
        &mut self,
        cx: &al_data::AccessContext,
        t: &TableDef,
        pending: PendingMedia,
    ) -> Result<(), Signal> {
        for (i, id) in pending.media {
            self.release_media(cx, t, i, id)?;
        }
        for (i, set) in pending.sets {
            if self.row_holds_guid(cx, t, i, set)? {
                continue;
            }
            let items = self.media.sets.borrow().get(&set).cloned().unwrap_or_default();
            if !items.is_empty() {
                self.release_set_items(set, items);
                self.media.emptied_by_delete.borrow_mut().insert(set);
            }
        }
        Ok(())
    }

    /// A Delete of a row whose MediaSet another row still holds: what happens to its items is not pinned.
    fn refuse_shared_set(
        &mut self,
        cx: &al_data::AccessContext,
        t: &TableDef,
        pos: usize,
        set: [u8; 16],
    ) -> Result<(), Signal> {
        if self.row_holds_guid(cx, t, pos, set)? {
            return unsupported(
                "a Delete of a row whose MediaSet another row still holds (what happens to its Tenant Media rows is not pinned)",
            );
        }
        Ok(())
    }

    /// The media a Modify that stored `row` over `old` replaced, which `release_pending` lets go of after the code behind
    /// the Modify (corpus:"LT AR Record Probes"/Media_ImportStream_OnFilledField). Only a media replaced by another is
    /// pinned; a cleared field keeps it, and the caller leaves a temporary record out.
    pub(super) fn media_replaced_by_modify(
        &mut self,
        cx: &al_data::AccessContext,
        t: &TableDef,
        old: &[Value],
        row: &[Value],
    ) -> Result<PendingMedia, Signal> {
        let mut pending = PendingMedia::default();
        for (i, f) in t.fields.iter().enumerate() {
            if !matches!(f.ty, RtType::Library(al_builtins::library_kind::LibraryKind::Media)) {
                continue;
            }
            if let (Value::Guid(was), Value::Guid(now)) = (&old[i], &row[i])
                && was != now
                && *was != [0; 16]
                && *now != [0; 16]
            {
                self.refuse_stored_tenant_media(*was)?;
                pending.media.push((i, *was));
            }
        }
        self.hold_back(cx, t, &pending.media, &[])?;
        Ok(pending)
    }
}
