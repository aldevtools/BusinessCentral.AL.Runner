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
use crate::globaltriggers::GlobalOp;
use crate::permission_trigger_setup::API_WEBHOOK_SUBSCRIPTION;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::value::RtType;
use std::rc::{Rc, Weak};

/// The running rows of descending DeleteAlls, innermost last (`Session::row_code_unmeasured`). Empty outside such a row.
pub(crate) type RowCodeUnmeasured = RefCell<Vec<RunningRow>>;

/// One running row of a descending DeleteAll.
#[derive(Default)]
pub(crate) struct RunningRow {
    /// Its row code read a stored row of a table or wrote a temporary table.
    unmeasured: bool,
    /// The step of the row code that is running; none outside the four the probes read at (a table extension's trigger too).
    place: Option<RowPlace>,
    /// The assumptions of the measured reads its row code made ([`Session::row_code_read_starts`]).
    served: Vec<Assumption>,
    /// Table object of the DeleteAll, when its statement is the one the read probe measured ([`Session::probed_reads_of`]).
    probed_reads: Option<u32>,
    /// Its statement is one the `Get` of table 403 was measured with ([`Session::setup_get_statement`]).
    setup_get: bool,
    /// The `RunTrigger` of the running DeleteAll.
    run: bool,
    /// The record of the running `Delete` (the Rec of its row code) and the record of the DeleteAll statement.
    records: Vec<Weak<RefCell<RecordState>>>,
    /// The measured read that is running.
    reading: Option<RowRead>,
    /// What the last served `FindSet`, or the last `Next` of it, found: the next `Next` of that record belongs to it.
    found: Option<Found>,
}

/// The row a record stands on after its served `FindSet` or `Next`. The handle keeps its allocation, so no later record is
/// taken for this one.
struct Found {
    rec: Weak<RefCell<RecordState>>,
    key: Vec<Value>,
    /// The step that ran, and the end of the write log then: the probe's `Next` runs at the step of its `FindSet`, with no
    /// write between the two.
    place: Option<RowPlace>,
    writes: crate::state::WriteLogMark,
}

impl Found {
    /// Whether `rec` is that record and still stands on the row: AL code moved neither its position nor its key fields.
    fn stands(&self, rec: &Rec, t: &TableDef) -> bool {
        let r = rec.borrow();
        is(&self.rec, rec)
            && (r.position.as_deref()).is_some_and(|p| crate::query_cache::same_rows(p, &self.key))
            && crate::query_cache::same_rows(&t.primary_key(&r.fields), &self.key)
    }
}

fn is(handle: &Weak<RefCell<RecordState>>, rec: &Rec) -> bool {
    handle.as_ptr() == Rc::as_ptr(rec)
}

/// A step of one row's `Delete` at which a read of the row code is measured (corpus-pr2642:"DRO Probe", DeleteAllRowCodeReads.al).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum RowPlace {
    BeforeDeleteEvent,
    OnDelete,
    DatabaseDelete,
    AfterDeleteEvent,
}

/// A measured read that is running. It leaves no mark on the row; every other read made while it runs does.
struct RowRead {
    method: RecordOp,
    rec: Weak<RefCell<RecordState>>,
    /// The table whose rows it reads: for `CalcFields` the one the FlowField counts.
    table: u32,
    /// The probe's read found its row (`Get`, `FindFirst`, `FindSet` of another table) or an empty table (the webhook
    /// `IsEmpty`).
    needs_true: bool,
    /// The assumption the read rests on.
    assumption: Assumption,
}

/// Base App table "Change Log Setup (Table)".
const CHANGE_LOG_SETUP_TABLE: u32 = 403;

/// Main's refusal, kept for every shape the probe did not measure.
pub(super) const UNMEASURED: &str = "DeleteAll with delete events, database triggers or OnDelete over two or more rows of a record sorted \
                          descending: the order of the row code is not pinned";

/// Whether the reads of `r` go as the probes' records read: no SetAutoCalcFields, no load list, and the ReadIsolation and
/// the security filtering of a variable declared without them.
fn reads_as_declared(r: &RecordState) -> bool {
    r.auto_calc.is_empty()
        && r.load.list == Default::default()
        && r.read_isolation == Default::default()
        && r.security_filtering == 0
        && !r.security_filtering_unpinned
}

