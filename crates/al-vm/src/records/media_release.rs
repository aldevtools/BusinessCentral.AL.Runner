//! The one rule for what a write lets go of in Tenant Media and Tenant Media Set, and when (al-runner issue 12828;
//! assumption `media-released-after-delete-events`). It holds for `Delete`, `DeleteAll`, `Modify` and `ModifyAll`, with and
//! without RunTrigger, by a Record, a RecordRef, a page or a record of another company:
//! - a statement lets go once, after all its AL code has run (`release_statement_media`). An error before that lets go of
//!   nothing. A write that code makes is a statement of its own;
//! - a Media goes unless a stored row of the same table and company holds it in the same field;
//! - one MediaSet of the statement goes: the first, in the order of the rows and then of the fields, that holds items and
//!   that no such row holds (`first_free_set`). It loses its members, and each item goes unless another set that a row
//!   holds lists it (`release_first_set`).
//!
//! A platform table has no such moment: its rows let go at the store write (`release_platform_row`).
//!
//! The assumption is noted where the result shows. `mark_before` records for each id a write touches whether the answer
//! without the rule has it in Tenant Media; a read whose answer differs is flagged (`MediaStore::note_read`,
//! `note_table_read`, `note_members_read`). A cleared Media or MediaSet that no row held at a Modify statement gets no
//! mark: Y48FindOrphans.al:412 `FO_ClearedField` pins that it leaves.

use super::delete_all_media::{MediaHeld, StatementMedia};
use super::sql_range::ModifyCaller;
use super::*;
use crate::tenant_layouts::TENANT_REPORT_LAYOUT;
use al_builtins::assumptions::{Assumption, assume};

/// What the answer without the rule does with the items of a write, for the marks.
#[derive(Clone, Copy, PartialEq)]
pub(super) enum Before {
    /// It takes them out at the store write, when no row holds them.
    Removes,
    /// It leaves them in.
    Keeps,
}

impl Session {
    /// `t` is a table of an app, not of the platform.
    pub(super) fn is_app_table(&self, t: &TableDef) -> bool {
        self.engine.program.objects[t.object as usize]
            .id
            .is_some_and(|id| id < 2_000_000_000)
    }

    /// The store deleted a row of `t` that held `held`. A row of a `DeleteAll` is noted in its `statement`; a `Delete` of
    /// one row gives back a statement of its own, for `release_statement_media` after its code.
    pub(super) fn media_at_store_delete(
        &mut self,
        cx: &al_data::AccessContext,
        t: &TableDef,
        held: MediaHeld,
        statement: Option<&StatementMedia>,
    ) -> Result<Option<StatementMedia>, Signal> {
        if held.media.is_empty() && held.sets.is_empty() {
            return Ok(None);
        }
        if !self.is_app_table(t) {
            self.release_platform_row(cx, t, held)?;
            return Ok(None);
        }
        for &(_, id) in &held.media {
            self.refuse_stored_tenant_media(id)?;
        }
        if let Some(statement) = statement {
            self.note_row(cx, t, statement, held, Before::Removes)?;
            return Ok(None);
        }
        let own = StatementMedia::default();
        self.note_row(cx, t, &own, held, Before::Removes)?;
        Ok(Some(own))
    }

    /// The Delete of a platform row: its media leave at the store delete, before OnAfterDeleteEvent. On Tenant Report
    /// Layout they leave also while another row holds them. Other platform tables and MediaSets with a holder: not measured.
    fn release_platform_row(
        &mut self,
        cx: &al_data::AccessContext,
        t: &TableDef,
        held: MediaHeld,
    ) -> Result<(), Signal> {
        // The platform table whose Delete is measured to remove a media that another row still holds.
        let whoever_holds = self.engine.program.objects[t.object as usize].id == Some(TENANT_REPORT_LAYOUT);
        for (pos, id) in held.media {
            self.refuse_stored_tenant_media(id)?;
            if !self.row_holds_guid(cx, t, pos, id)? {
                self.remove_media_items([id]);
            } else if whoever_holds {
                self.mark_before(id, Before::Keeps);
                self.remove_media_items([id]);
            }
        }
        for (pos, set) in held.sets {
            if self.row_holds_guid(cx, t, pos, set)? {
                return unsupported(
                    "a Delete of a row whose MediaSet another row still holds (what happens to its Tenant Media rows is not pinned)",
                );
            }
            let items = self.set_items(set);
            self.remove_media_items(items);
        }
        Ok(())
    }

