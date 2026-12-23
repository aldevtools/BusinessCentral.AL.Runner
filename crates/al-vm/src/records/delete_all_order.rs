//! `DeleteAll` with row code over two or more rows of a record sorted descending (`Ascending(false)` or
//! `SetAscending(Field, false)`), other than a `DeleteAll(true)` statement of AL code on a Record variable (which runs
//! through the live cursor of `delete_all.rs`): the rows are deleted one by one in the record's scan order, each with its
//! row code, then the next row (al-runner issue 9401; assumption `delete-all-row-code-scan-order`, corpus PR 1659).
//!
//! `scan_order_measured` is the one predicate for the record and table facts the probe measured, for this path and the
//! cursor's; everything else keeps main's refusal. While it runs, the row code of each row may read no stored row of any table (a record read, or a read
//! without a record operation: `Session::note_row_code_read`) but the one `IsEmpty` Base App makes
//! (`webhook_is_empty_in_database_delete`), may write no row of the table in any company but the row's
//! own Delete, may write another table only by an Insert into a database table in the session's company, and may not
//! commit, roll back or raise an error (none of that is measured): else the run refuses with main's text, and the
//! assumption is noted only for a run that got to its end. With no other write to the table, the rows found at the start
//! are the rows a live cursor would find.
//!
//! Entry point: `Session::delete_all_in_scan_order`, called by `delete_all_selected` (delete_all.rs).

use super::insert_delete_xrec::RowOf;
use super::*;
use crate::permission_trigger_setup::API_WEBHOOK_SUBSCRIPTION;
use al_builtins::assumptions::{Assumption, assume};

/// The running rows of descending DeleteAlls, innermost last (`Session::row_code_unmeasured`). Empty outside such a row.
pub(crate) type RowCodeUnmeasured = RefCell<Vec<RunningRow>>;

/// One running row of a descending DeleteAll.
#[derive(Default)]
pub(crate) struct RunningRow {
    /// Its row code read a stored row of a table or wrote a temporary table.
    unmeasured: bool,
    /// The subscribers of its OnDatabaseDelete are running.
    in_database_delete: bool,
    /// Its row code made the read of [`Session::webhook_is_empty_in_database_delete`].
    asked_webhook: bool,
}

/// Main's refusal, kept for every shape the probe did not measure.
pub(super) const UNMEASURED: &str = "DeleteAll with delete events, database triggers or OnDelete over two or more rows of a record sorted \
                          descending: the order of the row code is not pinned";

impl Session {
    /// The record and table facts of corpus PR 1659 (tests/al-language/record/crud/DeleteAllRowCodeOrder.al), each by
    /// equality:
    /// - a table of an app, not a platform table (tables 90660 to 90663, :28-111);
    /// - a key of one field over a primary key of one field, no ad hoc key (`PK; Id` and `ByGrp; Grp`, :38-41);
    /// - `Ascending(false)` with no field set by `SetAscending` (:276, :326), or `SetAscending` of the one field of a
    ///   secondary key to false on an ascending record (:332-333, `SetCurrentKey(Grp)`);
    /// - every table extension delete trigger in the table's own app (tableextension 90664, :113-135);
    /// - a table of the normal type (no `TableType`, :28-111), on a record that never called `ChangeCompany` (the probe's
    ///   records call it nowhere; `ChangeCompany(CompanyName())` and `ChangeCompany('')` leave `company` empty).
    pub(super) fn scan_order_measured(&self, t: &TableDef, rec: &Rec) -> bool {
        let table_of_an_app = self.engine.program.objects[t.object as usize]
            .id
            .is_some_and(|id| id < 2_000_000_000);
        let r = rec.borrow();
        let one_field_keys = r.adhoc.is_none() && t.keys.get(r.key).map(Vec::len) == Some(1) && t.keys[0].len() == 1;
        let direction =
            (!r.ascending && r.field_descending == 0) || (r.ascending && r.field_descending == 1 && r.key > 0);
        let app = self.engine.program.objects[t.object as usize].app;
        let own_app_extensions = ["OnBeforeDelete", "OnDelete", "OnAfterDelete"]
            .iter()
            .flat_map(|n| self.ext_triggers(t, n))
            .all(|(e, _)| self.engine.program.objects[e].app == app);
        let normal_table = matches!(
            self.engine.object_facts[t.object as usize].table_type,
            None | Some(al_ir::TableType::Normal)
        );
        let own_company = r.company.is_none() && !r.change_company_called;
        table_of_an_app && one_field_keys && direction && own_app_extensions && normal_table && own_company
    }