/// The primary key, ascending.
fn in_default_order(r: &RecordState) -> bool {
    r.adhoc.is_none() && r.key == 0 && r.ascending && r.field_descending == 0
}

/// The one field of the primary key, when it is an Integer.
fn integer_key(t: &TableDef) -> Option<usize> {
    let [field] = t.keys.first()?.as_slice() else {
        return None;
    };
    (t.fields[*field].ty == RtType::Integer).then_some(*field)
}

/// Whether `args` of a `Get` are the one Integer of an Integer primary key.
fn by_one_integer_key(t: &TableDef, args: &[Value]) -> bool {
    integer_key(t).is_some() && matches!(args, [Value::Integer(_)])
}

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
        let mut bulk = self.bulk_rows(t, rec, GlobalOp::Delete, rows);
        while let Some(row) = self.next_bulk_row(t, &mut bulk)? {
            let row = super::delete_all::row_record(t, rec, row, &shared);
            self.in_bulk_row(&bulk, &row, |s| {
                s.delete_row_in_scan_order(t, rec, &row, run, None, set_rule)
            })?;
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
        let setup_get = self.setup_get_statement(rec);
        self.row_code_unmeasured.borrow_mut().push(RunningRow {
            probed_reads,
            setup_get,
            run,
            records: vec![Rc::downgrade(row), Rc::downgrade(rec)],
            ..RunningRow::default()
        });
        let deleted = self.delete_row(t, row, run, delete_all, set_rule, false);
        let ran = self.row_code_unmeasured.borrow_mut().pop().unwrap_or_default();
        match deleted {
            Err(Signal::Error(_)) => return unsupported(UNMEASURED),
            other => other?,
        };
        if ran.unmeasured || !self.wrote_measured(t, rec, &pk, mark, temp_writes)? {
            return unsupported(UNMEASURED);
        }
        ran.served.into_iter().for_each(assume);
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

    /// [`Self::note_row_code_read`] for a read of rows of `table`, unless it is the measured read that is running.
    pub(crate) fn note_row_code_read_of(&self, table: u32) {
        let measured = |r: &RunningRow| r.reading.as_ref().is_some_and(|read| read.table == table);
        if !self.row_code_unmeasured.borrow().iter().any(measured) {
            self.note_row_code_read();
        }
    }

    /// Whether `method` on `rec` is the measured read that is running.
    fn is_measured_row_read(&self, method: RecordOp, rec: &Rec) -> bool {
        (self.row_code_unmeasured.borrow().iter())
            .filter_map(|row| row.reading.as_ref())
            .any(|read| read.method == method && is(&read.rec, rec))
    }

    /// The read checks of a record method on `rec` (`record_op_checked`), after [`Self::note_row_code_read`] for one that
    /// reads stored rows, and the same mark for a write of a temporary table (it takes no entry in the write log
    /// `wrote_measured` reads).
    pub(super) fn read_checks_noted(&mut self, method: RecordOp, rec: &Rec, t: &TableDef) -> Result<(), Signal> {
        let read = Self::is_read_call(method) || matches!(method, RecordOp::CountApprox | RecordOp::LoadFields);
        if (read && !self.is_measured_row_read(method, rec)) || (method.writes() && rec.borrow().temporary) {
            self.note_row_code_read();
        }
        self.read_checks(method, rec, t)
    }

    /// Starts a record method that is one of the reads row code of a descending DeleteAll may make (assumptions
    /// `delete-all-webhook-is-empty` and `delete-all-change-log-setup-get`), while the one DeleteAll that runs has one row
    /// running, and says whether it is one: then [`Self::row_code_read_ends`] ends it. Every other read marks the row, also
    /// one made while the measured read runs ([`Self::note_row_code_read_of`]).
    pub(super) fn row_code_read_starts(&self, method: RecordOp, rec: &Rec, t: &TableDef, args: &[Value]) -> bool {
        let mut rows = self.row_code_unmeasured.borrow_mut();
        let [row] = rows.as_mut_slice() else {
            return false;
        };
        let writes = self.tx.write_log_mark();
        let follows =
            (row.found.as_ref()).is_some_and(|f| f.place == row.place && f.writes == writes && f.stands(rec, t));
        if method != RecordOp::Next && row.found.as_ref().is_some_and(|f| is(&f.rec, rec)) {
            row.found = None;
        }
        let (Some(place), None) = (row.place, &row.reading) else {
            return false;
        };
        let webhook = self.webhook_is_empty(place, method, t, rec);
        let change_log = row.setup_get && self.change_log_setup_get(place, method, t, rec, args);
        let table = match webhook || change_log {
            true => Some(t.object),
            false => self.probed_read(row, method, t, rec, args, follows),
        };
        let Some(table) = table else {
            return false;
        };
        row.reading = Some(RowRead {
            method,
            rec: Rc::downgrade(rec),
            table,
            // A `FindSet` of the DeleteAll's own table finds nothing after the last row, which the probe measured.
            needs_true: webhook
                || matches!(method, RecordOp::Get | RecordOp::FindFirst)
                || (method == RecordOp::FindSet && row.probed_reads != Some(t.object)),
            assumption: match change_log {
                true => Assumption::DeleteAllChangeLogSetupGet,
                false => Assumption::DeleteAllWebhookIsEmpty,
            },
        });
        true
    }

    /// Ends the measured read `started` says is running, on `rec`. One that raised, or did not find what the probe's found, is
    /// a read that is not measured.
    pub(super) fn row_code_read_ends(&self, started: bool, rec: &Rec, t: &TableDef, done: &Result<Value, Signal>) {
        if !started {
            return;
        }
        let mut rows = self.row_code_unmeasured.borrow_mut();
        let Some((row, read)) = rows
            .last_mut()
            .and_then(|row| row.reading.take().map(|read| (row, read)))
        else {
            return;
        };
        let answered = match done {
            Ok(v) => !read.needs_true || matches!(v, Value::Boolean(true)),
            Err(_) => false,
        };
        if !answered {
            row.unmeasured = true;
            return;
        }
        if !row.served.contains(&read.assumption) {
            row.served.push(read.assumption);
        }
        if matches!(read.method, RecordOp::FindSet | RecordOp::Next) {
            let key = t.primary_key(&rec.borrow().fields);
            row.found = Some(Found {
                rec: read.rec,
                key,
                place: row.place,
                writes: self.tx.write_log_mark(),
            });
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

    /// An OnDatabaseDelete subscriber calls `Get` with one Integer on a temporary Record "Change Log Setup (Table)" that holds
    /// the row: Base App's Change Log Management, once a codeunit that ran before turned the change log on (assumption
    /// `delete-all-change-log-setup-get`).
    fn change_log_setup_get(&self, place: RowPlace, method: RecordOp, t: &TableDef, rec: &Rec, args: &[Value]) -> bool {
        let r = rec.borrow();
        place == RowPlace::DatabaseDelete
            && method == RecordOp::Get
            && self.table_id(t) == Some(CHANGE_LOG_SETUP_TABLE)
            && self.is_al_record_call(RecordOp::Get, rec)
            && by_one_integer_key(t, args)
            && r.temporary
            && r.filters.is_empty()
            && Self::only_filters_in_own_company(&r)
            && reads_as_declared(&r)
            && in_default_order(&r)
    }

    /// Whether the `DeleteAll` on `rec` is a statement [`Self::change_log_setup_get`] was measured with: of a Record variable
    /// or a RecordRef in the state it was declared in, but for its order (one of [`Self::scan_order_measured`]), filters in
    /// filter group 0, and MarkedOnly (corpus-pr2820:"DRO Setup Probe"/RowCodeReads_TempChangeLogSetupGet_*).
    fn setup_get_statement(&self, rec: &Rec) -> bool {
        let r = rec.borrow();
        (self.is_al_record_call(RecordOp::DeleteAll, rec) || self.through_recordref)
            && Self::only_filters_and_marks_in_own_company(&r)
            && r.filters.iter().all(|f| f.group == 0)
            && reads_as_declared(&r)
    }

    /// The table of a DeleteAll whose statement is the read probe's: a Record variable's `DeleteAll` with `Ascending(false)`
    /// on the primary key, without filters, not temporary, not MarkedOnly, in the session's company
    /// (corpus-pr2642:"DRO Probe", DeleteAllRowCodeReads.al: "Not in this area").
    fn probed_reads_of(&self, t: &TableDef, rec: &Rec) -> Option<u32> {
        let r = rec.borrow();
        let descending_primary_key = !r.ascending && r.field_descending == 0 && r.key == 0;
        (descending_primary_key
            && Self::unfiltered_in_own_company(&r)
            && reads_as_declared(&r)
            && self.is_al_record_call(RecordOp::DeleteAll, rec))
        .then_some(t.object)
    }

    /// The 11 reads of corpus-pr2642:"DRO Probe"/RowCodeReads_*_Order, in OnBeforeDeleteEvent, OnDelete, OnDatabaseDelete
    /// or OnAfterDeleteEvent (`DeleteAll(false)`: OnDatabaseDelete only), each of a database table of an app, of the normal
    /// type, through a record in the state it was declared in; the table it reads when `method` is one of them:
    /// - another table: `IsEmpty` (also with a `SetRange` of one value on the one Integer field of its primary key), `Count`,
    ///   `Get` with that one key value, `FindFirst`, `FindSet` and its `Next` (`follows`), `Count` of a RecordRef;
    /// - the table of the DeleteAll, through a variable of the row code's own: `IsEmpty`, `Count`, `FindSet` and its `Next`;
    /// - `CalcFields` of one `count` FlowField without conditions over another table, on a record of the DeleteAll's table in
    ///   any order.
    fn probed_read(
        &self,
        row: &RunningRow,
        method: RecordOp,
        t: &TableDef,
        rec: &Rec,
        args: &[Value],
        follows: bool,
    ) -> Option<u32> {
        let deleting = row.probed_reads?;
        let r = rec.borrow();
        let placed = row.run || row.place == Some(RowPlace::DatabaseDelete);
        if !(placed && self.normal_table_of_an_app(t) && reads_as_declared(&r)) {
            return None;
        }
        let variable = self.is_al_record_call(method, rec);
        let unfiltered = Self::unfiltered_in_own_company(&r);
        if method == RecordOp::CalcFields {
            let measured = t.object == deleting && variable && unfiltered;
            return measured.then(|| self.counted_table(t, args)).flatten();
        }
        let other = t.object != deleting;
        let own_variable = !row.records.iter().any(|w| is(w, rec)) && !self.is_live_xrec(rec);
        if !(in_default_order(&r) && (other || own_variable)) {
            return None;
        }
        let measured = match method {
            RecordOp::IsEmpty => {
                // The one filter probed is a `SetRange` of one value on the Integer primary key field.
                let one_value = |f: &FieldFilter| {
                    integer_key(t) == Some(f.field)
                        && f.group == 0
                        && matches!(&f.expr, FilterExpr::Range(Some(Value::Integer(a)), Some(Value::Integer(b))) if a == b)
                };
                let one_row = || {
                    other && !r.temporary && Self::only_filters_in_own_company(&r) && r.filters.iter().all(one_value)
                };
                variable && args.is_empty() && (unfiltered || one_row())
            }
            RecordOp::Count => unfiltered && args.is_empty() && (variable || (other && self.through_recordref)),
            RecordOp::Get => variable && other && unfiltered && by_one_integer_key(t, args),
            RecordOp::FindFirst => variable && other && unfiltered && args.is_empty(),
            RecordOp::FindSet => variable && unfiltered && args.is_empty(),
            RecordOp::Next => variable && unfiltered && args.is_empty() && follows,
            _ => false,
        };
        measured.then_some(t.object)
    }

    /// The table counted by the one field `args` of a `CalcFields` on a record of `t` name, when that is a `count` FlowField
    /// without conditions over another database table of an app, of the normal type.
    fn counted_table(&self, t: &TableDef, args: &[Value]) -> Option<u32> {
        let [Value::Integer(field)] = args else {
            return None;
        };
        let schema = self.engine.program.objects[t.object as usize].table.as_ref()?;
        let c = schema.fields.get(*field as usize)?.calc.as_ref()?;
        let source = self.engine.tables[c.table].as_ref()?;
        let measured = c.method == al_ir::CalcMethod::Count
            && !c.negate
            && c.conds.is_empty()
            && source.object != t.object
            && self.normal_table_of_an_app(source);
        measured.then_some(source.object)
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
