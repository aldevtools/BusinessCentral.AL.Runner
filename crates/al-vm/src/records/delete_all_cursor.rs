//! A `DeleteAll` statement of AL code on a Record variable that deletes row by row runs its rows as BC does (al-runner
//! issue 10441; corpus PR 2032 DeleteAllRowViewTests.al, codeunit 62856 "LT DRV Row Tests"; assumption
//! `delete-all-live-cursor`): through one record, a copy of the caller with its view (filters in every filter group,
//! the filter group, key, order, marks, MarkedOnly), on one fresh set of table globals. It reads the first row of that
//! view, and after each row (its events and triggers, which may change the record, then the Delete of the key the
//! record holds then) the next row after the record's current key value in its current filters, key and order, from the
//! table as it is then. The caller keeps its own view. The shapes measured, and in another company and after load
//! fields the rows that stay in the cursor, are `delete_all_shape.rs`'s. Where a row leaves them, the rows the cursor
//! would still read run as main's snapshot runs its rows ([`Session::rest_as_main`]).
//!
//! The assumption is marked where the run differs from main's snapshot, which read every row first and ran each without
//! the caller's filters: a read of the record's view while it holds the caller's filters
//! (`RecordState::view_assumptions`), a view a row's code changed before the next read ([`EnteredView`]), a next row
//! other than the next one the table held at the start, rows deleted meanwhile apart (pinned:
//! corpus:"LT DelAll Skips Deleted"), and every run whose rows left end as main's. Over two or more rows of a record
//! sorted descending with row code, the rows keep the gates of `delete_all_order.rs`: its record and table facts, and
//! per row its row-code refusals, with main's text.
//!
//! Entry point: `Session::delete_rows_through_cursor`, called by `delete_all_selected` (delete_all.rs).

use super::delete_all::{RowsOf, sorted_descending};
use super::delete_all_shape::{CursorShape, OtherCompanyRow, RowByRow, RowLoad, next_row_load};
use super::insert_delete_xrec::{EnteredView, RowOf, entered_view, fields_identical};
use super::same_dep_cell::BulkRow;
use super::*;
use crate::view_malformed::only_a_key_left;
use al_builtins::assumptions::{Assumption, assume};

/// One `DeleteAll` statement running through the cursor.
struct CursorRun<'a> {
    t: &'a TableDef,
    /// The statement's record.
    rec: &'a Rec,
    /// The one record every row runs through.
    cursor: Rec,
    run: bool,
    /// The cursor at the start.
    at_start: RecordState,
    /// The rows of the caller's view at the start, in its order.
    start: Vec<Vec<Value>>,
    /// The primary keys of the rows the cursor ran, as each was read.
    ran: Vec<Vec<Value>>,
    /// Over two or more rows of a record sorted descending with row code (`delete_all_order.rs`).
    in_scan_order: bool,
    /// The statement's rule for the items of the sets of its rows (`delete_all_media.rs`).
    set_rule: Option<&'a StatementMedia>,
}

