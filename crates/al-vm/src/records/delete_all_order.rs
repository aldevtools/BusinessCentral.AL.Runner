//! `DeleteAll` with row code over two or more rows of a record sorted descending (`Ascending(false)` or
//! `SetAscending(Field, false)`), other than a `DeleteAll(true)` statement of AL code on a Record variable (which runs
//! through the live cursor of `delete_all.rs`): the rows are deleted one by one in the record's scan order, each with its
//! row code, then the next row (al-runner issue 9401; assumption `delete-all-row-code-scan-order`, corpus PR 1659).
//!
//! `scan_order_measured` is the one predicate for the record and table facts the probe measured, for this path and the
//! cursor's; everything else keeps main's refusal. While it runs, the row code of each row may read no stored row of any
//! table (a record read, or a read without a record operation: `Session::note_row_code_read`) but the measured reads of
//! `Session::row_code_read_starts`, may write no row of the table in any company but the row's own Delete, may write
//! another table only by an Insert into a database table in the session's company, and may not commit, roll back or
//! raise an error (none of that is measured): else the run refuses with main's text, and the assumption is noted only for
//! a run that got to its end. With no other write to the table, the rows found at the start are the rows a live cursor
//! would find.
//!
//! Entry point: `Session::delete_all_in_scan_order`, called by `delete_all_selected` (delete_all.rs).

use super::insert_delete_xrec::RowOf;
use super::*;
use crate::permission_trigger_setup::API_WEBHOOK_SUBSCRIPTION;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};
use std::rc::Rc;

/// The running rows of descending DeleteAlls, innermost last (`Session::row_code_unmeasured`). Empty outside such a row.
pub(crate) type RowCodeUnmeasured = RefCell<Vec<RunningRow>>;

/// One running row of a descending DeleteAll.
#[derive(Default)]
pub(crate) struct RunningRow {
    /// Its row code read a stored row of a table or wrote a temporary table.
    unmeasured: bool,
    /// The step of the row code that is running; none outside the four the probes read at (a table extension's trigger too).
    place: Option<RowPlace>,
    /// Its row code made a measured read ([`Session::row_code_read_starts`]).
    served: bool,
    /// Table object of the DeleteAll, when its statement is the one the read probe measured ([`Session::probed_reads_of`]).
    probed_reads: Option<u32>,
    /// The `RunTrigger` of the running DeleteAll.
    run: bool,
    /// The record whose `FindSet` was served: its `Next` belongs to that read.
    find_set: Option<usize>,
}

/// A step of one row's `Delete` at which a read of the row code is measured (corpus-pr2642:"DRO Probe", DeleteAllRowCodeReads.al).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum RowPlace {
    BeforeDeleteEvent,
    OnDelete,
    DatabaseDelete,
    AfterDeleteEvent,
}

/// A measured read that is running: the mark as it was before it, restored by [`Session::row_code_read_ends`].
pub(crate) struct RowRead {
    before: bool,
    /// The probe's read found its row (`Get`, `FindFirst`, `FindSet` of another table) or an empty table (the webhook
    /// `IsEmpty`).
    needs_true: bool,
    find_set: Option<usize>,
}

