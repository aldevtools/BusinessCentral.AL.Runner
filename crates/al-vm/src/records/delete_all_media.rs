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
//! (`Matrix_*`) and `DeleteAllMediaSetHoldersTests.al` (measured on 27.5, 28.5 and 29.0, identical): 1 to 10 rows, set
//! sizes 1 to 9, 10 and 15, up to eight rows (the first and a later set vary on their own; a count is no shape), the primary key, a secondary key of
//! an Integer or Time field in both directions (ties in the order of the primary key, the same direction; a Time stored
//! as 23:59:59.999 sorts last), any filter on the primary key (range, `|`, `<>`) in the filter groups -1, 0 and 2 with the active group -1, 0 or 2 (`View_*`;
//! groups 1 and 3 are unmeasured: BC 28.5 cannot seed the next cell), any load list (it changes nothing, `View_*`), a set emptied by `Remove` (does not count as the first set), and the holders after the statement
//! (`release_first_set`).
//!
//! `Session::set_rule` is the one predicate for those facts. A statement that has them collects its rows in a
//! [`StatementMedia`] (`delete_row` notes each row, `note_rows_in_order` the rows of a delete in the store) and
//! `release_statement_media` lets go after the last row. Every other statement keeps main's answer (each deleted row
//! releases its items at once; the store's bulk delete releases nothing).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use std::cell::{Cell, RefCell};

/// The filter groups the view cells measure, for the groups a filter is stored in and the group active at the statement
/// (`View_*` of corpus PR 2262 `DeleteAllMediaSetHoldersTests.al`; a filter in group 1 leaves BC unable to seed the next cell).
const VIEW_GROUPS: [i32; 3] = [-1, 0, 2];

/// What the stored row holds: its Media (field position, id) and MediaSet (field position, set id) values.
#[derive(Default)]
pub(super) struct MediaHeld {
    pub(super) media: Vec<(usize, [u8; 16])>,
    pub(super) sets: Vec<(usize, [u8; 16])>,
}