    /// Notes what one written row of `statement` held and holds no more, for the end of the statement.
    pub(super) fn note_row(
        &mut self,
        cx: &al_data::AccessContext,
        t: &TableDef,
        statement: &StatementMedia,
        held: MediaHeld,
        before: Before,
    ) -> Result<(), Signal> {
        if !statement.first_row_cells() {
            for &(pos, id) in &held.media {
                if before == Before::Keeps || !self.row_holds_guid(cx, t, pos, id)? {
                    self.mark_before(id, before);
                }
            }
            for &(pos, set) in &held.sets {
                if before == Before::Removes && self.row_holds_guid(cx, t, pos, set)? {
                    // Refused without the rule, so every answer after it rests on the assumption.
                    assume(Assumption::MediaReleasedAfterDeleteEvents);
                }
                for item in self.set_items(set) {
                    self.mark_before(item, before);
                }
            }
        }
        self.note_held(statement, held);
        Ok(())
    }

    /// Adds `held` to `statement`, whose sets keep their items until it ends (`release_first_set`).
    fn note_held(&self, statement: &StatementMedia, held: MediaHeld) {
        statement.note(held, |set| self.set_items(set));
        self.media.open_statement(&statement.candidates);
    }

    /// Records whether the answer without the rule has the media `id` after this write.
    fn mark_before(&self, id: [u8; 16], before: Before) {
        let there = before == Before::Keeps;
        let mut marks = self.media.before_rule.borrow_mut();
        match marks.get_mut(&id) {
            Some(mark) => mark.there &= there,
            None if self.media.objects.borrow().contains_key(&id) => {
                marks.insert(
                    id,
                    al_builtins::media::BeforeRule {
                        there,
                        committed: false,
                    },
                );
            }
            None => {}
        }
    }

    /// The end of a Modify of one row: the release of the statement of its own, when it has one.
    pub(super) fn release_of_modify(
        &mut self,
        cx: &al_data::AccessContext,
        t: &TableDef,
        media: Option<StatementMedia>,
    ) -> Result<(), Signal> {
        media.map_or(Ok(()), |m| self.release_statement_media(cx, t, &m))
    }

    /// The end of a statement over `t`: lets go of what its rows held, by the rule of the header.
    pub(crate) fn release_statement_media(
        &mut self,
        cx: &al_data::AccessContext,
        t: &TableDef,
        statement: &StatementMedia,
    ) -> Result<(), Signal> {
        let (media, sets) = statement.take();
        for &(pos, id) in &media {
            // A row of another table, or another field of a row, does not keep it: that holder keeps the MediaId with
            // HasValue false and ExportStream false, before and after Commit (TestMediaPngImport.al:441-674 QE_Media_*).
            if !self.row_holds_guid(cx, t, pos, id)? {
                self.remove_media_items([id]);
            }
        }
        let (released, mut kept_by_holder) = self.first_free_set(cx, t, &sets)?;
        if let Some(set) = released {
            kept_by_holder |= self.release_first_set(set)?;
            if !statement.first_row_cells() {
                self.media.emptied_sets.borrow_mut().insert(set);
            }
        }
        self.note_first_row_cells(statement, &media, released, kept_by_holder);
        Ok(())
    }

