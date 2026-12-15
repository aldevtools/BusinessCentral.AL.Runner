//! The Media and MediaSet items a `DeleteAll` lets go of (al-runner issue 10842; assumption `delete-all-media-set-first-row`,
//! corpus PR 2262). A Delete of one row releases the Media and the MediaSet items of the row (`Session::delete_row`). A
//! `DeleteAll` statement releases the Media of every row it deletes, and the items of the set of the first deleted row that
//! holds a set only: the sets of the later rows keep their items in Tenant Media
//! (corpus `tests/al-language/record/crud/RecordPathsUnpinned.al:328` `DeleteAll_MediaRows_TenantMedia`, `deleteall` and
//! `deleteall_true` '0/1' against `delete_each` '0/0'; PR 2262 `DeleteAllMediaSetItemsTests.al` `Plain_UnfilteredRows`
//! and `Trigger_UnfilteredRows`: 2 to 4 rows, 1 and 2 items, `ThreeItemSets`: 3 items, `Plain_FilteredRows` and
//! `Trigger_FilteredRows`: a range of the primary key, `Plain_OrderAndRowsWithoutSet`: `Ascending(false)`, a secondary key,
//! rows without a set value).
//!
//! `Session::set_rule` is the one predicate for the facts those cells have. It gives the rule for a statement that
//! deletes row by row (`delete_row` takes it) and for one that deletes in the store (`release_bulk_media`); every other
//! statement keeps main's answer (each deleted row releases its items; the store's bulk delete releases nothing).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use std::cell::Cell;

/// What the stored row holds: its Media (field position, id) and MediaSet (field position, set id) values.
#[derive(Default)]
pub(super) struct MediaHeld {
    pub(super) media: Vec<(usize, [u8; 16])>,
    pub(super) sets: Vec<(usize, [u8; 16])>,
}

impl MediaHeld {
    /// The Media and MediaSet values `row` of `t` holds.
    fn of_row(t: &TableDef, row: &[Value]) -> Self {
        let held = |i: usize| match &row[i] {
            Value::Guid(g) if *g != [0; 16] => Some((i, *g)),
            _ => None,
        };
        let (media, sets) = media_fields(t);
        Self {
            media: media.into_iter().filter_map(held).collect(),
            sets: sets.into_iter().filter_map(held).collect(),
        }
    }
}

/// The positions of the stored Media fields and of the stored MediaSet fields of `t`.
fn media_fields(t: &TableDef) -> (Vec<usize>, Vec<usize>) {
    let sets = |i: &usize| {
        t.fields[*i].stored
            && matches!(
                t.fields[*i].ty,
                RtType::Library(al_builtins::library_kind::LibraryKind::MediaSet)
            )
    };
    let all = 0..t.fields.len();
    (
        all.clone().filter(|&i| is_media_field(t, i)).collect(),
        all.filter(|i| sets(i)).collect(),
    )
}

/// The rule of one `DeleteAll` statement for the items of the sets of its rows: the first row that holds a set releases it.
pub(super) struct SetRule {
    spent: Cell<bool>,
}

impl SetRule {
    /// Whether the row that holds `held` releases its sets: the first row that holds one does, every later row keeps its
    /// items in Tenant Media.
    pub(super) fn releases(&self, held: &MediaHeld) -> bool {
        !held.sets.is_empty() && !self.spent.replace(true)
    }
}

/// The facts of a `DeleteAll` statement `Session::set_rule` reads, as `delete_all_selected` found them.
pub(super) struct StatementFacts {
    /// A statement of AL code on a Record variable (`take_write_of_al`), not a RecordRef.
    pub(super) rows_of_al: bool,
    /// Delete event subscribers listen.
    pub(super) events: bool,
    /// The Global Triggers' OnDatabaseDelete.
    pub(super) global: bool,
    /// The User table, which deletes row by row.
    pub(super) user_rows: bool,
    /// The table's own OnDelete exists.
    pub(super) on_delete: bool,
}