impl MediaHeld {
    /// The Media and MediaSet values `row` of `t` holds.
    pub(super) fn of_row(t: &TableDef, row: &[Value]) -> Self {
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
pub(crate) fn media_fields(t: &TableDef) -> (Vec<usize>, Vec<usize>) {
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
    /// The statement is the shape of the pinned cell (an empty OnDelete, no load list, unfiltered, the primary key,
    /// ascending).
    pinned_shape: bool,
    /// AL code runs for its rows and the statement is not one `delete-all-media-set-first-row` measures on its own
    /// (al-runner issue 12828; assumption `media-released-after-delete-events`): reads of what it keeps carry the mark.
    pub(super) runs_after_code: bool,
    rows: Cell<usize>,
    /// Every row held one Media and a set of one item.
    one_each: Cell<bool>,
    media: RefCell<Vec<(usize, [u8; 16])>>,
    /// The sets of the deleted rows that hold items, in the order of the rows: the first that no surviving row of the table
    /// holds lets its items go (`release_statement_media`).
    candidates: RefCell<Vec<(usize, [u8; 16])>>,
    /// The items of the sets of the rows so far, to see whether two rows hold one item.
    items_seen: RefCell<Vec<[u8; 16]>>,
    /// No item is held by the sets of two deleted rows.
    distinct_items: Cell<bool>,
    /// No Media id is held by two deleted rows.
    distinct_media: Cell<bool>,
    /// A set of the statement holds Media or items.
    held_any: Cell<bool>,
}

impl StatementMedia {
    fn new(pinned_shape: bool, runs_after_code: bool) -> Self {
        Self {
            pinned_shape: pinned_shape && !runs_after_code,
            runs_after_code,
            rows: Cell::new(0),
            one_each: Cell::new(true),
            media: RefCell::default(),
            candidates: RefCell::default(),
            items_seen: RefCell::default(),
            distinct_items: Cell::new(true),
            distinct_media: Cell::new(true),
            held_any: Cell::new(false),
        }
    }
}

/// The facts of a `DeleteAll` statement `Session::set_rule` reads, as `delete_all_selected` found them.
pub(super) struct StatementFacts {
    /// A statement of AL code on a Record variable (`take_write_of_al`), not a RecordRef.
    pub(super) rows_of_al: bool,
    /// `DeleteAll(true)`.
    pub(super) run: bool,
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
    ///   no table extension delete trigger, no OnDelete or an OnDelete that `on_delete_measured` accepts (the matrix `B*` cells and the `Combinations_*`,
    ///   `Load_*` and `Shared_*` cells of `DeleteAllMediaSetHoldersTests.al`);
    /// - or, in place of the fields, subscribers and triggers above: AL code that runs for the rows, with any body, on a
    ///   table with any number of those fields (`runs_after_code`);
    /// - a primary key of one Integer field, read in the order of it or of a key of one Integer or Time field, ascending or
    ///   with `Ascending(false)`, no `SetAscending`, no ad hoc key; filters only on the primary key field, in the groups of `VIEW_GROUPS`.
    ///
    /// The cell the pinned corpus has (RecordPathsUnpinned.al:328) is two rows of one Media and one distinct set item each, an
    /// empty OnDelete, no load list, unfiltered, ascending primary key; a statement that is not that cell (known at its
    /// end, or that a holder changed) notes the assumption.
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
        let body_measured = on_delete.is_none_or(|i| self.on_delete_measured(t, i));
        let empty_body = on_delete.is_some_and(|i| {
            object.routines[i]
                .body
                .stmts()
                .iter()
                .all(|s| matches!(s, al_ir::Stmt::Pos(_)))
        });
        let keys = r.adhoc.is_none()
            && t.keys[0].len() == 1
            && matches!(t.fields[t.keys[0][0]].ty, RtType::Integer)
            && t.keys
                .get(r.key)
                .is_some_and(|k| k.len() == 1 && matches!(t.fields[k[0]].ty, RtType::Integer | RtType::Time));
        // A set a row of the table holds shares an item with another set: the holders of the sets decide what stays
        // (`release_first_set`), so the tables that can hold a set must be known before the statement, else main's answer.
        // A table with only a Media field, and sets no row of the table holds, are not read (`Holders_UnrelatedTables`).
        // It is asked last: it reads tables, so a DeleteAll that fails a cheap fact does not pay for it.
        let shared_unknown = || !self.holders_known(true) && self.set_shares_item(t).unwrap_or(true);
        // Any AL code that runs for the rows (delete events, or with DeleteAll(true) a trigger of the table or of an
        // extension) sees every item, and the statement lets go after its last row, whatever that code does and however
        // many Media and MediaSet fields the table has (corpus-pr3212:"LT MRM Tests"/B_Ext_none,
        // corpus-pr3212:"LT MRM Tests"/D_TwoMedia_DeleteAll, corpus-pr3212:"LT MRM Tests"/D_TwoSets_DeleteAll).
        let without_code = !facts.events && media.len() == 1 && sets.len() == 1 && own_extensions_only && body_measured;
        let row_code = facts.events || facts.run && (on_delete.is_some() || !own_extensions_only);
        // DeleteAll(false) is measured for one Media field and at most one MediaSet field
        // (corpus-pr3212:"LT MDD Tests"/C04_DeleteAllFalse, corpus-pr3212:"LT MDD Tests"/R1_MediaOnlyFalse).
        let measured_fields = match facts.run {
            true => !(media.is_empty() && sets.is_empty()),
            false => media.len() == 1 && sets.len() <= 1,
        };
        let after_code = !without_code && row_code && measured_fields;
        let measured = facts.rows_of_al
            && VIEW_GROUPS.contains(&r.filter_group)
            && !r.temporary
            && r.company.is_none()
            && !r.change_company_called
            && table_of_an_app
            && normal_table
            && (without_code || after_code)
            && !facts.global
            && !facts.user_rows
            && !r.marked_only
            && keys
            && r.field_descending == 0
            && r.filters
                .iter()
                .all(|f| t.keys[0] == [f.field] && VIEW_GROUPS.contains(&f.group))
            && !shared_unknown();
        measured.then(|| {
            StatementMedia::new(
                empty_body && r.load.list.request().is_none() && r.key == 0 && r.ascending && r.filters.is_empty(),
                after_code,
            )
        })
    }

    /// Notes the rows `rec` selects, in its order, for a `DeleteAll` in the store (it reads them before the delete). The
    /// read does not refuse a Time stored as 23:59:59.999 in the key (`Session::scan`): the delete is the store's, not an
    /// AL read of the cursor, and the row sorts last in the key (matrix `Time` cells).
    pub(super) fn note_rows_in_order(&mut self, t: &TableDef, rec: &Rec, rule: &StatementMedia) -> Result<(), Signal> {
        let mut rows = self.rows_in_order(rec, t, true, false, None)?;
        if !rec.borrow().ascending {
            rows.reverse();
        }
        for row in rows {
            self.note_row(rule, MediaHeld::of_row(t, &row));
        }
        Ok(())
    }

    /// A set a stored row of `t` holds lists an item that another set lists too.
    fn set_shares_item(&self, t: &TableDef) -> Result<bool, Signal> {
        let (_, set_fields) = media_fields(t);
        if set_fields.is_empty() {
            return Ok(false);
        }
        let sets = self.media.sets.borrow();
        let mut held = std::collections::HashSet::new();
        for row in self.all_rows(&self.cx, t)? {
            for &i in &set_fields {
                if let Value::Guid(g) = &row[i] {
                    held.insert(*g);
                }
            }
        }
        Ok(held.iter().any(|set| {
            sets.get(set).is_some_and(|items| {
                sets.iter()
                    .any(|(other, members)| other != set && items.iter().any(|i| members.contains(i)))
            })
        }))
    }

    /// How many items `set` holds.
    fn items_in(&self, set: [u8; 16]) -> usize {
        self.media.sets.borrow().get(&set).map_or(0, Vec::len)
    }

    /// Notes a deleted row's Media and sets for the end of the statement.
    pub(super) fn note_row(&self, rule: &StatementMedia, held: MediaHeld) {
        rule.rows.set(rule.rows.get() + 1);
        let one_each =
            held.media.len() == 1 && held.sets.len() == 1 && held.sets.iter().all(|&(_, set)| self.items_in(set) == 1);
        rule.one_each.set(rule.one_each.get() && one_each);
        rule.held_any
            .set(rule.held_any.get() || !held.media.is_empty() || !held.sets.is_empty());
        for &(_, id) in &held.media {
            if rule.media.borrow().iter().any(|&(_, m)| m == id) {
                rule.distinct_media.set(false);
            }
        }
        rule.media.borrow_mut().extend(held.media);
        for (i, set) in held.sets {
            for item in self.media.sets.borrow().get(&set).into_iter().flatten() {
                let mut seen = rule.items_seen.borrow_mut();
                if seen.contains(item) {
                    rule.distinct_items.set(false);
                }
                seen.push(*item);
            }
            if self.items_in(set) > 0 {
                rule.candidates.borrow_mut().push((i, set));
            }
        }
    }

    /// After the last row of the statement: the Media of every deleted row, and the items of the first set, but those a
    /// set that a row holds after the statement also contains. The statement is a clean pass only in the pinned cell: two
    /// rows of one Media and one distinct item each, an empty OnDelete, no load list; every other run is flagged.
    pub(super) fn release_statement_media(
        &mut self,
        cx: &al_data::AccessContext,
        t: &TableDef,
        rule: &StatementMedia,
    ) -> Result<(), Signal> {
        let media = rule.media.take();
        for &(i, id) in &media {
            self.release_media(cx, t, i, id)?;
        }
        // A set that a surviving row of the table holds is skipped as an emptied one is: the next set lets go (corpus PR 2262
        // `Holders_SurvivingRow`, the `da` and `dat` cells of "set id of row 1 survives").
        let candidates = rule.candidates.take();
        let (released, mut kept_by_holder) = self.first_free_set(cx, t, &candidates)?;
        if let Some(set) = released {
            let shares = self.release_first_set(set)?;
            kept_by_holder |= shares;
            if rule.runs_after_code {
                self.media.emptied_sets.borrow_mut().insert(set);
                if shares {
                    assume(Assumption::MediaReleasedAfterDeleteEvents);
                }
            }
        }
        // With code behind the rows the reads carry the mark (`media_release.rs`).
        if rule.held_any.get() && !rule.runs_after_code {
            let pinned = rule.pinned_shape
                && rule.rows.get() == 2
                && rule.one_each.get()
                && rule.distinct_items.get()
                && rule.distinct_media.get()
                && !kept_by_holder
                && self.no_outside_holder(&media, released);
            if !pinned {
                assume(Assumption::DeleteAllMediaSetFirstRow);
            }
        }
        Ok(())
    }

    /// No row of the session's company, after the statement, holds a Media id of `media` or the released set `set`: the
    /// pinned cell has none (the `Holders_*` cells of the open corpus PR 2262, measured on BC 27.5, 28.5 and 29.0; assumption
    /// `delete-all-media-set-first-row`). Holders that are not known: not clean.
    fn no_outside_holder(&mut self, media: &[(usize, [u8; 16])], set: Option<[u8; 16]>) -> bool {
        if !self.holders_known(false) {
            return false;
        }
        self.media_holders(false, false).is_ok_and(|h| {
            !media.iter().any(|(_, id)| h.media.contains(id)) && !set.is_some_and(|s| h.sets.contains(&s))
        })
    }

    /// Lets go of the items of `set` (the first set of the statement that no surviving row of its table holds), but the
    /// items another set contains that a row of any table of the session's company holds after the statement (a row of
    /// another table that holds `set` itself does not keep it, `Holders_OtherTable`; a set of a deleted row holds nothing,
    /// `Combinations_SharedItems`; another company's rows do not count, `Holders_OtherCompany`). Whether a holder kept one.
    fn release_first_set(&mut self, set: [u8; 16]) -> Result<bool, Signal> {
        let items = self.set_items(set);
        let sharing = self.sets_sharing(set, &items);
        let held = if sharing.is_empty() {
            None
        } else {
            Some(self.media_holders(false, true)?)
        };
        let kept = |id: &[u8; 16]| {
            held.as_ref().is_some_and(|h| {
                sharing
                    .iter()
                    .any(|s| h.sets.contains(s) && self.media.sets.borrow().get(s).is_some_and(|m| m.contains(id)))
            })
        };
        let free: Vec<_> = items.into_iter().filter(|id| !kept(id)).collect();
        self.release_set_items(set, free);
        Ok(held.is_some())
    }

    /// The OnDelete `routine` of `t` is a body the matrix `B*` cells measure: statements of no effect on the media, the
    /// `Rec.SetRange(<primary key>, Rec.<primary key>)` statement (`sr`) and calls whose run leaves nothing behind but
    /// writes to SingleInstance codeunits (the logging codeunit of the `obs` cells reads Tenant Media in every trigger).
    fn on_delete_measured(&self, t: &TableDef, routine: usize) -> bool {
        use crate::effects::Effect;
        use al_ir::{Expr, Stmt};
        let object = &self.engine.program.objects[t.object as usize];
        let (Some(rec), body) = (object.rec_slot, object.routines[routine].body.stmts()) else {
            return false;
        };
        fn stmts_ok(body: &[Stmt], is_view: &dyn Fn(&Stmt) -> bool) -> bool {
            body.iter().all(|s| match s {
                Stmt::Pos(_) => true,
                Stmt::If(_, a, b) => stmts_ok(a, is_view) && stmts_ok(b, is_view),
                Stmt::Case {
                    branches, otherwise, ..
                } => branches.iter().all(|(_, b)| stmts_ok(b, is_view)) && stmts_ok(otherwise, is_view),
                Stmt::Expr(_) => true,
                _ => false,
            }) && body
                .iter()
                .all(|s| !matches!(s, Stmt::Expr(Expr::Builtin { .. })) || is_view(s))
        }
        let pk = t.keys[0].first().copied();
        let is_view = |s: &Stmt| is_pk_view_of_rec(s, rec, pk);
        let mut exprs_ok = true;
        al_ir::types::for_each_expr_post(body, &mut |e| {
            exprs_ok &= match e {
                Expr::Const(_)
                | Expr::Load(_)
                | Expr::Unary(..)
                | Expr::Binary(..)
                | Expr::In(..)
                | Expr::Ternary(..)
                | Expr::Convert(..) => true,
                // The `sr` statement is checked as a statement (`stmts_ok`).
                Expr::Builtin { id, .. } => id.written_base() == al_builtins::builtin_id::ids::RECORD_SETRANGE_1,
                Expr::Call {
                    object,
                    routine,
                    args,
                    try_call: false,
                    ..
                } => {
                    // One collection-reading walk of the callee: no dialog, no checked Record write and no effect but a
                    // write to a SingleInstance variable (`Cfg.LogRow`, `Matrix.al:137`); a read of a collection before a
                    // dialog hides none of them.
                    let walked = self.engine.walk_reading_collections(*object, *routine);
                    args.iter().all(|a| matches!(a, al_ir::Arg::Value(_)))
                        && walked.dialog().is_none()
                        && walked.checked_write().is_none()
                        && self.engine.program.objects[*object].kind == al_ir::ObjKind::Codeunit
                        && matches!(walked.effect(), None | Some(Effect::Kept(_)))
                }
                _ => false,
            };
        });
        exprs_ok && stmts_ok(body, &is_view)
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