    /// `DeleteAll(run)` of `rec` on `t` with row code (delete events, the OnDatabaseDelete global trigger, or OnDelete with
    /// `run`), sorted descending, over two or more rows.
    /// Per row it runs `delete_row`: OnBeforeDeleteEvent, the table extension's OnBeforeDelete, OnDelete, the extension's
    /// OnDelete, OnDatabaseDelete (not for a temporary record), the extension's OnAfterDelete, OnAfterDeleteEvent; with
    /// `run` false the events (RunTrigger No) and OnDatabaseDelete only (DeleteAllRowCodeOrder.al:543-547, :610-613), the
    /// same sequence as one Delete (:566-567), then the next row. The rows go in the scan order: `Ascending(false)` reverses
    /// the primary key inside equal key values too, the `SetAscending` of the key field only that field (:345-349); with a
    /// filter, MarkedOnly, a temporary record and a RecordRef alike (:301-307, :394-399). The probe's row code reads no
    /// row of any table but by Base App's one `IsEmpty` ([`Self::webhook_is_empty_in_database_delete`]): it logs to a
    /// SingleInstance codeunit and reads the field values of its own row, writes no row of the table and does not commit;
    /// an Insert into another table in the session's company is measured on corpus master
    /// (record/crud/RecordPathsUnpinned.al:41-47, :195-241). So once a row's code read a stored row of any table, wrote one
    /// of the table in any company (the row itself, one it has still to visit or one outside the filter), wrote another
    /// table but by that Insert (a Delete, Modify, Rename, bulk write, a write in another company or of a temporary
    /// table), committed or rolled back, or raised an error, the run refuses with main's text, and the assumption is noted
    /// only for a run that got to its end.
    /// `rows` are the rows the caller's forward scan found: the record's order for `SetAscending`, the reverse of it for
    /// `Ascending(false)`.
    pub(super) fn delete_all_in_scan_order(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        run: bool,
        mut rows: Vec<Vec<Value>>,
        set_rule: Option<&StatementMedia>,
    ) -> Result<Value, Signal> {
        if !self.scan_order_measured(t, rec) {
            return unsupported(UNMEASURED);
        }
        if !rec.borrow().ascending {
            rows.reverse();
        }
        // One fresh set of table globals for all rows (ADR-021 decision 6), as the other row-by-row DeleteAll.
        let shared = al_builtins::value::TableGlobals::new_shared();
        for row in rows {
            let row = super::delete_all::row_record(rec, row, &shared);
            self.delete_row_in_scan_order(t, rec, &row, run, None, set_rule)?;
        }
        assume(Assumption::DeleteAllRowCodeScanOrder);
        Ok(Value::Null)
    }

    /// The `Delete(run)` of `row`, one row of a descending DeleteAll with row code on `rec` (`delete_all`: the caller of a
    /// statement of AL code, as `delete_row` takes it), refused with main's text once its row code did what the probe did
    /// not measure ([`Self::delete_all_in_scan_order`]).
    pub(super) fn delete_row_in_scan_order(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        row: &Rec,
        run: bool,
        delete_all: Option<RowOf>,
        set_rule: Option<&StatementMedia>,
    ) -> Result<(), Signal> {
        let pk = Self::sql_key(row, t, &row.borrow().fields);
        let mark = self.tx.write_log_mark();
        let temp_writes = self.temp_table_writes(rec)?;
        self.row_code_unmeasured.borrow_mut().push(RunningRow::default());
        let deleted = self.delete_row(t, row, run, delete_all, set_rule);
        let ran = self.row_code_unmeasured.borrow_mut().pop().unwrap_or_default();
        match deleted {
            Err(Signal::Error(_)) => return unsupported(UNMEASURED),
            other => other?,
        };
        if ran.unmeasured || !self.wrote_measured(t, rec, &pk, mark, temp_writes)? {
            return unsupported(UNMEASURED);
        }
        if ran.asked_webhook {
            assume(Assumption::DeleteAllWebhookIsEmpty);
        }
        Ok(())
    }

    /// Notes a read of a stored row (any table and company, temporary or not) for every running descending DeleteAll row,
    /// at the site that reads it: a record method (`read_checks_noted`), a scan (`unseeded_read`), a FlowField, a
    /// query or a TableRelation (`note_indirect_read`), a Blob (`load_blobs`), `RecordRef.IsDirty` (`rr_is_dirty`), the
    /// load of a partial record's missing fields (`load_missing_fields_of`, `gone_partial`), the temporary rows a
    /// `StartSession` hands over (`start_background_session`) and an XmlPort import's check of a stored row.
    pub(crate) fn note_row_code_read(&self) {
        self.row_code_unmeasured
            .borrow_mut()
            .iter_mut()
            .for_each(|row| row.unmeasured = true);
    }