impl Session {
    /// What the stored row `pk` of `rec` holds in its Media and MediaSet fields (none for a temporary record or a table
    /// without such a field).
    pub(super) fn stored_media_held(
        &mut self,
        rec: &Rec,
        t: &TableDef,
        cx: &al_data::AccessContext,
        pk: &[Value],
    ) -> Result<MediaHeld, Signal> {
        let (media, sets) = media_fields(t);
        if rec.borrow().temporary || (media.is_empty() && sets.is_empty()) {
            return Ok(MediaHeld::default());
        }
        let stored = self
            .store_for(rec)?
            .get(cx, t, pk)
            .map_err(|e| Signal::unsupported(format!("{e}")))?;
        Ok(stored.map_or_else(MediaHeld::default, |row| MediaHeld::of_row(t, &row)))
    }

    /// The set rule of the `DeleteAll` statement on `rec` over `t` with `facts`, when the statement has the facts of the
    /// cells in the header, each by equality:
    /// - a statement of AL code on a Record variable, on a database record of the session's company (no `ChangeCompany`),
    ///   a table of an app of the normal type with one stored Media and one stored MediaSet field (`LT DAM Plain`,
    ///   `LT DAM Trig`, `REC RPU Media`), no delete event subscriber, no OnDatabaseDelete, not the User table, no MarkedOnly,
    ///   no table extension delete trigger;
    /// - a key of one field over a primary key of one field, read ascending or with `Ascending(false)`, no `SetAscending`,
    ///   no ad hoc key; filters only on the primary key field.
    ///
    /// The cell the pinned corpus has (RecordPathsUnpinned.al:328) is an unfiltered ascending primary key on a table with an
    /// OnDelete trigger; any other cell of the header notes the assumption.
    pub(super) fn set_rule(&self, t: &TableDef, rec: &Rec, facts: &StatementFacts) -> Option<SetRule> {
        let r = rec.borrow();
        let (media, sets) = media_fields(t);
        let table_of_an_app = self.engine.program.objects[t.object as usize]
            .id
            .is_some_and(|id| id < 2_000_000_000);
        let normal_table = matches!(
            self.engine.object_facts[t.object as usize].table_type,
            None | Some(al_ir::TableType::Normal)
        );
        let own_extensions_only = ["OnBeforeDelete", "OnDelete", "OnAfterDelete"]
            .iter()
            .all(|n| self.ext_triggers(t, n).is_empty());
        let keys = r.adhoc.is_none() && t.keys.get(r.key).map(Vec::len) == Some(1) && t.keys[0].len() == 1;
        let measured = facts.rows_of_al
            && !r.temporary
            && r.company.is_none()
            && !r.change_company_called
            && table_of_an_app
            && normal_table
            && media.len() == 1
            && sets.len() == 1
            && !facts.events
            && !facts.global
            && !facts.user_rows
            && !r.marked_only
            && own_extensions_only
            && keys
            && r.field_descending == 0
            && r.filters.iter().all(|f| t.keys[0] == [f.field]);
        if !measured {
            return None;
        }
        let pinned = facts.on_delete && r.key == 0 && r.ascending && r.filters.is_empty();
        if !pinned {
            assume(Assumption::DeleteAllMediaSetFirstRow);
        }
        Some(SetRule {
            spent: Cell::new(false),
        })
    }

    /// The Media and the set items a store `DeleteAll` of `rec` (`rule` holds) lets go of: read before the delete, in the
    /// record's order (`Ascending(false)` reverses the ascending scan), released after it by [`Self::release_bulk_media`].
    pub(super) fn bulk_media_held(&mut self, t: &TableDef, rec: &Rec, rule: &SetRule) -> Result<MediaHeld, Signal> {
        let mut rows = self.rows_in_view(rec, t, true)?;
        if !rec.borrow().ascending {
            rows.reverse();
        }
        let mut all = MediaHeld::default();
        for row in rows {
            let held = MediaHeld::of_row(t, &row);
            all.media.extend(held.media.iter().copied());
            if rule.releases(&held) {
                all.sets = held.sets;
            }
        }
        Ok(all)
    }

    /// The release of `held` after the store deleted its rows: every Media (kept while a row outside the filter holds it),
    /// and the items of the first set.
    pub(super) fn release_bulk_media(
        &mut self,
        cx: &al_data::AccessContext,
        t: &TableDef,
        held: MediaHeld,
    ) -> Result<(), Signal> {
        for (i, id) in held.media {
            self.release_media(cx, t, i, id)?;
        }
        for (i, set) in held.sets {
            self.release_media_set(cx, t, i, set)?;
        }
        Ok(())
    }
}
