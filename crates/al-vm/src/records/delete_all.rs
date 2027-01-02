//! `Delete` of one row with what it takes along (`delete_one`). `DeleteAll`: the rows it deletes, row by row (with delete
//! events, database triggers, OnDelete for DeleteAll(true), the User table, MarkedOnly) or in one step in the store; a filter
//! on a FlowField goes to `delete_all_flow`. Row by row, a `DeleteAll(true)` statement of AL code on a Record variable runs
//! its rows through one live cursor (`delete_all_cursor.rs`); every other one deletes the rows it read first
//! (`delete_rows_one_by_one`, `delete_all_order.rs`).

use super::delete_all_media::{StatementFacts, StatementMedia};

/// What the rows of `delete_rows_one_by_one` belong to: `of_al` a `DeleteAll` statement of AL code (`take_write_of_al`),
/// and that statement's `StatementMedia`.
#[derive(Clone, Copy)]
pub(super) struct RowsOf<'a> {
    pub(super) of_al: bool,
    pub(super) set_rule: Option<&'a StatementMedia>,
}
use super::delete_all_shape::RowByRow;
use super::insert_delete_xrec::RowOf;
use super::same_dep_cell::{BulkRow, BulkServe};
use super::*;
use crate::globaltriggers::GlobalOp;

impl Session {
    /// `Delete(run)` of `rec` on `t`, after the refusals of the Delete arm of `record_op_inner`: the row, and for a stored Tenant
    /// Permission Set row the permission rows it takes with it (tenant_set_delete.rs).
    pub(super) fn delete_one(
        &mut self,
        cx: &al_data::AccessContext,
        t: &TableDef,
        rec: &Rec,
        run: bool,
    ) -> Result<Value, Signal> {
        let cascade = self.tenant_set_delete_one(cx, t, rec)?;
        let deleted = self.delete_row(t, rec, run, None, None)?;
        if let Some(c) = cascade {
            self.tenant_set_cascade_apply(cx, t, c)?;
        }
        crate::version_entry::note_own_delete(rec);
        Ok(deleted)
    }

    /// `DeleteAll(run)` of `rec` on `t` (the arm of `record_op_inner`; `Session::note_bulk_write` notes it around this call).
    pub(super) fn delete_all(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        cx: &al_data::AccessContext,
        run: bool,
    ) -> Result<Value, Signal> {
        // The platform takes no delete on Tenant License State (corpus:"Probe Platform Tables Writable"/TenantLicenseState_TakesInsert_ButNoDelete).
        // The rows of a DeleteAll statement of AL code on a Record variable run as Delete statements for `insert_delete_xrec.rs`
        // (corpus PR 1794, XRecInsDelTests.al:1146, and PR 1812, XRecPartialDepTests.al `DepBI_DeleteAll_True`: per row, xRec
        // is that row with the caller's filters and key).
        let rows_of_al = self.take_write_of_al(crate::state::WriteOfAl::DeleteAll);
        self.tenant_license_state_refuses(t, "delete")?;
        self.document_service_trigger_refused(t, rec, run, "DeleteAll")?;
        // A stored Tenant Permission Set row takes its permission rows with it (tenant_set_delete.rs).
        let cascade = self.tenant_set_delete_all(cx, t, rec)?;
        let deleted = self.delete_all_selected(t, rec, cx, run, rows_of_al)?;
        self.saved_rows_deleted(t, rec)?;
        if let Some(c) = cascade {
            self.tenant_set_cascade_apply(cx, t, c)?;
        }
        Ok(deleted)
    }

    /// `Truncate(reset)` of `rec` on `t`: refused when it would leave rows that name a stored tenant set it removes
    /// (tenant_set_delete.rs), else noted as a bulk write and run.
    pub(super) fn truncate_all(
        &mut self,
        cx: &al_data::AccessContext,
        t: &TableDef,
        rec: &Rec,
        reset: bool,
        argument: bool,
    ) -> Result<Value, Signal> {
        // Before anything is noted as written: a refused Truncate answers without a write.
        if let Some(refusal) = self.truncate_refusal(t, rec)? {
            return self.refuse_truncate(refusal);
        }
        self.tenant_set_truncate(cx, t, rec)?;
        self.note_truncate_write(rec, t, argument);
        let out = self.truncate(t, rec, reset, argument);
        let counter = self.store.change_counter();
        self.effect_log
            .bulk_ended(t.object, crate::state::TxWriteKind::Truncate, counter);
        out
    }

