//! The shapes of a `DeleteAll` statement of AL code whose rows run through the live cursor (`delete_all_cursor.rs`), as
//! corpus PR 2032 measures them (tests/al-language/record/crud/DeleteAllRowViewTests.al at 6acb0cd2, codeunit 62856
//! "LT DRV Row Tests"; assumption `delete-all-live-cursor`): which statements take the cursor ([`CursorShape`]), which
//! rows of a caller in another company stay in it ([`Session::other_company_row_measured`]), and how the cursor reads a
//! row after row code set the record's load fields ([`RowLoad`], [`next_row_load`]). Where no cell measures, the
//! statement keeps main's snapshot, or the rows left run as main runs a row (`delete_all_cursor.rs` `rest_as_main`).
//!
//! Entry point: `Session::cursor_shape`, called by `delete_all_selected` (delete_all.rs).

use super::delete_all::sorted_descending;
use super::insert_delete_xrec::{EnteredView, entered_view};
use super::*;
use al_builtins::filter::FilterExpr;

/// What `delete_all_selected` knows of a row-by-row `DeleteAll(run)` statement.
pub(super) struct RowByRow {
    pub(super) run: bool,
    /// Delete events, database triggers, or (with `run`) OnDelete or a table extension delete trigger run per row.
    pub(super) row_code: bool,
    /// Delete event subscribers listen.
    pub(super) events: bool,
    /// The Global Triggers' OnDatabaseDelete or the User table, which no cell measures.
    pub(super) unmeasured: bool,
    /// The statement has a Media rule (`delete_all_media.rs` `set_rule`): its cells measure a caller with a load list (the
    /// rows deleted are the rows of the view the body leaves, as without one).
    pub(super) media_rule: bool,
}

/// The measured shape a statement runs through the cursor in ([`Session::cursor_shape`]).
#[derive(Clone, Copy)]
pub(super) struct CursorShape {
    /// A caller `ChangeCompany` moved to another company: each row stays in the cursor only as the cells run it
    /// ([`Session::other_company_row_measured`]).
    pub(super) other_company: bool,
    /// Row code may set load fields the cursor reads the next row under ([`load_list_measured`]).
    pub(super) load_fields: bool,
}

impl Session {
    /// The shape in which the rows of a row-by-row `DeleteAll` statement of AL code on `rec` (table `t`) run through
    /// the cursor, if one is measured; none: main's snapshot. Every shape has a caller without a load list of its own,
    /// and no row code of the Global Triggers or the User table (`rows.unmeasured`).
    /// - In the session's company on a normal table: `DeleteAll(true)`, and `DeleteAll(false)` with delete event
    ///   subscribers on an ascending caller without MarkedOnly (`DeleteAllFalse_*`).
    /// - A caller moved to another company by `ChangeCompany` (`DeleteAllTrue_ChangeCompany_*` :1808-:1895):
    ///   `DeleteAll(true)` with the table's own OnDelete as the only row code, a normal record of a normal table whose
    ///   data is per company, under the cells' caller ([`pk_range_caller`]). The rows of that company run with the
    ///   caller's filters and the session company's rows stay (`lefthere 1;2;3;4;`).
    /// - A table with `TableType = Temporary` (`DeleteAllTrue_TableTypeTemporary_*` :1899-:1974): `DeleteAll(true)`
    ///   with the table's own OnDelete as the only row code, on an ascending caller without MarkedOnly.
    pub(super) fn cursor_shape(&self, t: &TableDef, rec: &Rec, rows: &RowByRow) -> Option<CursorShape> {
        let r = rec.borrow();
        // Noted: a write of a copy fetched again gives main's answer (tests/neighbors/by-value-record-copy `DeleteAll_Unchanged`).
        if rows.unmeasured || (r.load.list.request_noted().is_some() && !rows.media_rule) {
            return None;
        }
        let ascending_unmarked = !r.marked_only && !sorted_descending(&r);
        let own_company = r.company.is_none() && !r.change_company_called;
        let table_type = &self.engine.object_facts[t.object as usize].table_type;
        let normal = matches!(table_type, None | Some(al_ir::TableType::Normal));
        let only_on_delete = rows.run && !rows.events && self.only_own_on_delete(t);
        let pk_range = pk_range_caller(&r, t);
        let session = own_company && normal && (rows.run || (rows.events && ascending_unmarked));
        let other_company =
            only_on_delete && r.company.is_some() && normal && t.per_company && !r.temporary && pk_range;
        let table_type_temporary = only_on_delete
            && ascending_unmarked
            && own_company
            && matches!(table_type, Some(al_ir::TableType::Temporary));
        (session || other_company || table_type_temporary).then_some(CursorShape {
            other_company,
            load_fields: session && only_on_delete && !r.temporary && pk_range,
        })
    }