/// Base App table "Change Log Setup (Table)".
const CHANGE_LOG_SETUP_TABLE: u32 = 403;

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
        let r = rec.borrow();
        let one_field_keys = r.adhoc.is_none() && t.keys.get(r.key).map(Vec::len) == Some(1) && t.keys[0].len() == 1;
        let direction =
            (!r.ascending && r.field_descending == 0) || (r.ascending && r.field_descending == 1 && r.key > 0);
        let app = self.engine.program.objects[t.object as usize].app;
        let own_app_extensions = ["OnBeforeDelete", "OnDelete", "OnAfterDelete"]
            .iter()
            .flat_map(|n| self.ext_triggers(t, n))
            .all(|(e, _)| self.engine.program.objects[e].app == app);
        let own_company = r.company.is_none() && !r.change_company_called;
        self.normal_table_of_an_app(t) && one_field_keys && direction && own_app_extensions && own_company
    }

    /// `DeleteAll(run)` of `rec` on `t` with row code (delete events, the OnDatabaseDelete global trigger, or OnDelete with
    /// `run`), sorted descending, over two or more rows.
    /// Per row it runs `delete_row`: OnBeforeDeleteEvent, the table extension's OnBeforeDelete, OnDelete, the extension's
    /// OnDelete, OnDatabaseDelete (not for a temporary record), the extension's OnAfterDelete, OnAfterDeleteEvent; with
    /// `run` false the events (RunTrigger No) and OnDatabaseDelete only (DeleteAllRowCodeOrder.al:543-547, :610-613), the
    /// same sequence as one Delete (:566-567), then the next row. The rows go in the scan order: `Ascending(false)` reverses
    /// the primary key inside equal key values too, the `SetAscending` of the key field only that field (:345-349); with a
    /// filter, MarkedOnly, a temporary record and a RecordRef alike (:301-307, :394-399). The order probe's row code logs
    /// to a SingleInstance codeunit and reads the field values of its own row, writes no row of the table and does not
    /// commit; an Insert into another table in the session's company is measured on corpus master
    /// (record/crud/RecordPathsUnpinned.al:41-47, :195-241). So once a row's code read a stored row of any table by a read
    /// that is not measured ([`Self::row_code_read_starts`]), wrote one of the table in any company (the row itself, one it has still to visit or one outside the filter), wrote another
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
            let row = super::delete_all::row_record(t, rec, row, &shared);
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
        let probed_reads = self.probed_reads_of(t, rec);
        self.row_code_unmeasured.borrow_mut().push(RunningRow {
            probed_reads,
            run,
            ..RunningRow::default()
        });
        let deleted = self.delete_row(t, row, run, delete_all, set_rule);
        let ran = self.row_code_unmeasured.borrow_mut().pop().unwrap_or_default();
        match deleted {
            Err(Signal::Error(_)) => return unsupported(UNMEASURED),
            other => other?,
        };
        if ran.unmeasured || !self.wrote_measured(t, rec, &pk, mark, temp_writes)? {
            return unsupported(UNMEASURED);
        }
        if ran.served {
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
        let read = Self::is_read_call(method) || matches!(method, RecordOp::CountApprox | RecordOp::LoadFields);
        if read || (method.writes() && rec.borrow().temporary) {
            self.note_row_code_read();
        }
        self.read_checks(method, rec, t)
    }

    /// `Some` for a record method that is one of the reads row code of a descending DeleteAll may make (assumption
    /// `delete-all-webhook-is-empty`), while the one DeleteAll that runs has one row running. The method still marks the
    /// row as every read does; [`Self::row_code_read_ends`] takes that mark back.
    pub(super) fn row_code_read_starts(
        &self,
        method: RecordOp,
        rec: &Rec,
        t: &TableDef,
        args: &[Value],
    ) -> Option<RowRead> {
        let rows = self.row_code_unmeasured.borrow();
        let [row] = rows.as_slice() else {
            return None;
        };
        let place = row.place?;
        let webhook = self.webhook_is_empty(place, method, t, rec);
        let measured =
            webhook || self.change_log_setup_get(place, method, t, rec) || self.probed_read(row, method, t, rec, args);
        measured.then(|| RowRead {
            before: row.unmeasured,
            // A `FindSet` of the DeleteAll's own table finds nothing after the last row, which the probe measured.
            needs_true: webhook
                || matches!(method, RecordOp::Get | RecordOp::FindFirst)
                || (method == RecordOp::FindSet && row.probed_reads != Some(t.object)),
            find_set: (method == RecordOp::FindSet).then_some(Rc::as_ptr(rec) as usize),
        })
    }

    pub(super) fn row_code_read_ends(&mut self, read: Option<RowRead>, done: &Result<Value, Signal>) {
        let Some(read) = read else {
            return;
        };
        let answered = match done {
            Ok(v) => !read.needs_true || matches!(v, Value::Boolean(true)),
            Err(_) => false,
        };
        if let (true, Some(row)) = (answered, self.row_code_unmeasured.borrow_mut().last_mut()) {
            row.unmeasured = read.before;
            row.served = true;
            row.find_set = read.find_set.or(row.find_set);
        }
    }

    /// An OnDatabaseDelete subscriber asks `IsEmpty` of a Record "API Webhook Subscription" without filters. Measured by
    /// corpus-pr2642:"DRO Webhook Probe"/RowCodeReads_WebhookIsEmpty_Order on an empty table. Base App's own subscriber
    /// (codeunit 49, then "API Webhook Notification Mgt.") asks it for every deleted row, so also in
    /// corpus:"DRO Probe"/DatabaseTriggerOnly_Order.
    fn webhook_is_empty(&self, place: RowPlace, method: RecordOp, t: &TableDef, rec: &Rec) -> bool {
        place == RowPlace::DatabaseDelete
            && method == RecordOp::IsEmpty
            && self.table_id(t) == Some(API_WEBHOOK_SUBSCRIPTION)
            && self.is_al_record_call(RecordOp::IsEmpty, rec)
            && Self::unfiltered_in_own_company(&rec.borrow())
    }

    /// An OnDatabaseDelete subscriber calls `Get` on a temporary Record "Change Log Setup (Table)" that holds the row: Base
    /// App's Change Log Management, once a codeunit that ran before turned the change log on. Evidence: codeunit 90667
    /// "DRO Probe" passes on real BC after codeunit 75887 in BC's order (corpus CI).
    fn change_log_setup_get(&self, place: RowPlace, method: RecordOp, t: &TableDef, rec: &Rec) -> bool {
        place == RowPlace::DatabaseDelete
            && method == RecordOp::Get
            && self.table_id(t) == Some(CHANGE_LOG_SETUP_TABLE)
            && self.is_al_record_call(RecordOp::Get, rec)
            && rec.borrow().temporary
    }

    /// The table of a DeleteAll whose statement is the read probe's: a Record variable's `DeleteAll` with `Ascending(false)`
    /// on the primary key, without filters, not temporary, not MarkedOnly, in the session's company
    /// (corpus-pr2642:"DRO Probe", DeleteAllRowCodeReads.al: "Not in this area").
    fn probed_reads_of(&self, t: &TableDef, rec: &Rec) -> Option<u32> {
        let r = rec.borrow();
        let descending_primary_key = !r.ascending && r.field_descending == 0 && r.key == 0;
        (descending_primary_key
            && Self::unfiltered_in_own_company(&r)
            && self.is_al_record_call(RecordOp::DeleteAll, rec))
        .then_some(t.object)
    }

    /// The 11 reads of corpus-pr2642:"DRO Probe"/RowCodeReads_*_Order, in OnBeforeDeleteEvent, OnDelete, OnDatabaseDelete
    /// or OnAfterDeleteEvent (`DeleteAll(false)`: OnDatabaseDelete only), each of a database table of an app, of the normal
    /// type, through a record in its default order in the session's company:
    /// - another table: `IsEmpty` (also with a `SetRange` of one value on the one field of its primary key), `Count`, `Get` with that one
    ///   key value, `FindFirst`, `FindSet` and its `Next`, `Count` of a RecordRef;
    /// - the table of the DeleteAll: `IsEmpty`, `Count`, `FindSet` and its `Next`;
    /// - `CalcFields` of one `count` FlowField without conditions over another table, on a record of the DeleteAll's table.
    fn probed_read(&self, row: &RunningRow, method: RecordOp, t: &TableDef, rec: &Rec, args: &[Value]) -> bool {
        let Some(deleting) = row.probed_reads else {
            return false;
        };
        let r = rec.borrow();
        let own_company = !r.temporary && r.company.is_none() && !r.change_company_called;
        let placed = row.run || row.place == Some(RowPlace::DatabaseDelete);
        if !(placed && own_company && self.normal_table_of_an_app(t)) {
            return false;
        }
        // A FlowField read asks nothing of the order of the record it is calculated on.
        if method == RecordOp::CalcFields {
            return t.object == deleting && self.is_al_record_call(method, rec) && self.counts_another_table(t, args);
        }
        let default_order = r.adhoc.is_none()
            && r.key == 0
            && r.ascending
            && r.field_descending == 0
            && !r.marked_only
            && r.run_page_link.is_none();
        if !default_order {
            return false;
        }
        let other = t.object != deleting;
        let variable = self.is_al_record_call(method, rec);
        let unfiltered = r.filters.is_empty() && r.decimal_cut_filters.is_empty() && r.view_assumptions.is_empty();
        let pk = t.keys.first().filter(|k| k.len() == 1).and_then(|k| k.first());
        match method {
            RecordOp::IsEmpty if variable && args.is_empty() => {
                // The one filter probed is a `SetRange` of one value on the Integer primary key field.
                let one_value = |f: &FieldFilter| {
                    pk == Some(&f.field)
                        && f.group == 0
                        && matches!(&f.expr, FilterExpr::Range(Some(Value::Integer(a)), Some(Value::Integer(b))) if a == b)
                };
                unfiltered || (other && r.filters.iter().all(one_value))
            }
            RecordOp::Count if args.is_empty() => unfiltered && (variable || (other && self.through_recordref)),
            RecordOp::Get => variable && other && unfiltered && pk.is_some() && args.len() == 1,
            RecordOp::FindFirst => variable && other && unfiltered && args.is_empty(),
            RecordOp::FindSet => variable && unfiltered && args.is_empty(),
            RecordOp::Next => variable && args.is_empty() && row.find_set == Some(Rc::as_ptr(rec) as usize),
            _ => false,
        }
    }

    /// Whether `args` of a `CalcFields` on a record of `t` name one field, a `count` FlowField without conditions over another
    /// database table of an app, of the normal type.
    fn counts_another_table(&self, t: &TableDef, args: &[Value]) -> bool {
        let [Value::Integer(field)] = args else {
            return false;
        };
        let schema = self.engine.program.objects[t.object as usize].table.as_ref();
        let calc = schema.and_then(|s| s.fields.get(*field as usize)?.calc.as_ref());
        calc.is_some_and(|c| {
            let source = self.engine.tables[c.table].as_ref();
            c.method == al_ir::CalcMethod::Count
                && !c.negate
                && c.conds.is_empty()
                && source.is_some_and(|src| src.object != t.object && self.normal_table_of_an_app(src))
        })
    }

    /// Runs `raise`, the step `place` of the innermost running row of a descending DeleteAll, if any.
    pub(crate) fn in_row_place<T>(&mut self, place: RowPlace, raise: impl FnOnce(&mut Self) -> T) -> T {
        let set = |s: &Self, place: Option<RowPlace>| {
            let mut rows = s.row_code_unmeasured.borrow_mut();
            rows.last_mut().map(|row| std::mem::replace(&mut row.place, place))
        };
        let outer = set(self, Some(place));
        let raised = raise(self);
        set(self, outer.flatten());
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
