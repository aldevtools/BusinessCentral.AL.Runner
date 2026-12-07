//! A `DeleteAll(true)` statement of AL code on a Record variable that deletes row by row runs its rows as BC does
//! (al-runner issue 10441; corpus PR 2032 DeleteAllRowViewTests.al, codeunit 62856 "LT DRV Row Tests"; assumption
//! `delete-all-live-cursor`): through one record, a copy of the caller with its view (filters in every filter group, the
//! filter group, key, order, marks, MarkedOnly), on one fresh set of table globals. It reads the first row of that view,
//! and after each row (its events and triggers, which may change the record, then the Delete of the key the record
//! holds then) the next row after the record's current key value in its current filters, key and order, from the table
//! as it is then. The caller keeps its own view.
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
use super::insert_delete_xrec::{EnteredView, entered_view, fields_identical};
use super::same_dep_cell::BulkRow;
use super::*;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// The rows of the `DeleteAll(true)` statement of AL code on `rec`, table `t`; `row_code`: delete events, database
    /// triggers, OnDelete or a table extension delete trigger run per row.
    pub(super) fn delete_rows_through_cursor(&mut self, t: &TableDef, rec: &Rec, row_code: bool) -> Result<(), Signal> {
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
            crate::sqltime::read_back(&mut row);
            cursor.borrow_mut().fields = row.into();
            if in_scan_order {
                self.delete_row_in_scan_order(t, rec, &cursor, true, Some(rec))?;
            } else {
                self.delete_row(t, &cursor, true, Some(rec))?;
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