    /// The one MediaSet a statement lets go of: the first of `sets` that holds items and that no row of `t` holds
    /// (corpus-pr3212:"LT MRM Tests"/D_TwoSets, corpus-pr3212:"LT MRM Tests"/D_TwoSets_FirstHeld; corpus PR 2262
    /// `Holders_SurvivingRow`). And whether a held one was passed over.
    fn first_free_set(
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

    /// Lets go of `set`: it loses its members, and its items leave Tenant Media, but those another set lists that a row of
    /// any table of the session's company holds (a row of another table that holds `set` itself does not keep them,
    /// `Holders_OtherTable`; a set of a deleted row holds nothing, `Combinations_SharedItems`; another company's rows do
    /// not count, `Holders_OtherCompany`, all of corpus PR 2262). A set that an outer statement has yet to let go of counts
    /// too: the event code of a write that lets go of a set with the same item leaves that item. Where the holders are not
    /// known every other set counts. Whether another set lists an item.
    fn release_first_set(&mut self, set: [u8; 16]) -> Result<bool, Signal> {
        let items = self.set_items(set);
        let mut sharing: Vec<_> = {
            let sets = self.media.sets.borrow();
            let shares =
                |(s, members): &(&[u8; 16], &Vec<[u8; 16]>)| **s != set && items.iter().any(|i| members.contains(i));
            sets.iter().filter(shares).map(|(s, _)| *s).collect()
        };
        let shared = !sharing.is_empty();
        if shared && self.holders_known(true) {
            let held = self.media_holders(false, true)?;
            sharing.retain(|s| held.sets.contains(s) || self.media.in_open_statement(*s));
        }
        let (kept, free): (Vec<_>, Vec<_>) = {
            let sets = self.media.sets.borrow();
            let kept = |id: &[u8; 16]| sharing.iter().any(|s| sets.get(s).is_some_and(|m| m.contains(id)));
            items.into_iter().partition(kept)
        };
        self.drop_members(set, kept);
        self.release_set_items(set, free);
        Ok(shared)
    }

    /// The items `set` lists.
    pub(super) fn set_items(&self, set: [u8; 16]) -> Vec<[u8; 16]> {
        self.media.sets.borrow().get(&set).cloned().unwrap_or_default()
    }

    /// A Modify stored `row` over `old`: notes each Media and MediaSet value the row stopped holding, in the `ModifyAll`
    /// whose row it is or in a statement of its own, which this gives back for `release_statement_media`. A Modify of a
    /// platform table lets go of a replaced Media at once; its other values are not measured and stay.
    pub(super) fn media_at_store_modify(
        &mut self,
        cx: &al_data::AccessContext,
        t: &TableDef,
        rec: &Rec,
        (old, row): (Option<&[Value]>, &[Value]),
        caller: ModifyCaller,
        statement: Option<Rc<StatementMedia>>,
    ) -> Result<Option<StatementMedia>, Signal> {
        let Some(old) = old.filter(|_| !rec.borrow().temporary) else {
            return Ok(None);
        };
        let (mut was, now) = (MediaHeld::of_row(t, old), MediaHeld::of_row(t, row));
        was.media.retain(|held| !now.media.contains(held));
        was.sets.retain(|held| !now.sets.contains(held));
        let replaced = |(pos, _): &(usize, [u8; 16])| now.media.iter().any(|(n, _)| n == pos);
        for held in was.media.iter().filter(|held| replaced(held)) {
            self.refuse_stored_tenant_media(held.1)?;
        }
        was.media.retain(|(_, id)| !self.is_stored_tenant_media_id(*id));
        if !self.is_app_table(t) {
            was.media.retain(replaced);
            was.sets.clear();
            self.release_platform_modify(cx, t, was)?;
            return Ok(None);
        }
        if was.media.is_empty() && was.sets.is_empty() {
            return Ok(None);
        }
        let own = statement.is_none().then(StatementMedia::default);
        let into = own.as_ref().or(statement.as_deref()).expect("one of the two");
        let (swapped, cleared): (Vec<_>, Vec<_>) = was.media.into_iter().partition(replaced);
        // FO_ClearedField pins the clear of a value no other row holds, by a Modify statement.
        let mut pinned = MediaHeld::default();
        let mut rest = MediaHeld::default();
        for (held, is_set) in cleared
            .into_iter()
            .map(|h| (h, false))
            .chain(was.sets.into_iter().map(|h| (h, true)))
        {
            let clears = !is_set || now.sets.iter().all(|(n, _)| *n != held.0);
            let clean = caller == ModifyCaller::Statement && clears && !self.row_holds_guid(cx, t, held.0, held.1)?;
            let into = if clean { &mut pinned } else { &mut rest };
            if is_set { &mut into.sets } else { &mut into.media }.push(held);
        }
        // The sets keep the order of the fields: a pinned one is alone or the statement notes them all as unpinned.
        if !rest.sets.is_empty() || pinned.sets.len() > 1 {
            rest.sets.append(&mut pinned.sets);
            rest.sets.sort_by_key(|&(pos, _)| pos);
        }
        let swapped = MediaHeld {
            media: swapped,
            sets: Vec::new(),
        };
        self.note_row(cx, t, into, swapped, Before::Removes)?;
        self.note_row(cx, t, into, rest, Before::Keeps)?;
        self.note_held(into, pinned);
        Ok(own)
    }

    /// A Modify of a platform row lets go of the media it replaced, unless another row holds them.
    fn release_platform_modify(
        &mut self,
        cx: &al_data::AccessContext,
        t: &TableDef,
        replaced: MediaHeld,
    ) -> Result<(), Signal> {
        for (pos, id) in replaced.media {
            if !self.row_holds_guid(cx, t, pos, id)? {
                self.remove_media_items([id]);
            }
        }
        Ok(())
    }
}