    /// Whether the table's own OnDelete is the only delete row code of `t`: no table extension declares a delete
    /// trigger.
    fn only_own_on_delete(&self, t: &TableDef) -> bool {
        self.table_trigger(t, "OnDelete").is_some()
            && ["OnBeforeDelete", "OnDelete", "OnAfterDelete"]
                .iter()
                .all(|n| self.ext_triggers(t, n).is_empty())
    }

    /// Whether `row`, a row of a caller in another company, ran as the `DeleteAllTrue_ChangeCompany_*` cells run their
    /// rows: its code wrote nothing but the row's own Delete (no Modify, Rename or Delete of Rec, no write of another
    /// row, no Commit or rollback; a Get of another row deletes that one) and left the cursor's view (`cursor`) as the
    /// cells leave it ([`view_as_other_company_cells`]). An error in a row ends the statement there, as on main.
    pub(super) fn other_company_row_measured(
        &self,
        t: &TableDef,
        cursor: &RecordState,
        at_start: &RecordState,
        row: &OtherCompanyRow,
    ) -> bool {
        use crate::state::TxWriteKind;
        let own_delete_only = self.tx.writes_since(row.mark).is_some_and(|writes| {
            matches!(writes, [w] if w.table == t.object && w.kind == TxWriteKind::Delete
                && crate::query_cache::same_rows(&w.pk, row.pk))
        });
        own_delete_only && view_as_other_company_cells(t, cursor, at_start, row)
    }
}

/// One row of a caller in another company, as the cursor ran it ([`Session::other_company_row_measured`]).
pub(super) struct OtherCompanyRow<'a> {
    /// The cursor when the row was read; none for the first row the cursor ran.
    pub(super) entered: Option<&'a RecordState>,
    /// The row's primary key as the cursor read it.
    pub(super) own_key: &'a [Value],
    /// That key as the write log holds it (`Session::sql_key`).
    pub(super) pk: &'a [Value],
    /// The write log before the row's code ran.
    pub(super) mark: crate::state::WriteLogMark,
}

/// The caller of the cells of the other company and of the load fields: one filter, a `SetRange` of two ends on the one
/// primary key field (`RunOtherCompany` :1753 `R.SetRange("Entry No.", FromNo, ToNo)`, `RunRange` :230 for :1335,
/// :1360, :2002, :2050), in filter group 0, on the primary key, ascending, without marks or MarkedOnly.
fn pk_range_caller(r: &RecordState, t: &TableDef) -> bool {
    let range_on_pk = |f: &al_builtins::filter::FieldFilter| {
        f.group == 0 && t.keys[0] == [f.field] && matches!(f.expr, FilterExpr::Range(Some(_), Some(_)))
    };
    r.key == 0
        && r.adhoc.is_none()
        && !sorted_descending(r)
        && r.filter_group == 0
        && !r.marked_only
        && r.marks.is_empty()
        && matches!(r.filters.as_slice(), [f] if range_on_pk(f))
}

/// Whether `cursor` holds the view the `DeleteAllTrue_ChangeCompany_*` cells leave after `row`. They act in the first
/// row only: there one of four acts, none (the caller's view, :1808), a `SetRange` to the own row (:1830), a
/// `SetFilter` on the primary key whose range holds the caller's (`'1..9'` under `1..2`, :1851) or `SetRange("Entry
/// No.")`, no filter (:1875), each in group 0, the key, order, filter group, marks, load list and company the caller's
/// ([`entered_view`]); in every later row none (the view the row entered with). A value other than the own row's, a
/// narrower range and an act in a later row are other views.
fn view_as_other_company_cells(
    t: &TableDef,
    cursor: &RecordState,
    at_start: &RecordState,
    row: &OtherCompanyRow,
) -> bool {
    use al_builtins::filter::key_cmp;
    use std::cmp::Ordering;
    if let Some(entered) = row.entered {
        return matches!(entered_view(cursor, entered), EnteredView::Callers);
    }
    let own = |v: &Value| key_cmp(std::slice::from_ref(v), row.own_key) == Ordering::Equal;
    let holds_callers = |c: &Value, d: &Value| match at_start.filters.first().map(|f| &f.expr) {
        Some(FilterExpr::Range(Some(a), Some(b))) => {
            key_cmp(std::slice::from_ref(c), std::slice::from_ref(a)) != Ordering::Greater
                && key_cmp(std::slice::from_ref(d), std::slice::from_ref(b)) != Ordering::Less
        }
        _ => false,
    };
    match entered_view(cursor, at_start) {
        EnteredView::Callers => true,
        EnteredView::OtherFilters(filters) => match filters.as_slice() {
            [] => true,
            [f] if f.group == 0 && t.keys[0] == [f.field] => match &f.expr {
                FilterExpr::Eq(v) | FilterExpr::RangeSame(v) => own(v),
                FilterExpr::Range(Some(c), Some(d)) => (own(c) && own(d)) || holds_callers(c, d),
                _ => false,
            },
            _ => false,
        },
        EnteredView::Other => false,
    }
}

