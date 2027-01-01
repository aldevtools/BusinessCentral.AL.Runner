//! WHEN and WHAT a Delete or a Modify lets go of (al-runner issue 12828; assumption `media-released-after-delete-events`).
//! One rule for every write of AL code (corpus-pr3212:"LT MRM Tests"/A00_Base and its 65 sibling cells):
//! - a write lets go after all its AL code has run: a `Delete` after the extensions' OnAfterDelete and OnAfterDeleteEvent,
//!   a `Modify` after OnAfterModifyEvent, a `DeleteAll` after its last row (`delete_all_media.rs`). Who holds a media or
//!   set is asked at that moment, and an error before it releases nothing;
//! - a delete lets go of every Media, and of one MediaSet: the first that holds items and that no row holds
//!   (`first_free_set`). The items of its other sets stay;
//! - a `Modify` lets go of a Media it replaced, and, as a `Modify` statement of AL code on a Record variable, of a Media
//!   or MediaSet it cleared and of a MediaSet it replaced (`media_let_go_by_modify`).
//!
//! A deleted row of any other route (a RecordRef or FlowField-filtered `DeleteAll`, a statement `Session::set_rule` does
//! not take, a `Delete(false)` of a row with two sets) releases at its store delete, as before: those shapes are not
//! measured.
//!
//! The assumption is noted where the result shows: at a read of a media that is still there or gone because of it
//! (`MediaStore::note_read`, `note_table_read`) or of a set it emptied (`note_members_read`), not at the write. A delete
//! of a row whose set another row holds notes it at once. A cleared Media or MediaSet that no row held at the write
//! leaves without the note: Y48FindOrphans.al:412 `FO_ClearedField` pins that.

use super::delete_all_media::{MediaHeld, StatementMedia, media_fields};
use super::sql_range::ModifyCaller;
use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// What one row's write still has to let go of once the code behind it has run.
#[derive(Default)]
pub(super) struct PendingMedia {
    media: Vec<(usize, [u8; 16])>,
    sets: Vec<(usize, [u8; 16])>,
    /// A Modify cleared these Media, and it let go of `sets`.
    cleared: Vec<(usize, [u8; 16])>,
    /// The cleared Media and MediaSet ids that no row held at the write: corpus `FO_ClearedField` pins that they leave, so
    /// their absence carries no assumption. That of everything else a Modify takes out does.
    pinned: Vec<[u8; 16]>,
    by_modify: bool,
}

impl Session {
    /// The store deleted a row of `t` that held `held`. A row of a `DeleteAll` with `rule` is noted for the end of the
    /// statement. A `Delete` of one row (`own_delete`, `Delete(run)`) gives back what `release_pending` lets go of. Any
    /// other row releases at once, and so does a `Delete(false)` of a row with two sets (not measured).
    pub(super) fn media_at_store_delete(
        &mut self,
        cx: &al_data::AccessContext,
        t: &TableDef,
        held: MediaHeld,
        rule: Option<&StatementMedia>,
        (own_delete, run): (bool, bool),
    ) -> Result<PendingMedia, Signal> {
        if let Some(rule) = rule {
            if rule.runs_after_code {
                self.hold_back(cx, t, &held.media, &held.sets)?;
            }
            self.note_row(rule, held);
            return Ok(PendingMedia::default());
        }
        if !own_delete || !run && held.sets.len() > 1 {
            for (i, id) in held.media {
                self.release_media(cx, t, i, id)?;
            }
            for (i, set) in held.sets {
                self.refuse_shared_set(cx, t, i, set)?;
                let items = self.set_items(set);
                self.remove_media_items(items);
            }
            return Ok(PendingMedia::default());
        }
        for &(_, id) in &held.media {
            self.refuse_stored_tenant_media(id)?;
        }
        self.hold_back(cx, t, &held.media, &held.sets)?;
        Ok(PendingMedia {
            media: held.media,
            sets: held.sets,
            ..Default::default()
        })
    }

