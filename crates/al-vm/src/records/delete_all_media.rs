//! The Media and MediaSet items a `DeleteAll` lets go of (al-runner issue 10842; assumption `delete-all-media-set-first-row`,
//! corpus PR 2262). BC deletes the rows of the statement, each with its OnDelete, and lets go of their Media and MediaSet
//! items once, after the last row: every deleted row's Media leaves Tenant Media (kept while a row outside the statement
//! holds it), and of the MediaSets only the first deleted row whose set holds items does, its items kept while a set that a
//! surviving row holds contains them. The sets of the later rows keep their items. A Delete of one row releases its Media
//! and items at once (`Session::delete_row`).
//!
//! Pins and probes (corpus `tests/al-language/record/crud/RecordPathsUnpinned.al:328` `DeleteAll_MediaRows_TenantMedia`,
//! `deleteall` and `deleteall_true` '0/1' against `delete_each` '0/0': two rows with one Media and one set item each, an
//! empty OnDelete, unfiltered, primary key, ascending). The rest is corpus PR 2262 `DeleteAllMediaSetItemsTests.al`
//! (`Matrix_*`, measured on 27.5, 28.5 and 29.0): 1 to 10 rows, sets of 1 to 3 items, the primary key, a secondary key of
//! an Integer or Time field in both directions (ties in the order of the primary key, the same direction; a Time stored
//! as 23:59:59.999 sorts last), any filter on the primary key (range, `|`, `<>`, a second filter group), a load list, a
//! set emptied by `Remove` (does not count as the first set), an item a surviving row's set also holds (kept).
//!
//! `Session::set_rule` is the one predicate for those facts. A statement that has them collects its rows in a
//! [`StatementMedia`] (`delete_row` notes each row, `note_rows_in_order` the rows of a delete in the store) and
//! `release_statement_media` lets go after the last row. Every other statement keeps main's answer (each deleted row
//! releases its items at once; the store's bulk delete releases nothing).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use std::cell::{Cell, RefCell};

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

/// What one `DeleteAll` statement has deleted, to let go of after its last row.
pub(super) struct StatementMedia {
    /// The statement is the shape of the pinned cell (an empty OnDelete, unfiltered, the primary key, ascending).
    pinned_shape: bool,
    rows: Cell<usize>,
    /// Every row held one Media and a set of one item.
    one_each: Cell<bool>,
    media: RefCell<Vec<(usize, [u8; 16])>>,
    /// The set of the first deleted row whose set holds items.
    first_set: Cell<Option<(usize, [u8; 16])>>,
    /// The sets of all deleted rows: no surviving holder of an item.
    sets: RefCell<Vec<[u8; 16]>>,
}

