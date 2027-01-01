//! What a write lets go of in Tenant Media and Tenant Media Set, and when (al-runner issue 12828; assumption
//! `media-released-after-delete-events`):
//! - a statement lets go once, after all its AL code has run (`release_statement_media`). An error before that lets go of
//!   nothing. A write that code makes is a statement of its own;
//! - a Media goes unless a stored row of the same table and company holds it in the same field;
//! - one MediaSet of the statement goes: the first, in the order of the rows and then of the fields, that holds items and
//!   that no such row holds (`first_free_set`).
//!
//! The rule serves only the shapes the two probes measure: `Session::follows_statement_rule` for the record and
//! `held_elsewhere` for the value. Every other write lets go at the store write (`release_at_store_write`), and a value a
//! Modify cleared then stays. Two marks of a media keep a later write on that answer too: `unserved` (a write without the
//! rule dropped it) and `refused` (the rule served a Delete that is refused without it).
//!
//! The assumption is noted where the result shows. `mark_before` records for each id a write touches whether the answer
//! without the rule has it in Tenant Media; a read whose answer differs is flagged (`MediaStore::note_read`,
//! `note_table_read`, `note_members_read`). A cleared Media that nothing holds gets no mark: Y48FindOrphans.al:412
//! `FO_ClearedField` pins that it leaves.

use super::delete_all_media::{MediaHeld, StatementMedia};
use super::sql_range::ModifyCaller;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::media::BeforeRule;

