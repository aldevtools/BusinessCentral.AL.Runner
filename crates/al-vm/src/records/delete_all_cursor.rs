//! A `DeleteAll` statement of AL code on a Record variable that deletes row by row runs its rows as BC does (al-runner
//! issue 10441; corpus PR 2032 DeleteAllRowViewTests.al, codeunit 62856 "LT DRV Row Tests"; assumption
//! `delete-all-live-cursor`): through one record, a copy of the caller with its view (filters in every filter group, the
//! filter group, key, order, marks, MarkedOnly), on one fresh set of table globals. It reads the first row of that view,
//! and after each row (its events and triggers, which may change the record, then the Delete of the key the record
//! holds then) the next row after the record's current key value in its current filters, key and order, from the table
//! as it is then. The caller keeps its own view. The shapes measured ([`Session::cursor_measured`]):
//! `DeleteAll(true)` with OnDelete, a table extension's delete triggers, delete event subscribers or MarkedOnly, and
//! `DeleteAll(false)` with delete event subscribers on an ascending caller without MarkedOnly (`DeleteAllFalse_Sub_*`,
//! `DeleteAllFalse_Evt_*`), on a caller with no load list of its own. The Global Triggers' OnDatabaseDelete, the User
//! table and a caller's load list keep main's snapshot (not measured); after a row whose code set the record's load
//! fields the rows the cursor would still read run as main's snapshot runs its rows.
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
            cursor.borrow_mut().fields = row.into();
            if in_scan_order {
                self.delete_row_in_scan_order(t, rec, &cursor, run, Some(RowOf::Cursor(rec)))?;
            } else {
                self.delete_row(t, &cursor, run, Some(RowOf::Cursor(rec)))?;
            }
            // After row code set the record's load fields BC reads the next row under them and, after a read outside them,
            // the rows after that whole (`DeleteAllTrue_SetLoadFieldsNoteModeInFirst_NextRowGrpNotLoaded`: row 2 `ld=n`,
            // row 3 `ld=y`; `DeleteAllTrue_SetLoadFieldsNoteInFirst_NextRowsGrpLoaded`), which the partial records of
            // `partial.rs` do not model: the rows the cursor would still read run as main runs a row.
            if cursor.borrow().load.list != at_start.load.list {
                return self.rest_as_main(t, rec, &cursor, run, (&at_start, &start, &ran), (in_scan_order, marked));
            }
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

    /// The rows `cursor` would still read, run as main's snapshot runs its rows (`delete_rows_one_by_one`, or in the scan
    /// order `delete_all_order.rs`), each once: the rows of its current view after its current key, as the table holds them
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

    /// Whether the rows of a row-by-row `DeleteAll(run)` statement of AL code on `rec` run through the cursor: with `run`;
    /// without it with delete event subscribers (`events`) on an ascending caller without MarkedOnly, as the
    /// `DeleteAllFalse_*` cells; in both with no row code of the Global Triggers or the User table (`unmeasured`) and no
    /// load list of the caller's own (see the module header).
    pub(super) fn cursor_measured(&self, rec: &Rec, run: bool, events: bool, unmeasured: bool) -> bool {
        let r = rec.borrow();
        let measured_false = events && !r.marked_only && !sorted_descending(&r);
        (run || measured_false) && !unmeasured && r.load.list.request().is_none()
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
