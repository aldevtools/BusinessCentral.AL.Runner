//! A `DeleteAll` statement of AL code on a Record variable that deletes row by row runs its rows as BC does (al-runner
//! issue 10441; corpus PR 2032 DeleteAllRowViewTests.al, codeunit 62856 "LT DRV Row Tests"; assumption
//! `delete-all-live-cursor`): through one record, a copy of the caller with its view (filters in every filter group, the
//! filter group, key, order, marks, MarkedOnly), on one fresh set of table globals. It reads the first row of that view,
//! and after each row (its events and triggers, which may change the record, then the Delete of the key the record
//! holds then) the next row after the record's current key value in its current filters, key and order, from the table
//! as it is then. The caller keeps its own view. The shapes measured ([`Session::cursor_measured`]):
//! `DeleteAll(true)` with OnDelete, a table extension's delete triggers, delete event subscribers or MarkedOnly, and
//! `DeleteAll(false)` with delete event subscribers on an ascending caller without MarkedOnly (`DeleteAllFalse_Sub_*`,
//! `DeleteAllFalse_Evt_*`), on a caller with no load list of its own in the session's company on a normal table; a caller
//! moved to another company by `ChangeCompany` and a table with `TableType = Temporary` only in the round-3 cells'
//! shape. The Global Triggers' OnDatabaseDelete, the User table, a caller's load list, every other table type and every
//! other company state keep main's snapshot (not measured). After row code set the record's load fields the next row is
//! read under them, and after a read outside them the rows after it whole ([`RowLoad`]); after a row read under them
//! whose code read no field outside them the rows the cursor would still read run as main's snapshot runs its rows.
//!
//! The assumption is marked where the run differs from main's snapshot, which read every row first and ran each without
//! the caller's filters: a read of the record's view while it holds the caller's filters (`RecordState::view_assumption`),
//! a view a row's code changed before the next read ([`EnteredView`]), and a next row other than the next one the table
//! held at the start, rows deleted meanwhile apart (pinned: corpus:"LT DelAll Skips Deleted"). Over two or more rows of a
//! record sorted descending with row code, the rows keep the gates of `delete_all_order.rs`: its record and table facts,
//! and per row its row-code refusals, with main's text.
//!
//! Entry point: `Session::delete_rows_through_cursor`, called by `delete_all_selected` (delete_all.rs).