impl Session {
    /// The rows of the row-by-row `DeleteAll` statement of AL code on `rec`, table `t`, in the measured `shape`.
    pub(super) fn delete_rows_through_cursor(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        rows: &RowByRow,
        shape: CursorShape,
        set_rule: Option<&StatementMedia>,
    ) -> Result<(), Signal> {
        let shared = al_builtins::value::TableGlobals::new_shared();
        let cursor = {
            // The `Rec` the delete triggers and events get.
            let as_rec = al_builtins::marks::Transfer::EventArgument;
            let mut st = state_with_fields(rec, rec.borrow().fields.clone(), as_rec);
            st.globals = shared.share();
            if !st.filters.is_empty() && only_a_key_left(&st.view_assumptions) {
                st.view_assumptions.insert(Assumption::DeleteAllLiveCursor);
            }
            Rc::new(RefCell::new(st))
        };
        let at_start = cursor.borrow().working_copy();
        let start = self.rows_in_view(&cursor, t, at_start.ascending)?;
        let in_scan_order = rows.row_code && start.len() >= 2 && sorted_descending(&at_start);
        if in_scan_order && !self.scan_order_measured(t, rec) {
            return unsupported(super::delete_all_order::UNMEASURED);
        }
        // The placement of `same_dep_cell.rs` notes its assumption for the caller's filters a subscriber reads.
        self.same_dep_bulk_row(t, &rec.borrow(), BulkRow::DeleteAll, (start.len(), true))?;
        let mut cr = CursorRun {
            t,
            rec,
            cursor,
            run: rows.run,
            at_start,
            start,
            ran: Vec::new(),
            in_scan_order,
            set_rule,
        };
        let mut expected = 0;
        let mut marked = false;
        let mut next = self.scan(&cr.cursor, t, cr.at_start.ascending, None)?;
        let mut load = RowLoad::Callers;
        while let Some(mut row) = next {
            if !marked {
                let same_view = matches!(entered_view(&cr.cursor.borrow(), &cr.at_start), EnteredView::Callers);
                marked = !(same_view && self.next_start_row(&cr, &mut expected, Some(&row))?);
                // A run in the scan order notes its assumptions once it got to its end (`delete_all_order.rs`).
                if marked && !in_scan_order {
                    assume(Assumption::DeleteAllLiveCursor);
                }
            }
            // The row's fields as main's snapshot gives them (`delete_all.rs` `row_record`): the whole row, read back.
            cr.ran.push(t.primary_key(&row));
            crate::sqltime::read_back(&mut row);
            self.cursor_reads(&cr, row, &load)?;
            let pk = Self::sql_key(&cr.cursor, t, &cr.cursor.borrow().fields);
            let mark = self.tx.write_log_mark();
            let entered = (shape.other_company && cr.ran.len() > 1).then(|| cr.cursor.borrow().working_copy());
            if in_scan_order {
                self.delete_row_in_scan_order(t, rec, &cr.cursor, cr.run, Some(RowOf::Cursor(rec)), set_rule)?;
            } else {
                self.delete_row(t, &cr.cursor, cr.run, Some(RowOf::Cursor(rec)), set_rule)?;
            }
            let after = {
                let c = cr.cursor.borrow();
                let row = OtherCompanyRow {
                    entered: entered.as_ref(),
                    own_key: cr.ran.last().map_or(&[][..], Vec::as_slice),
                    pk: &pk,
                    mark,
                };
                let stays = !shape.other_company || self.other_company_row_measured(t, &c, &cr.at_start, &row);
                stays
                    .then(|| next_row_load(t, &c, &cr.at_start, shape, &load))
                    .flatten()
            };
            let Some(after) = after else {
                return self.rest_as_main(&cr);
            };
            load = after;
            let (key, ascending) = {
                let c = cr.cursor.borrow();
                (c.key, c.ascending)
            };
            let at = position(t, key, &cr.cursor.borrow().fields);
            next = self.scan(&cr.cursor, t, ascending, Some(at))?;
        }
        if (marked && in_scan_order) || (!marked && !self.next_start_row(&cr, &mut expected, None)?) {
            assume(Assumption::DeleteAllLiveCursor);
        }
        if in_scan_order {
            assume(Assumption::DeleteAllRowCodeScanOrder);
        }
        Ok(())
    }

    /// Puts `row`, read by the cursor of `cr`, into the cursor as `load` says: as the caller's record (the buffer as it
    /// was), under the load fields a row's code set (a fresh partial fetch, as `partial.rs` `Session::note_partial_fetch`
    /// reads one: the list, the current key, the filters' fields and the system fields) or whole. The row starts with the
    /// whole-write marks the cursor started with (`RecordState::fields_from_other`), as a row
    /// of main's snapshot does (`delete_all.rs` `row_record`, a copy of the statement's record): a whole write an
    /// earlier row's code made into the cursor (`Rec := Other`) stays with that row, since the next row is read from the
    /// table.
    fn cursor_reads(&mut self, cr: &CursorRun, mut row: Vec<Value>, load: &RowLoad) -> Result<(), Signal> {
        let cursor = &cr.cursor;
        crate::blob_copy::own_row_blobs(cursor, &mut row);
        match load {
            RowLoad::Callers => {}
            RowLoad::Under(_) => {
                cursor.borrow_mut().load.buffer = None;
                self.note_partial_fetch(cursor, &row, false)?;
            }
            RowLoad::Whole => crate::partial::note_full_fetch(&mut cursor.borrow_mut()),
        }
        let mut c = cursor.borrow_mut();
        c.row_id =
            (self.engine.tables[c.table as usize].as_deref()).and_then(|t| crate::version_entry::held_row(t, &row));
        c.fields = row.into();
        c.fields_from_other = cr.at_start.fields_from_other;
        Ok(())
    }