    /// Marks the media and the set items of a written row that no row holds any more: a release of each of them at this
    /// write would take them out here, so a read of one that is still there is a flagged pass (`MediaStore::note_read`).
    /// A set that another row still holds is the assumption's own answer, whatever is read.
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
            if self.row_holds_guid(cx, t, i, set)? {
                assume(Assumption::MediaReleasedAfterDeleteEvents);
            } else {
                gone.extend(self.set_items(set));
            }
        }
        let mut held_back = self.media.held_back.borrow_mut();
        for id in gone {
            held_back.entry(id).or_insert(false);
        }
        Ok(())
    }

    /// Lets go of `pending`: a media or set that a row holds by now stays (a copy or re-insert of the row by the code
    /// behind the write). The items of the released set leave its membership too, which `MediaStore` marks.
    pub(super) fn release_pending(
        &mut self,
        cx: &al_data::AccessContext,
        t: &TableDef,
        pending: PendingMedia,
    ) -> Result<(), Signal> {
        for &(i, id) in pending.media.iter().chain(&pending.cleared) {
            self.release_media(cx, t, i, id)?;
        }
        let mut let_go: Vec<_> = pending.cleared.iter().map(|&(_, id)| id).collect();
        if let (Some(set), _) = self.first_free_set(cx, t, &pending.sets)? {
            let items = self.set_items(set);
            if !pending.by_modify {
                self.release_set_items(set, items);
                self.media.emptied_sets.borrow_mut().insert(set);
            } else if self.sets_sharing(set, &items).is_empty() {
                if !pending.pinned.contains(&set) {
                    let_go.extend(&items);
                }
                self.release_set_items(set, items);
                self.media.emptied_sets.borrow_mut().insert(set);
            }
        }
        let objects = self.media.objects.borrow();
        let gone = let_go
            .into_iter()
            .filter(|id| !objects.contains_key(id) && !pending.pinned.contains(id));
        self.media.gone_by_modify.borrow_mut().extend(gone);
        Ok(())
    }

    /// The one MediaSet a delete lets go of: the first of `sets` (the order of the rows, then of the fields) that holds
    /// items and that no row of `t` holds (corpus-pr3212:"LT MRM Tests"/D_TwoSets,
    /// corpus-pr3212:"LT MRM Tests"/D_TwoSets_FirstHeld). And whether a held one was passed over.
    pub(super) fn first_free_set(
        &mut self,
        cx: &al_data::AccessContext,
        t: &TableDef,
        sets: &[(usize, [u8; 16])],
    ) -> Result<(Option<[u8; 16]>, bool), Signal> {
        let mut passed_held = false;
        for &(pos, set) in sets {
            if self.set_items(set).is_empty() {
                continue;
            }
            if !self.row_holds_guid(cx, t, pos, set)? {
                return Ok((Some(set), passed_held));
            }
            passed_held = true;
        }
        Ok((None, passed_held))
    }

    /// The items `set` lists.
    pub(super) fn set_items(&self, set: [u8; 16]) -> Vec<[u8; 16]> {
        self.media.sets.borrow().get(&set).cloned().unwrap_or_default()
    }

    /// The other sets that list one of `items`.
    pub(super) fn sets_sharing(&self, set: [u8; 16], items: &[[u8; 16]]) -> Vec<[u8; 16]> {
        let sets = self.media.sets.borrow();
        sets.iter()
            .filter(|(s, members)| **s != set && items.iter().any(|i| members.contains(i)))
            .map(|(s, _)| *s)
            .collect()
    }

    /// A row of a `DeleteAll` that `Session::set_rule` does not take, whose MediaSet another row still holds: what happens
    /// to its items is not pinned.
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

    /// What a Modify that stored `row` over `old` stopped holding, which `release_pending` lets go of after the code behind
    /// the Modify: a Media it replaced (corpus:"LT AR Record Probes"/Media_ImportStream_OnFilledField), a Media or MediaSet
    /// it cleared (Y48FindOrphans.al:412 `FO_ClearedField`, corpus-pr3212:"LT MRM Tests"/K_ClearMedia,
    /// corpus-pr3212:"LT MRM Tests"/K_ClearSet), a MediaSet it replaced. Not measured, so the value stays as before: a
    /// cleared Media or a MediaSet of a Modify that is no statement on a Record variable (a RecordRef, a page, ModifyAll),
    /// of a platform table or of a record of another company, a cleared Media whose Tenant Media row an AL Insert stored,
    /// two MediaSets let go of by one Modify, and a set that shares an item with another set (`release_pending`).
    pub(super) fn media_let_go_by_modify(
        &mut self,
        cx: &al_data::AccessContext,
        t: &TableDef,
        rec: &Rec,
        old: Option<&[Value]>,
        row: &[Value],
        caller: ModifyCaller,
    ) -> Result<PendingMedia, Signal> {
        let mut pending = PendingMedia {
            by_modify: true,
            ..Default::default()
        };
        let (media, sets) = media_fields(t);
        let Some(old) = old else {
            return Ok(pending);
        };
        if rec.borrow().temporary || (media.is_empty() && sets.is_empty()) {
            return Ok(pending);
        }
        let app_table = self.engine.program.objects[t.object as usize]
            .id
            .is_some_and(|id| id < 2_000_000_000);
        let measured = caller == ModifyCaller::Statement && app_table && rec.borrow().company.is_none();
        let (was, now) = (MediaHeld::of_row(t, old), MediaHeld::of_row(t, row));
        for (i, id) in was.media {
            match now.media.iter().find(|(n, _)| *n == i) {
                Some((_, new)) if *new == id => {}
                Some(_) => {
                    self.refuse_stored_tenant_media(id)?;
                    pending.media.push((i, id));
                }
                None if measured && !self.is_stored_tenant_media_id(id) => {
                    pending.cleared.push((i, id));
                    if !self.row_holds_guid(cx, t, i, id)? {
                        pending.pinned.push(id);
                    }
                }
                None => {}
            }
        }
        pending.sets = was.sets;
        pending.sets.retain(|held| measured && !now.sets.contains(held));
        if pending.sets.len() > 1 {
            pending.sets.clear();
        }
        if let [(i, set)] = pending.sets[..]
            && now.sets.iter().all(|(n, _)| *n != i)
            && !self.row_holds_guid(cx, t, i, set)?
        {
            pending.pinned.push(set);
        }
        self.hold_back(cx, t, &pending.media, &[])?;
        Ok(pending)
    }
}