use super::delete_all::sorted_descending;
use super::insert_delete_xrec::{EnteredView, RowOf, entered_view, fields_identical};
use super::same_dep_cell::BulkRow;
use super::*;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// The rows of the `DeleteAll(run)` statement of AL code on `rec`, table `t`; `row_code`: delete events, database
    /// triggers, or (with `run`) OnDelete or a table extension delete trigger run per row.
    pub(super) fn delete_rows_through_cursor(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        run: bool,
        row_code: bool,
    ) -> Result<(), Signal> {
        let shared = al_builtins::value::TableGlobals::new_shared();
        let cursor = {
            let mut st = state_with_fields(rec, rec.borrow().fields.clone());
            st.globals = shared.share();
            if !st.filters.is_empty() && st.view_assumption.is_none() {
                st.view_assumption = Some(Assumption::DeleteAllLiveCursor);
            }
            Rc::new(RefCell::new(st))
        };
        let at_start = cursor.borrow().clone();
        let start = self.rows_in_view(&cursor, t, at_start.ascending)?;
        let in_scan_order = row_code && start.len() >= 2 && sorted_descending(&at_start);
        if in_scan_order && !self.scan_order_measured(t, rec) {
            return unsupported(super::delete_all_order::UNMEASURED);
        }
        // The placement of `same_dep_cell.rs` notes its assumption for the caller's filters a subscriber reads.
        self.same_dep_bulk_row(t, &rec.borrow(), BulkRow::DeleteAll, (start.len(), true))?;
        let mut expected = start.iter();
        let mut marked = false;
        // The primary keys of the rows the cursor ran, as each was read.
        let mut ran: Vec<Vec<Value>> = Vec::new();
        let mut next = self.scan(&cursor, t, at_start.ascending, None)?;
        let mut load = RowLoad::Callers;
        while let Some(mut row) = next {
            if !marked {
                let same_view = matches!(entered_view(&cursor.borrow(), &at_start), EnteredView::Callers);
                marked = !(same_view && self.next_start_row(t, &cursor, &mut expected, Some(&row))?);
                // A run in the scan order notes its assumptions once it got to its end (`delete_all_order.rs`).
                if marked && !in_scan_order {
                    assume(Assumption::DeleteAllLiveCursor);
                }
            }
            // The row's fields as main's snapshot gives them (`delete_all.rs` `row_record`): the whole row, read back.
            ran.push(t.primary_key(&row));
            crate::sqltime::read_back(&mut row);
            self.cursor_reads(&cursor, row, &load)?;
            if in_scan_order {
                self.delete_row_in_scan_order(t, rec, &cursor, run, Some(RowOf::Cursor(rec)))?;
            } else {
                self.delete_row(t, &cursor, run, Some(RowOf::Cursor(rec)))?;
            }
            let Some(after) = next_row_load(&cursor, &at_start, &load, in_scan_order) else {
                return self.rest_as_main(t, rec, &cursor, run, (&at_start, &start, &ran), (in_scan_order, marked));
            };
            load = after;
            let (key, ascending) = {
                let c = cursor.borrow();
                (c.key, c.ascending)
            };
            let at = position(t, key, &cursor.borrow().fields);
            next = self.scan(&cursor, t, ascending, Some(at))?;
        }
        if (marked && in_scan_order) || (!marked && !self.next_start_row(t, &cursor, &mut expected, None)?) {
            assume(Assumption::DeleteAllLiveCursor);
        }
        if in_scan_order {
            assume(Assumption::DeleteAllRowCodeScanOrder);
        }
        Ok(())
    }

    /// Puts `row`, read by the cursor, into `cursor` as `load` says: as the caller's record (the buffer as it was), under
    /// the load fields a row's code set (a fresh partial fetch, as `partial.rs` `Session::note_partial_fetch` reads one:
    /// the list, the current key, the filters' fields and the system fields) or whole.
    fn cursor_reads(&mut self, cursor: &Rec, row: Vec<Value>, load: &RowLoad) -> Result<(), Signal> {
        match load {
            RowLoad::Callers => {}
            RowLoad::Under(_) => {
                cursor.borrow_mut().load.buffer = None;
                self.note_partial_fetch(cursor, &row, false)?;
            }
            RowLoad::Whole => {
                let mut c = cursor.borrow_mut();
                c.load.buffer = Some(al_builtins::value::Buffer {
                    have: al_builtins::value::FieldSet::All,
                    unsure: al_builtins::value::FieldSet::Of(Vec::new()),
                    row: None,
                    cleared: false,
                    assigned: Vec::new(),
                    missing_loaded: false,
                    fetched: Default::default(),
                    init: false,
                    row_cache: Default::default(),
                });
                c.load.partial = false;
            }
        }
        cursor.borrow_mut().fields = row.into();
        Ok(())
    }

    /// After row code changed the load fields in a way no cell measures ([`next_row_load`] gives none), the rows `cursor`
    /// would still read, run as main's snapshot runs its rows (`delete_rows_one_by_one`, or in the scan order
    /// `delete_all_order.rs`), each once: the rows of its current view after its current key, as the table holds them
    /// now, in its order, but the rows it ran (`ran`: their primary keys). So the rows an earlier row's view change left out
    /// stay out, and no row runs before one the cursor already ran (BC reads them through the cursor, in that view). Where
    /// they are not main's rows (the rows of `start`, read at the start of the cursor, `at_start` its state then, not run and
    /// still stored), the assumption is marked; `in_scan_order` and `marked` as in [`Self::delete_rows_through_cursor`].
    fn rest_as_main(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        cursor: &Rec,
        run: bool,
        (at_start, start, ran): (&RecordState, &[Vec<Value>], &[Vec<Value>]),
        (in_scan_order, marked): (bool, bool),
    ) -> Result<(), Signal> {
        let not_ran = |row: &[Value]| !ran.iter().any(|r| fields_identical(r, &t.primary_key(row)));
        let (key, ascending) = {
            let c = cursor.borrow();
            (c.key, c.ascending)
        };
        let mut rest = Vec::new();
        let mut after = Some(position(t, key, &cursor.borrow().fields));
        while let Some(row) = self.scan(cursor, t, ascending, after.take())? {
            after = Some(position(t, key, &row));
            if not_ran(&row) {
                rest.push(row);
            }
        }
        let cx = self.cx_for(rec, t)?;
        let mut mains = Vec::new();
        for row in start {
            if not_ran(row) && self.row_stored(rec, t, &cx, row)? {
                mains.push(row.clone());
            }
        }
        let noted = marked && !in_scan_order;
        if !noted
            && (marked || !(rest.len() == mains.len() && rest.iter().zip(&mains).all(|(a, b)| fields_identical(a, b))))
        {
            assume(Assumption::DeleteAllLiveCursor);
        }
        if in_scan_order {
            // `delete_all_in_scan_order` takes the caller's forward scan and runs it in the caller's order.
            if !at_start.ascending {
                rest.reverse();
            }
            self.delete_all_in_scan_order(t, rec, run, rest)?;
        } else {
            self.delete_rows_one_by_one(t, rec, &cx, run, true, rest)?;
        }
        Ok(())
    }

    /// Whether the rows of a row-by-row `DeleteAll(run)` statement of AL code on `rec` (table `t`) run through the cursor:
    /// with `run`; without it with delete event subscribers (`events`) on an ascending caller without MarkedOnly, as the
    /// `DeleteAllFalse_*` cells; in both with no row code of the Global Triggers or the User table (`unmeasured`) and no
    /// load list of the caller's own (see the module header), in the session's company on a normal table. A caller moved to
    /// another company by `ChangeCompany` (`DeleteAllTrue_ChangeCompany_*`, DeleteAllRowViewTests.al:1808-1897) and a
    /// table with `TableType = Temporary` (`DeleteAllTrue_TableTypeTemporary_*`, :1899-1976) run through it only as
    /// those cells run them: `run`, the table's own OnDelete the only row code (no delete event subscriber, no table
    /// extension delete trigger), an ascending caller without MarkedOnly, and in another company a normal record of a
    /// normal table. The rows of that company run with the caller's filters and the view acts as in the session's
    /// company; the session company's rows stay (`lefthere 1;2;3;4;`).
    pub(super) fn cursor_measured(&self, t: &TableDef, rec: &Rec, run: bool, events: bool, unmeasured: bool) -> bool {
        let r = rec.borrow();
        let own_company = r.company.is_none() && !r.change_company_called;
        let table_type = &self.engine.object_facts[t.object as usize].table_type;
        let normal = matches!(table_type, None | Some(al_ir::TableType::Normal));
        let as_round_3 = || {
            let only_on_delete = self.table_trigger(t, "OnDelete").is_some()
                && ["OnBeforeDelete", "OnDelete", "OnAfterDelete"]
                    .iter()
                    .all(|n| self.ext_triggers(t, n).is_empty());
            let shape = run && !events && only_on_delete && !r.marked_only && !sorted_descending(&r);
            let other_company = r.company.is_some() && normal && !r.temporary;
            let table_type_temporary = own_company && matches!(table_type, Some(al_ir::TableType::Temporary));
            shape && (other_company || table_type_temporary)
        };
        let measured_false = events && !r.marked_only && !sorted_descending(&r);
        (run || measured_false)
            && !unmeasured
            && r.load.list.request().is_none()
            && ((own_company && normal) || as_round_3())
    }

    /// Whether `found`, the next row of `cursor` on `t` (none: the loop ended), is the next of the rows the table held at
    /// the start (`expected`), the rows between them deleted meanwhile, which main's snapshot skips too
    /// (corpus:"LT DelAll Skips Deleted"/DeleteAllTrue_FirstDeletesNext_TriggerInside).
    fn next_start_row(
        &mut self,
        t: &TableDef,
        cursor: &Rec,
        expected: &mut std::slice::Iter<'_, Vec<Value>>,
        found: Option<&[Value]>,
    ) -> Result<bool, Signal> {
        let cx = self.cx_for(cursor, t)?;
        for e in expected.by_ref() {
            if found.is_some_and(|f| fields_identical(f, e)) {
                return Ok(true);
            }
            if self.row_stored(cursor, t, &cx, e)? {
                return Ok(false);
            }
        }
        Ok(found.is_none())
    }
}