    /// The read checks of a record method on `rec` (`record_op_checked`), after [`Self::note_row_code_read`] for one that
    /// reads stored rows, and the same mark for a write of a temporary table (it takes no entry in the write log
    /// `wrote_measured` reads).
    pub(super) fn read_checks_noted(&mut self, method: RecordOp, rec: &Rec, t: &TableDef) -> Result<(), Signal> {
        if self.webhook_is_empty_in_database_delete(method, t, rec) {
            // The checks note every read too; this one leaves the mark as it was.
            let before = (self.row_code_unmeasured.borrow().last()).is_some_and(|row| row.unmeasured);
            let checked = self.read_checks(method, rec, t);
            if let Some(row) = self.row_code_unmeasured.borrow_mut().last_mut() {
                row.unmeasured = before;
                row.asked_webhook = true;
            }
            return checked;
        }
        let read = Self::is_read_call(method) || matches!(method, RecordOp::CountApprox | RecordOp::LoadFields);
        if read || (method.writes() && rec.borrow().temporary) {
            self.note_row_code_read();
        }
        self.read_checks(method, rec, t)
    }

    /// The one read of a stored table that row code may make (assumption `delete-all-webhook-is-empty`): an OnDatabaseDelete
    /// subscriber asks `IsEmpty` of a Record "API Webhook Subscription" without filters, in the one DeleteAll that runs.
    /// Measured by corpus-pr2642:"DRO Webhook Probe"/RowCodeReads_WebhookIsEmpty_Order. Base App's own subscriber (codeunit
    /// 49, then "API Webhook Notification Mgt.") asks it for every deleted row, so also in
    /// corpus:"DRO Probe"/DatabaseTriggerOnly_Order. There the table is empty: a table that holds a row is noted by
    /// [`Self::note_row_code_not_empty`].
    fn webhook_is_empty_in_database_delete(&self, method: RecordOp, t: &TableDef, rec: &Rec) -> bool {
        method == RecordOp::IsEmpty
            && matches!(self.row_code_unmeasured.borrow().as_slice(), [row] if row.in_database_delete)
            && self.table_id(t) == Some(API_WEBHOOK_SUBSCRIPTION)
            && self.is_al_record_call(RecordOp::IsEmpty, rec)
            && Self::unfiltered_in_own_company(&rec.borrow())
    }

    /// [`Self::note_row_code_read`] for an `IsEmpty` that found a row.
    pub(super) fn note_row_code_not_empty(&self, method: RecordOp, rows: usize) {
        if method == RecordOp::IsEmpty && rows > 0 {
            self.note_row_code_read();
        }
    }

    /// Runs `raise`, the raise of OnDatabaseDelete, for the innermost running row of a descending DeleteAll, if any.
    pub(crate) fn in_row_database_delete<T>(&mut self, raise: impl FnOnce(&mut Self) -> T) -> T {
        let set = |s: &Self, on: bool| {
            let mut rows = s.row_code_unmeasured.borrow_mut();
            rows.last_mut()
                .map(|row| std::mem::replace(&mut row.in_database_delete, on))
        };
        let outer = set(self, true);
        let raised = raise(self);
        set(self, outer.unwrap_or(false));
        raised
    }

    /// The writes the temporary table of `rec` took so far (its own store); 0 for a database record.
    fn temp_table_writes(&mut self, rec: &Rec) -> Result<u64, Signal> {
        match rec.borrow().temporary {
            true => Ok(self.store_for(rec)?.writes()),
            false => Ok(0),
        }
    }

    /// Whether one row of the DeleteAll, since `mark` (and `temp_writes`, [`Self::temp_table_writes`]), wrote only what the
    /// probes measured, and the transaction went on (no Commit, no rollback: the write log of `mark` is still open):
    /// - of `t`, in any company (a table with DataPerCompany = false keeps one set of rows for all companies), exactly
    ///   one write, the row's own Delete under `pk`, for a database record; none for a temporary one, whose own table took
    ///   exactly one write;
    /// - of every other table, an Insert in the session's company (RecordPathsUnpinned.al:41-47, :195-241).
    fn wrote_measured(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        pk: &[Value],
        mark: crate::state::WriteLogMark,
        temp_writes: u64,
    ) -> Result<bool, Signal> {
        use crate::state::TxWriteKind;
        let Some(writes) = self.tx.writes_since(mark) else {
            return Ok(false);
        };
        let (own, other): (Vec<_>, Vec<_>) = writes.iter().partition(|w| w.table == t.object);
        let other_measured = other
            .iter()
            .all(|w| w.kind == TxWriteKind::Insert && w.company.is_none());
        if rec.borrow().temporary {
            return Ok(other_measured && own.is_empty() && self.store_for(rec)?.writes() == temp_writes + 1);
        }
        let own_delete =
            matches!(own.as_slice(), [w] if w.kind == TxWriteKind::Delete && crate::query_cache::same_rows(&w.pk, pk));
        Ok(other_measured && own_delete)
    }
}