    /// The rows a `Truncate` of `rec` removes, without triggers: those of `filters`, and with MarkedOnly on only the marked
    /// ones of them, whatever the argument, a used result or the OnDatabaseDelete event
    /// (corpus-pr3011:"LT Marks Trunc Result"/ResetTrue_Some, ResetFalse_Some, IfResult_Some, Assigned_None;
    /// corpus-pr3011:"LT Marks Trunc Global"/Global_Some, GlobalAssigned_Filter).
    /// Returns whether the AutoIncrement counter may restart: not for MarkedOnly on a variable without any mark
    /// (corpus-pr3011:"LT Trunc Ref Cells"/Rec_None_True), but with a mark outside the filters, which removes no row
    /// (Rec_Outside_True).
    pub(crate) fn truncate_rows(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        cx: &al_data::AccessContext,
        filters: &[al_builtins::filter::FieldFilter],
    ) -> Result<bool, Signal> {
        let restarts = !(rec.borrow().marked_only && rec.borrow().marks.is_empty());
        if rec.borrow().marked_only {
            // The scan passes the marked rows only (`Session::mark_passes`); `read` counts no read of AL code.
            let rows = self.rows_in_order(rec, t, true, false, None)?;
            let in_filters = (self.store_for(rec)?)
                .read_silently(|s| s.count(cx, t, filters))
                .map_err(|e| Signal::unsupported(format!("{e}")))?;
            if rows.len() < in_filters {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::MarkedOnlyTruncate);
                for row in rows {
                    self.store_delete(rec, cx, t, &t.primary_key(&row))?;
                }
                return Ok(restarts);
            }
        }
        self.store_delete_all(rec, cx, t, filters)?;
        Ok(restarts)
    }

    /// The rows of `delete_all_selected` one by one, each a `Delete` of `run` with its triggers and events, on one fresh set of
    /// table globals for all rows, not the caller's (ADR-021 decision 6; corpus probe
    /// TableGlobals_DeleteAll_TriggersRunOnOneInstanceForAllRows). `statement`: what the rows belong to.
    pub(super) fn delete_rows_one_by_one(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        cx: &al_data::AccessContext,
        run: bool,
        rows: Vec<Vec<Value>>,
        statement: RowsOf<'_>,
    ) -> Result<(), Signal> {
        let RowsOf {
            of_al: rows_of_al,
            set_rule,
        } = statement;
        let shared = al_builtins::value::TableGlobals::new_shared();
        // Each row's record keeps the caller's filters in the placement of `same_dep_cell.rs` when a subscriber
        // observes it (`Session::same_dep_bulk_row`); every other one clears them (`row_record`).
        let keep_filters = rows_of_al
            && self.same_dep_bulk_row(t, &rec.borrow(), BulkRow::DeleteAll, (rows.len(), run))? == BulkServe::Row;
        let mut bulk = self.bulk_rows(t, rec, GlobalOp::Delete, rows);
        while let Some(row) = self.next_bulk_row(t, &mut bulk)? {
            // A row an earlier row's OnDelete deleted is not visited: BC finds the next row of the table as
            // it is then. Not pinned; Requisition Line's OnDelete deletes the lines that follow it
            // (Tests-SCM-Manufacturing B42538_UserIDOnReqLine; assumption delete-all-skips-rows-deleted-meanwhile).
            if !self.row_stored(rec, t, cx, &row)? {
                // corpus:"LT DelAll Skips Deleted"/DeleteAllTrue_FirstDeletesAnEarlierSibling_NoneEarlier.
                continue;
            }
            let row = row_record(t, rec, row, &shared);
            if keep_filters {
                row.borrow_mut().filters = rec.borrow().filters.clone();
            }
            let row_of = rows_of_al.then_some(RowOf::Snapshot(rec));
            self.in_bulk_row(&bulk, &row, |s| s.delete_row(t, &row, run, row_of, set_rule))?;
        }
        Ok(())
    }

    /// The rows of `rec`'s view, read one after the other in the direction `forward` of `Session::scan`.
    pub(super) fn rows_in_view(&mut self, rec: &Rec, t: &TableDef, forward: bool) -> Result<Vec<Vec<Value>>, Signal> {
        self.rows_in_order(rec, t, forward, true, None)
    }

    /// The rows of `rec`'s view in its order. `as_read`: as an AL read gives them (`Session::scan`, which refuses a row whose
    /// Time the column holds past the day in the order of its key), else as the store holds them. `after`: only the rows after
    /// this position.
    pub(crate) fn rows_in_order(
        &mut self,
        rec: &Rec,
        t: &TableDef,
        forward: bool,
        as_read: bool,
        mut after: Option<Vec<Value>>,
    ) -> Result<Vec<Vec<Value>>, Signal> {
        let key = rec.borrow().key;
        let mut rows = Vec::new();
        loop {
            let next = if as_read {
                self.scan(rec, t, forward, after.take())?
            } else {
                self.scan_in_order(rec, t, forward, after.take())?
            };
            let Some(row) = next else { break };
            after = Some(position(t, key, &row));
            rows.push(row);
        }
        Ok(rows)
    }

    /// Whether the table of `rec` (`t`, read through `cx`) still holds a row with the primary key of `row`.
    pub(crate) fn row_stored(
        &mut self,
        rec: &Rec,
        t: &TableDef,
        cx: &al_data::AccessContext,
        row: &[Value],
    ) -> Result<bool, Signal> {
        let pk = t.primary_key(row);
        Ok((self.store_for(rec)?.get(cx, t, &pk))
            .map_err(|e| Signal::unsupported(format!("{e}")))?
            .is_some())
    }

    /// The rows `delete_all` deletes, after its refusals.
    fn delete_all_selected(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        cx: &al_data::AccessContext,
        run: bool,
        rows_of_al: bool,
    ) -> Result<Value, Signal> {
        let (filters, flow_field_filters) = self.split_filters(rec)?;
        if !flow_field_filters.is_empty() {
            return self.delete_all_flow_filtered(t, rec, run);
        }
        let temporary = rec.borrow().temporary;
        self.coverage_cleared(t, temporary, &filters);
        // The platform asks for the table's Global Triggers setup, as the first write to the table, before it looks
        // for rows: a row the setup subscriber inserts is deleted (corpus:"W4 GT Tests"/SetupSubscriberWritesTheAskedTable), and a table
        // with no row asks too (corpus:"Probe Environment Contracts"/GlobalTriggers_PlainTable_FlagsAreSetOnlyBySubscribersOfTheOnAfterEvent, `GtTable.DeleteAll()` on an
        // empty table). A temporary record is not pinned and stays as it was.
        self.bulk_setup_asked(t, rec, GlobalOp::Delete, run, false)?;
        let n = self
            .store_for(rec)?
            .count(cx, t, &filters)
            .map_err(|e| Signal::unsupported(format!("{e}")))?;
        // A platform table whose fresh-tenant rows nothing pins (`UNSEEDED_ROWS`): a DeleteAll without filters removes
        // them in BC too, so the store marks the table emptied (`Session::is_unseeded`), even when it holds no row
        // itself. With delete events or database triggers BC would run them for those rows: not known, refused.
        if !temporary
            && filters.is_empty()
            && !rec.borrow().marked_only
            && self.engine.platform_unseeded.contains(&(t.object as usize))
            && self.is_unseeded(t)
        {
            let per_row = self.listened(t, "onbeforedeleteevent", None)?
                || self.listened(t, "onafterdeleteevent", None)?
                || self.global_enabled(t, GlobalOp::Delete)?;
            if per_row {
                return unsupported(format!(
                    "DeleteAll on {} with delete events or database triggers: BC runs them for the rows a fresh tenant holds there, which nothing pins",
                    t.name
                ));
            }
            self.store_delete_all(rec, cx, t, &filters)?;
            self.writes.delete();
            return Ok(Value::Null);
        }
        // No row, no trigger and no event.
        if n == 0 {
            return Ok(Value::Null);
        }
        let events = self.listened(t, "onbeforedeleteevent", None)? || self.listened(t, "onafterdeleteevent", None)?;
        let mut trigger = self.table_trigger(t, "OnDelete").is_some();
        for n in ["OnBeforeDelete", "OnDelete", "OnAfterDelete"] {
            trigger |= !self.ext_triggers(t, n).is_empty();
        }
        let global = !temporary && self.global_enabled(t, GlobalOp::Delete)?;
        // With delete events or database triggers a DeleteAll deletes row by row: the events
        // and the database trigger per row, the table's and extensions' triggers only for
        // DeleteAll(true). Pinned on real BC 27.5 by the probe codeunit 68212
        // (corpus:"Probe Table Ext Trigger Order"/Delete_And_DeleteAll_WithAndWithoutRunTrigger
        // Delete_And_DeleteAll_WithAndWithoutRunTrigger).
        // The User table has no bulk delete: the platform deletes it row by row.
        let user_rows = self.is_user_row(t, rec.borrow().temporary);
        // MarkedOnly limits the rows to the marked ones, which the store's bulk delete does not know: delete row
        // by row what the scan finds (Post Inventory Cost to G/L ends its data item with
        // `MarkedOnly(true); DeleteAll()` and keeps the capacity entries it has not posted yet). Only the marked
        // rows that pass the filters go, with OnDelete per row for DeleteAll(true)
        // (corpus:"LT AS Marked DeleteAll").
        let marked_only = rec.borrow().marked_only;
        // The items of the sets of the rows (delete_all_media.rs).
        let set_rule = self.set_rule(
            t,
            rec,
            &StatementFacts {
                rows_of_al,
                events,
                global,
                user_rows,
            },
        );
        if events || global || user_rows || (run && trigger) || marked_only {
            let row_code = events || global || (run && trigger);
            let facts = RowByRow {
                run,
                row_code,
                events,
                unmeasured: global || user_rows,
                media_rule: set_rule.is_some(),
            };
            if let Some(rule) = &set_rule {
                // The walk of `on_delete_measured` let OnDelete through.
                self.run_walked_code(|s| s.delete_rows_by_route(t, rec, cx, &facts, rows_of_al, Some(rule)))?;
                self.release_statement_media(cx, t, rule)?;
            } else {
                self.delete_rows_by_route(t, rec, cx, &facts, rows_of_al, None)?;
            }
            return Ok(Value::Null);
        }
        if self.is_company_table(t) && !temporary {
            return unsupported(
                "DeleteAll on the Company table without delete events (a deleted company's rows go with it; not pinned)",
            );
        }
        if let Some(rule) = &set_rule {
            self.note_rows_in_order(t, rec, rule)?;
        }
        self.store_delete_all(rec, cx, t, &filters)?;
        if let Some(rule) = &set_rule {
            self.release_statement_media(cx, t, rule)?;
        }
        self.forget_install_emptied(cx, t, temporary);
        self.writes.delete();
        Ok(Value::Null)
    }

    /// The rows of a `DeleteAll` that deletes row by row, by the route of their shape: through one live cursor, in the
    /// record's scan order, or one by one. `set_rule` collects their Media (delete_all_media.rs).
    fn delete_rows_by_route(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        cx: &al_data::AccessContext,
        facts: &RowByRow,
        rows_of_al: bool,
        set_rule: Option<&StatementMedia>,
    ) -> Result<(), Signal> {
        if let Some(shape) = self.cursor_shape(t, rec, facts).filter(|_| rows_of_al) {
            return self.delete_rows_through_cursor(t, rec, facts, shape, set_rule);
        }
        // One Delete per row (corpus:"Test Trigger Contracts"/DeleteAll_WithTrigger_FiresForEachFilteredRecord).
        let rows = self.rows_in_view(rec, t, true)?;
        // Over two or more rows of a record sorted descending, the row code runs in the record's scan order
        // (delete_all_order.rs). A FlowField filter goes to `delete_all_flow_filtered` above. One row has no order.
        if facts.row_code && sorted_descending(&rec.borrow()) && rows.len() >= 2 {
            return self
                .delete_all_in_scan_order(t, rec, facts.run, rows, set_rule)
                .map(|_| ());
        }
        self.delete_rows_one_by_one(
            t,
            rec,
            cx,
            facts.run,
            rows,
            RowsOf {
                of_al: rows_of_al,
                set_rule,
            },
        )
    }

    /// After a store DeleteAll on `t` (a DeleteAll in one step, or `Truncate` in autoinc.rs): in install code, a database
    /// table of `UNSEEDED_ROWS` does not count as emptied. Only the test session's own DeleteAll is pinned to empty such a
    /// table (corpus:"LT PT OnPrem Tables"/Y17_PowerBIBlob_BlobRoundTrip; Y40 corpus:"LT PT OnPrem Tables"/Y40_PowerBIDefaultSelection_InsertModifyDelete). Whether a fresh tenant's rows
    /// are there yet when install code runs is not, so install code leaves the table unseeded and a later read refuses
    /// (`Session::is_unseeded`, which reads the mark in `self.store`).
    pub(crate) fn forget_install_emptied(&mut self, cx: &al_data::AccessContext, t: &TableDef, temporary: bool) {
        if self.install_scope && !temporary && self.engine.platform_unseeded.contains(&(t.object as usize)) {
            self.store.forget_emptied(cx, t);
        }
    }
}

/// Whether `r` is sorted descending: `Ascending(false)` or a field of its key by `SetAscending(Field, false)`.
pub(super) fn sorted_descending(r: &RecordState) -> bool {
    !(r.ascending && r.field_descending == 0)
}

/// The record a row-by-row DeleteAll deletes `row` through: `rec`'s state without its filters, holding `row` as the column
/// reads it back (its Blobs the record's own), on the one set of table globals `shared` of all rows.
pub(crate) fn row_record(t: &TableDef, rec: &Rec, row: Vec<Value>, shared: &al_builtins::value::TableGlobals) -> Rec {
    let mut row = row;
    crate::sqltime::read_back(&mut row);
    crate::blob_copy::own_row_blobs(rec, &mut row);
    let row_id = crate::version_entry::held_row(t, &row);
    let mut st = state_with_fields(rec, row.into(), al_builtins::marks::Transfer::EventArgument);
    st.row_id = row_id;
    st.filters.clear();
    st.globals = shared.share();
    Rc::new(RefCell::new(st))
}