/// How the cursor reads its next row, after the rows before it set the record's load fields or not (corpus PR 2032
/// DeleteAllRowViewTests.al, codeunit 62856: `DeleteAllTrue_SetLoadFieldsNoteInFirst_NextRowsGrpLoaded` :1335,
/// `DeleteAllTrue_SetLoadFieldsNoteModeInFirst_NextRowGrpNotLoaded` :1360, `DeleteAllTrue_NarrowInFirst_SetLoadFieldsInFourth`
/// :2002, `DeleteAllTrue_NarrowKeyInFirst_SetLoadFieldsInFourth` :2050). SetLoadFields changes no row the cursor reads.
#[derive(Clone, PartialEq)]
enum RowLoad {
    /// As the caller's record, which has no load list of its own ([`Session::cursor_measured`]).
    Callers,
    /// Under the load fields a row's code set, here: the row after `SetLoadFields(Note, Mode)` has Grp not loaded
    /// (:1360, row 2 `ld=n`).
    Under(Vec<usize>),
    /// Every field: after a row read under load fields read a field outside them (BC loads it just in time), the rows
    /// after it are read whole (:1360 row 3 `ld=y` after row 2 read Grp; :1335 row 3 after row 2 read Mode).
    Whole,
}

/// How the cursor reads the row after the one in hand, read as `load`, once that row's code ran; `None` where no cell
/// measures it: a row read under load fields whose code read no field outside them or wrote the list, a list that row
/// code set on a temporary record (which loads every field whatever the list says) or over rows in the scan order of
/// `delete_all_order.rs`. A field read outside the list loads every field and adds that one to the list
/// (`partial.rs` `Session::load_missing_fields`): the list then is the old one and one field more.
fn next_row_load(cursor: &Rec, at_start: &RecordState, load: &RowLoad, in_scan_order: bool) -> Option<RowLoad> {
    let mut c = cursor.borrow_mut();
    let list = c.load.list.request().cloned();
    match load {
        RowLoad::Callers | RowLoad::Whole if c.load.list == at_start.load.list => Some(load.clone()),
        RowLoad::Callers | RowLoad::Whole => list.filter(|_| !c.temporary && !in_scan_order).map(RowLoad::Under),
        RowLoad::Under(under) => {
            let read_outside = c.load.buffer.as_ref().is_some_and(|b| b.missing_loaded)
                && list.is_some_and(|l| {
                    under.iter().all(|p| l.contains(p)) && l.iter().filter(|p| !under.contains(p)).count() == 1
                });
            if !read_outside {
                return None;
            }
            c.load.list = at_start.load.list.clone();
            Some(RowLoad::Whole)
        }
    }
}