    /// After a row that left the measured shapes (`delete_all_shape.rs`: in another company, an act the cells do not
    /// run; after load fields, a row no cell reads), the rows the cursor would still read run as main's snapshot runs
    /// its rows (`delete_rows_one_by_one`, or in the scan order `delete_all_order.rs`), each once: the rows of its
    /// current view after its current key, as the table holds them now, in its order, but the rows it ran. So the rows
    /// an earlier row's view change left out stay out, and no row runs before one the cursor already ran. Each runs as
    /// a fresh record without the caller's filters, as on main, where BC runs it through the cursor with the cursor's
    /// view (DeleteAllRowViewTests.al:1851 `l3`-`l5`, :2002 `l5`): a hybrid of the two answers, always marked. In the
    /// scan order after row code changed the key or the order, the rows left are main's (the rows of the start not run
    /// and still stored), in the caller's order.
    fn rest_as_main(&mut self, cr: &CursorRun) -> Result<(), Signal> {
        let (t, rec, cursor) = (cr.t, cr.rec, &cr.cursor);
        let not_ran = |row: &[Value]| !cr.ran.iter().any(|r| fields_identical(r, &t.primary_key(row)));
        let (key, ascending, order_kept) = {
            let (c, s) = (cursor.borrow(), &cr.at_start);
            let kept = c.key == s.key
                && c.adhoc == s.adhoc
                && c.ascending == s.ascending
                && c.field_descending == s.field_descending;
            (c.key, c.ascending, kept)
        };
        let cx = self.cx_for(rec, t)?;
        let mut rest = Vec::new();
        if cr.in_scan_order && !order_kept {
            for row in &cr.start {
                if not_ran(row) && self.row_stored(rec, t, &cx, row)? {
                    rest.push(row.clone());
                }
            }
        } else {
            let mut after = Some(position(t, key, &cursor.borrow().fields));
            while let Some(row) = self.scan(cursor, t, ascending, after.take())? {
                after = Some(position(t, key, &row));
                if not_ran(&row) {
                    rest.push(row);
                }
            }
        }
        if cr.in_scan_order {
            // `delete_all_in_scan_order` takes the caller's forward scan and runs it in the caller's order.
            if !cr.at_start.ascending {
                rest.reverse();
            }
            self.delete_all_in_scan_order(t, rec, cr.run, rest, cr.set_rule)?;
        } else {
            self.delete_rows_one_by_one(
                t,
                rec,
                &cx,
                cr.run,
                rest,
                RowsOf {
                    of_al: true,
                    set_rule: cr.set_rule,
                },
            )?;
        }
        assume(Assumption::DeleteAllLiveCursor);
        Ok(())
    }

    /// Whether `found`, the next row of the cursor of `cr` (none: the loop ended), is the next of the rows the table
    /// held at the start (`cr.start` from index `expected`), the rows between them deleted meanwhile, which main's
    /// snapshot skips too (corpus:"LT DelAll Skips Deleted"/DeleteAllTrue_FirstDeletesNext_TriggerInside).
    fn next_start_row(
        &mut self,
        cr: &CursorRun,
        expected: &mut usize,
        found: Option<&[Value]>,
    ) -> Result<bool, Signal> {
        let cx = self.cx_for(&cr.cursor, cr.t)?;
        while let Some(e) = cr.start.get(*expected) {
            *expected += 1;
            if found.is_some_and(|f| fields_identical(f, e)) {
                return Ok(true);
            }
            if self.row_stored(&cr.cursor, cr.t, &cx, e)? {
                return Ok(false);
            }
        }
        Ok(found.is_none())
    }
}