/// How the cursor reads its next row, after the rows before it set the record's load fields or not (the cells
/// `DeleteAllTrue_SetLoadFieldsNoteInFirst_NextRowsGrpLoaded` :1335,
/// `DeleteAllTrue_SetLoadFieldsNoteModeInFirst_NextRowGrpNotLoaded` :1360,
/// `DeleteAllTrue_NarrowInFirst_SetLoadFieldsInFourth` :2002 and `DeleteAllTrue_NarrowKeyInFirst_SetLoadFieldsInFourth`
/// :2050, facts :56-58): load fields change no row the cursor reads.
#[derive(Clone, PartialEq)]
pub(super) enum RowLoad {
    /// As the caller's record, which has no load list of its own ([`Session::cursor_shape`]).
    Callers,
    /// Under the load fields `0` the table's own OnDelete set: after `SetLoadFields(Note, Mode)` the next row has Grp
    /// not loaded (:1360 row 2 `ld=n`).
    Under(Vec<usize>),
    /// The one row after a row read under load fields that read a field outside them: Grp, outside every list, loaded
    /// (:1360 row 3 `ld=y` after row 2 read Grp, :1335 row 3 after row 2 read Mode); read with every field.
    Whole,
}

/// How the cursor reads the row after the one in hand, read as `load`, once that row's code ran (`cursor` its record
/// then, `at_start` the cursor at the start, `shape` its [`CursorShape`]); `None` where no cell measures it. After a
/// row read as the caller's, the load fields its code set ([`load_list_measured`]); after a row read under `under`, the
/// whole row once its code read one field outside them (the cells read one: Mode at :1335 row 2, Grp at :1360 row 2),
/// which loads every field and adds that field to the list (`partial.rs` `Session::load_missing_fields`); after the
/// whole row, none (no cell reads a second row after the read outside the list).
pub(super) fn next_row_load(
    t: &TableDef,
    cursor: &RecordState,
    at_start: &RecordState,
    shape: CursorShape,
    load: &RowLoad,
) -> Option<RowLoad> {
    // Noted: a write of a copy fetched again gives main's answer (tests/neighbors/by-value-record-copy `DeleteAll_Changed`).
    let list = cursor.load.list.request_noted();
    match load {
        RowLoad::Callers if cursor.load.list == at_start.load.list => Some(RowLoad::Callers),
        RowLoad::Callers => list
            .filter(|l| shape.load_fields && load_list_measured(t, cursor, at_start, l))
            .map(|l| RowLoad::Under(l.clone())),
        RowLoad::Under(under) => {
            let read_outside = cursor.load.buffer.as_ref().is_some_and(|b| b.missing_loaded)
                && list.is_some_and(|l| {
                    under.iter().all(|p| l.contains(p)) && l.iter().filter(|p| !under.contains(p)).count() == 1
                });
            read_outside.then_some(RowLoad::Whole)
        }
        RowLoad::Whole => None,
    }
}

/// Whether the load fields `list` the table's own OnDelete set on `cursor` are the cells': Note (Text), or Note and
/// Mode (Code), stored Text or Code fields outside the primary key (no FlowField, no field of another type, no system
/// field), on a cursor whose key, order, filter group, marks and company are the caller's, its filters in group 0 (the
/// caller's, or narrowed as at :2002 and :2050).
fn load_list_measured(t: &TableDef, cursor: &RecordState, at_start: &RecordState, list: &[usize]) -> bool {
    let text_or_code_field = |p: usize| {
        let f = &t.fields[p];
        let text_or_code = matches!(
            f.ty,
            al_builtins::value::RtType::Text(_) | al_builtins::value::RtType::Code(_)
        );
        f.stored && text_or_code && f.id < 2_000_000_000 && !t.keys[0].contains(&p)
    };
    let mut view = cursor.clone();
    view.load.list = at_start.load.list.clone();
    !list.is_empty()
        && list.iter().all(|&p| text_or_code_field(p))
        && cursor.filters.iter().all(|f| f.group == 0)
        && !matches!(entered_view(&view, at_start), EnteredView::Other)
}