/// The refusal of a write that lets go of a shared MediaSet without the rule.
const SHARED_SET: &str =
    "a Delete of a row whose MediaSet another row still holds (what happens to its Tenant Media rows is not pinned)";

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

    /// A write of `rec` is measured to let go at the end of its statement: a database record of a table of an app that did
    /// not call ChangeCompany.
    pub(super) fn follows_statement_rule(&self, t: &TableDef, rec: &Rec) -> bool {
        let r = rec.borrow();
        !r.temporary && r.company.is_none() && !r.change_company_called && self.is_app_table(t)
    }

    /// The store deleted the row `rec` of `t`, which held `held`. A row of a `DeleteAll` is noted in its `statement`; a
    /// `Delete` of one row gives back a statement of its own, for `release_statement_media` after its code.
    pub(super) fn media_at_store_delete(
        &mut self,
        cx: &al_data::AccessContext,
        t: &TableDef,
        rec: &Rec,
        held: MediaHeld,
        statement: Option<&StatementMedia>,
    ) -> Result<Option<StatementMedia>, Signal> {
        if held.is_empty() {
            return Ok(None);
        }
        if !self.follows_statement_rule(t, rec) {
            self.release_at_store_write(cx, t, held)?;
            return Ok(None);
        }
        for &(_, id) in &held.media {
            self.refuse_stored_tenant_media(id)?;
        }
        let held = if statement.is_some_and(StatementMedia::first_row_cells) {
            held
        } else {
            let (held, elsewhere) = self.split_elsewhere(cx, t, held)?;
            self.release_at_store_write(cx, t, elsewhere)?;
            held
        };
        let own = statement.is_none().then(StatementMedia::default);
        let into = own.as_ref().or(statement).expect("one of the two");
        self.note_row(cx, t, into, held, Before::Removes)?;
        Ok(own)
    }

    /// Lets go of `held` at the store write: each Media and the items of each MediaSet, unless another row holds them in
    /// the same field. A MediaSet another row holds is refused (not pinned).
    fn release_at_store_write(
        &mut self,
        cx: &al_data::AccessContext,
        t: &TableDef,
        held: MediaHeld,
    ) -> Result<(), Signal> {
        for (pos, id) in held.media {
            self.refuse_stored_tenant_media(id)?;
            if !self.row_holds_guid(cx, t, pos, id)? {
                self.mark_before(id, Before::Removes);
                self.remove_media_items([id]);
            }
        }
        for (pos, set) in held.sets {
            if self.delete_was_refused(set) || self.row_holds_guid(cx, t, pos, set)? {
                return unsupported(SHARED_SET);
            }
            let items = self.set_items(set);
            for &item in &items {
                self.mark_before(item, Before::Removes);
            }
            self.remove_media_items(items);
        }
        Ok(())
    }

    /// Splits `held` into the values the probes measure and those something else holds too (`held_elsewhere`).
    pub(super) fn split_elsewhere(
        &mut self,
        cx: &al_data::AccessContext,
        t: &TableDef,
        held: MediaHeld,
    ) -> Result<(MediaHeld, MediaHeld), Signal> {
        let (mut measured, mut elsewhere) = (MediaHeld::default(), MediaHeld::default());
        for (pos, id) in held.media {
            let into = match self.held_elsewhere(cx, t, pos, id)? {
                true => &mut elsewhere,
                false => &mut measured,
            };
            into.media.push((pos, id));
        }
        for (pos, set) in held.sets {
            let into = match self.held_elsewhere(cx, t, pos, set)? {
                true => &mut elsewhere,
                false => &mut measured,
            };
            into.sets.push((pos, set));
        }
        Ok((measured, elsewhere))
    }

    /// A row of another table, company or field than field `pos` of `t` holds `id`, or another MediaSet lists it or one of
    /// its items. No cell of the two probes has such a holder. A value that such a write dropped before counts too
    /// (`leave_rule`).
    fn held_elsewhere(
        &mut self,
        cx: &al_data::AccessContext,
        t: &TableDef,
        pos: usize,
        id: [u8; 16],
    ) -> Result<bool, Signal> {
        let items = self.set_items(id);
        {
            let marks = self.media.before_rule.borrow();
            let unserved = |i: &[u8; 16]| marks.get(i).is_some_and(|m| m.unserved);
            if unserved(&id) || items.iter().any(unserved) {
                return Ok(true);
            }
        }
        let listed = |(s, members): (&[u8; 16], &Vec<[u8; 16]>)| {
            *s != id && (members.contains(&id) || items.iter().any(|i| members.contains(i)))
        };
        if self.media.sets.borrow().iter().any(listed) {
            return Ok(true);
        }
        let companies = self.company_names(true)?.into_iter().map(|c| al_data::AccessContext {
            company: c.as_str().into(),
            user: cx.user.clone(),
        });
        let companies: Vec<_> = companies.collect();
        let holders = self.holder_tables(false);
        // BC reads none of these tables for the write, so no watch and no count of the store sees it.
        let held = self.store.read_silently(|store| {
            for (other, fields) in holders.iter() {
                for there in companies.iter().take(if other.per_company { usize::MAX } else { 1 }) {
                    for &(field, _) in fields {
                        let here = other.object == t.object && field == pos && there.company == cx.company;
                        if !here && store.any_row_holds_guid(there, other, field, id)? {
                            return Ok(true);
                        }
                    }
                }
            }
            Ok(false)
        });
        held.map_err(|e: al_data::StoreError| Signal::unsupported(format!("{e}")))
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
                // Without the rule a media that another row still holds stays, whichever write clears that row later.
                let kept = before == Before::Keeps || self.row_holds_guid(cx, t, pos, id)?;
                self.mark_before(id, if kept { Before::Keeps } else { Before::Removes });
            }
            for &(pos, set) in &held.sets {
                if before == Before::Removes && self.row_holds_guid(cx, t, pos, set)? {
                    // Refused without the rule, so every answer after it rests on the assumption.
                    assume(Assumption::MediaReleasedAfterDeleteEvents);
                    for item in self.set_items(set) {
                        self.mark(item, |mark| mark.refused = true);
                    }
                }
                for item in self.set_items(set) {
                    self.mark_before(item, before);
                }
            }
        }
        statement.note(held, |set| self.set_items(set));
        Ok(())
    }

    /// Records whether the answer without the rule has the media `id` after this write.
    fn mark_before(&self, id: [u8; 16], before: Before) {
        self.mark(id, |mark| mark.there &= before == Before::Keeps);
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

    /// Lets go of the items of `set`, but those another set lists that a row of any table of the session's company holds
    /// (a row of another table that holds `set` itself does not keep them, `Holders_OtherTable`; a set of a deleted row
    /// holds nothing, `Combinations_SharedItems`; another company's rows do not count, `Holders_OtherCompany`, all of corpus
    /// PR 2262). Where the holders are not known every other set counts. Whether another set lists an item.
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
            sharing.retain(|s| held.sets.contains(s));
        }
        let free: Vec<_> = {
            let sets = self.media.sets.borrow();
            let kept = |id: &[u8; 16]| sharing.iter().any(|s| sets.get(s).is_some_and(|m| m.contains(id)));
            items.into_iter().filter(|id| !kept(id)).collect()
        };
        self.release_set_items(set, free);
        Ok(shared)
    }

    /// The items `set` lists.
    pub(super) fn set_items(&self, set: [u8; 16]) -> Vec<[u8; 16]> {
        self.media.sets.borrow().get(&set).cloned().unwrap_or_default()
    }

    /// A Modify stored `row` over `old`: gives back a statement with the values the row stopped holding that it lets go of
    /// at its end. Measured are a replaced Media (`C17_ModifyReplaces`, `M_Page_none` of corpus PR 3212), and a cleared Media or
    /// one cleared MediaSet of a Modify statement on a Record variable (`K_ClearMedia`, `K_ClearSet`), held by nothing else. Any other replaced Media
    /// goes at once (corpus:"LT AR Record Probes"/Media_ImportStream_OnFilledField); any other value stays.
    pub(super) fn media_at_store_modify(
        &mut self,
        cx: &al_data::AccessContext,
        t: &TableDef,
        rec: &Rec,
        (old, row): (Option<&[Value]>, &[Value]),
        caller: ModifyCaller,
        modify_all_row: bool,
    ) -> Result<Option<StatementMedia>, Signal> {
        let Some(old) = old.filter(|_| !rec.borrow().temporary) else {
            return Ok(None);
        };
        let (mut was, now) = (MediaHeld::of_row(t, old), MediaHeld::of_row(t, row));
        was.media.retain(|held| !now.media.contains(held));
        was.sets.retain(|held| !now.sets.contains(held));
        if was.is_empty() {
            return Ok(None);
        }
        let replaces = |(pos, _): &(usize, _)| now.media.iter().chain(&now.sets).any(|(n, _)| n == pos);
        let (replaced, mut cleared): (Vec<_>, Vec<_>) = was.media.into_iter().partition(replaces);
        let (replaced_sets, cleared_sets): (Vec<_>, Vec<_>) = was.sets.into_iter().partition(replaces);
        let replaced = MediaHeld {
            media: replaced,
            sets: Vec::new(),
        };
        self.leave_rule(
            cx,
            t,
            MediaHeld {
                media: Vec::new(),
                sets: replaced_sets,
            },
        )?;
        let follows = !modify_all_row && self.follows_statement_rule(t, rec);
        cleared.retain(|(_, id)| !self.is_stored_tenant_media_id(*id));
        let mut cleared = MediaHeld {
            media: cleared,
            sets: cleared_sets,
        };
        if !follows || caller != ModifyCaller::Statement {
            self.leave_rule(cx, t, std::mem::take(&mut cleared))?;
        }
        if !follows {
            self.release_at_store_write(cx, t, replaced)?;
            return Ok(None);
        }
        for &(_, id) in &replaced.media {
            self.refuse_stored_tenant_media(id)?;
        }
        let (replaced, elsewhere) = self.split_elsewhere(cx, t, replaced)?;
        self.release_at_store_write(cx, t, elsewhere)?;
        let own = StatementMedia::default();
        let replaced = self.without_held(cx, t, replaced)?;
        self.note_row(cx, t, &own, replaced, Before::Removes)?;
        let (mut cleared, mut elsewhere) = self.split_elsewhere(cx, t, cleared)?;
        if cleared.sets.len() + elsewhere.sets.len() > 1 {
            elsewhere.sets.append(&mut cleared.sets);
        }
        self.leave_rule(cx, t, elsewhere)?;
        let MediaHeld { media, sets } = self.without_held(cx, t, cleared)?;
        let sets = MediaHeld {
            media: Vec::new(),
            sets,
        };
        self.note_row(cx, t, &own, sets, Before::Keeps)?;
        // FO_ClearedField pins it: no mark.
        let media = MediaHeld {
            media,
            sets: Vec::new(),
        };
        own.note(media, |set| self.set_items(set));
        Ok(Some(own))
    }

    /// The values of `held` that no stored row of `t` holds in the same field.
    fn without_held(
        &mut self,
        cx: &al_data::AccessContext,
        t: &TableDef,
        held: MediaHeld,
    ) -> Result<MediaHeld, Signal> {
        let mut free = MediaHeld::default();
        for (from, to) in [(held.media, &mut free.media), (held.sets, &mut free.sets)] {
            for (pos, id) in from {
                if !self.row_holds_guid(cx, t, pos, id)? {
                    to.push((pos, id));
                }
            }
        }
        Ok(free)
    }

    /// A Modify the rule does not serve dropped `held`, and the items stay: a later write lets go of them without the rule
    /// too. A value that another row of `t` holds stays by the rule as well, so it follows the rule later. The items of a
    /// shared MediaSet whose Delete the rule served are refused, as that Delete was without the rule.
    fn leave_rule(&mut self, cx: &al_data::AccessContext, t: &TableDef, held: MediaHeld) -> Result<(), Signal> {
        let held = self.without_held(cx, t, held)?;
        let mut ids: Vec<_> = held.media.iter().map(|&(_, id)| id).collect();
        for (_, set) in held.sets {
            if self.delete_was_refused(set) {
                return unsupported(SHARED_SET);
            }
            ids.extend(self.set_items(set));
        }
        for id in ids {
            self.mark(id, |mark| mark.unserved = true);
        }
        Ok(())
    }

    /// The rule served a Delete of a row that shared `set`, which is refused without it.
    fn delete_was_refused(&self, set: [u8; 16]) -> bool {
        let marks = self.media.before_rule.borrow();
        self.set_items(set)
            .iter()
            .any(|i| marks.get(i).is_some_and(|m| m.refused))
    }

    /// Changes the mark of the media `id`, a new one when it has none. A media that is not stored gets none.
    fn mark(&self, id: [u8; 16], change: impl FnOnce(&mut BeforeRule)) {
        if let Some(mark) = self.media.before_rule.borrow_mut().get_mut(&id) {
            return change(mark);
        }
        if self.media.objects.borrow().contains_key(&id) {
            let mut mark = BeforeRule {
                there: true,
                refused: false,
                unserved: false,
                committed: false,
            };
            change(&mut mark);
            self.media.before_rule.borrow_mut().insert(id, mark);
        }
    }
}