impl StatementMedia {
    fn new(pinned_shape: bool) -> Self {
        Self {
            pinned_shape,
            rows: Cell::new(0),
            one_each: Cell::new(true),
            media: RefCell::default(),
            first_set: Cell::new(None),
            sets: RefCell::default(),
        }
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

    /// The collector of the `DeleteAll` statement on `rec` over `t` with `facts`, when the statement has the facts of the
    /// cells in the header, each by equality:
    /// - a statement of AL code on a Record variable, on a database record of the session's company (no `ChangeCompany`),
    ///   a table of an app of the normal type with one stored Media and one stored MediaSet field (`LT DAM Plain`,
    ///   `LT DAM Trig`, `REC RPU Media`), no delete event subscriber, no OnDatabaseDelete, not the User table, no MarkedOnly,
    ///   no table extension delete trigger, no OnDelete or an OnDelete of no statement or of `Rec.SetRange(PK, Rec.PK)` statements (the
    ///   matrix `B*` cells; any other body is not measured);
    /// - a primary key of one Integer field, read in the order of it or of a key of one Integer or Time field, ascending or
    ///   with `Ascending(false)`, no `SetAscending`, no ad hoc key; filters only on the primary key field.
    ///
    /// The cell the pinned corpus has (RecordPathsUnpinned.al:328) is two rows of one Media and one set item each, an empty
    /// OnDelete, unfiltered, ascending primary key; a statement that is not that cell (known at its end) notes the assumption.
    pub(super) fn set_rule(&self, t: &TableDef, rec: &Rec, facts: &StatementFacts) -> Option<StatementMedia> {
        let r = rec.borrow();
        let (media, sets) = media_fields(t);
        let object = &self.engine.program.objects[t.object as usize];
        let table_of_an_app = object.id.is_some_and(|id| id < 2_000_000_000);
        let normal_table = matches!(
            self.engine.object_facts[t.object as usize].table_type,
            None | Some(al_ir::TableType::Normal)
        );
        let own_extensions_only = ["OnBeforeDelete", "OnDelete", "OnAfterDelete"]
            .iter()
            .all(|n| self.ext_triggers(t, n).is_empty());
        // The own OnDelete: none, empty, or `Rec.SetRange(<primary key>, Rec.<primary key>)` (matrix `B*` cells `sr`).
        let on_delete = self.table_trigger(t, "OnDelete");
        let body_measured = on_delete.is_none_or(|i| {
            object.routines[i].body.stmts().iter().all(|s| match s {
                al_ir::Stmt::Pos(_) => true,
                // The runner's snapshot route of a caller with a load list does not stop at the view the body sets (main's
                // answer, not BC's: matrix `sr load`), so that shape keeps main's.
                s => {
                    r.load.list.request().is_none()
                        && object
                            .rec_slot
                            .is_some_and(|rec| is_pk_view_of_rec(s, rec, t.keys[0].first().copied()))
                }
            })
        });
        let keys = r.adhoc.is_none()
            && t.keys[0].len() == 1
            && matches!(t.fields[t.keys[0][0]].ty, RtType::Integer)
            && t.keys
                .get(r.key)
                .is_some_and(|k| k.len() == 1 && matches!(t.fields[k[0]].ty, RtType::Integer | RtType::Time));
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
            && body_measured
            && keys
            && r.field_descending == 0
            && r.filters.iter().all(|f| t.keys[0] == [f.field]);
        measured.then(|| StatementMedia::new(on_delete.is_some() && r.key == 0 && r.ascending && r.filters.is_empty()))
    }

    /// Notes the rows `rec` selects, in its order, for a `DeleteAll` in the store (it reads them before the delete). The
    /// read does not refuse a Time stored as 23:59:59.999 in the key (`Session::scan`): the delete is the store's, not an
    /// AL read of the cursor, and the row sorts last in the key (matrix `Time` cells).
    pub(super) fn note_rows_in_order(&mut self, t: &TableDef, rec: &Rec, rule: &StatementMedia) -> Result<(), Signal> {
        let mut rows = self.rows_in_order(rec, t, true, false)?;
        if !rec.borrow().ascending {
            rows.reverse();
        }
        for row in rows {
            self.note_row(rule, MediaHeld::of_row(t, &row));
        }
        Ok(())
    }

    /// The set `set` holds items: the first of the rows with such a set is the one that lets its items go.
    fn items_in(&self, set: [u8; 16]) -> usize {
        self.media.sets.borrow().get(&set).map_or(0, Vec::len)
    }

    fn note_row(&self, rule: &StatementMedia, held: MediaHeld) {
        rule.rows.set(rule.rows.get() + 1);
        let one_each =
            held.media.len() == 1 && held.sets.len() == 1 && held.sets.iter().all(|&(_, set)| self.items_in(set) == 1);
        rule.one_each.set(rule.one_each.get() && one_each);
        rule.media.borrow_mut().extend(held.media);
        for (i, set) in held.sets {
            rule.sets.borrow_mut().push(set);
            if rule.first_set.get().is_none() && self.items_in(set) > 0 {
                rule.first_set.set(Some((i, set)));
            }
        }
    }

    /// What a Delete does with the Media and the sets `held` of a row it deleted: a row of a `DeleteAll` with `rule` is
    /// noted for the end of the statement, any other lets go of all at once.
    pub(super) fn media_after_delete(
        &mut self,
        cx: &al_data::AccessContext,
        t: &TableDef,
        held: MediaHeld,
        rule: Option<&StatementMedia>,
    ) -> Result<(), Signal> {
        if let Some(rule) = rule {
            self.note_row(rule, held);
            return Ok(());
        }
        for (i, id) in held.media {
            self.release_media(cx, t, i, id)?;
        }
        for (i, set) in held.sets {
            self.release_media_set(cx, t, i, set)?;
        }
        Ok(())
    }

    /// After the last row of the statement: the Media of every deleted row, and the items of the first set, but those a
    /// set of a surviving row also holds.
    pub(super) fn release_statement_media(
        &mut self,
        cx: &al_data::AccessContext,
        t: &TableDef,
        rule: &StatementMedia,
    ) -> Result<(), Signal> {
        let first_set = rule.first_set.get();
        let media = rule.media.take();
        if !media.is_empty() || !rule.sets.borrow().is_empty() {
            let pinned = rule.pinned_shape && rule.rows.get() == 2 && rule.one_each.get();
            if !pinned {
                assume(Assumption::DeleteAllMediaSetFirstRow);
            }
        }
        for (i, id) in media {
            self.release_media(cx, t, i, id)?;
        }
        let Some((pos, set)) = first_set else {
            return Ok(());
        };
        if self.row_holds_guid(cx, t, pos, set)? {
            return unsupported(
                "a DeleteAll that lets go of a MediaSet another row still holds (what happens to its Tenant Media rows is not pinned)",
            );
        }
        let items = self.media.sets.borrow().get(&set).cloned().unwrap_or_default();
        let mut free = Vec::new();
        for id in items {
            let others: Vec<[u8; 16]> = self
                .media
                .sets
                .borrow()
                .iter()
                .filter(|(s, items)| **s != set && items.contains(&id) && !rule.sets.borrow().contains(s))
                .map(|(s, _)| *s)
                .collect();
            // A set no row holds (a deleted row's) is no holder: only a surviving row's set keeps an item. The matrix
            // cannot observe what BC does with such a set (the cleanup `DeleteAll` of a cell runs on its rows).
            let mut kept = false;
            for other in others {
                kept = kept || self.row_holds_guid(cx, t, pos, other)?;
            }
            if !kept {
                free.push(id);
            }
        }
        self.remove_media_items(free);
        Ok(())
    }
}

/// `s` is `Rec.SetRange(<primary key field>, Rec.<primary key field>)` on the record in global `rec`: the only OnDelete
/// statement the matrix measures (it narrows the cursor to the row, whose set the statement releases after the last row).
fn is_pk_view_of_rec(s: &al_ir::Stmt, rec: usize, pk: Option<usize>) -> bool {
    use al_ir::{Arg, Const, Expr, Place, Stmt};
    let Some(pk) = pk else { return false };
    let Stmt::Expr(Expr::Builtin {
        id,
        receiver: Some(receiver),
        args,
        ..
    }) = s
    else {
        return false;
    };
    id.written_base() == al_builtins::builtin_id::ids::RECORD_SETRANGE_1
        && matches!(&**receiver, Arg::Ref(Place::Global(g)) | Arg::Value(Expr::Load(Place::Global(g))) if *g == rec)
        && matches!(args.as_slice(), [Arg::Value(Expr::Const(Const::FieldPos(p))), Arg::Value(v)]
            if *p as usize == pk
                && matches!(v.unconverted(), Expr::Load(Place::Field(r, f)) if **r == Place::Global(rec) && *f == pk))
}
