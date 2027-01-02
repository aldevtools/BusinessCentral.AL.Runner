//! The range of a Decimal field when its record is written to the database: a record can hold a value past it (CalcSums,
//! CalcFields, a record assignment), and `Insert`, `Modify` and `Rename` raise (assumption `stored-decimal-range`; the cells are
//! `DecimalFieldStoredWrites.al` of corpus PR 2896 and `DecimalStoredRangeShapes.al` of corpus PR 3342). The value rule and the error
//! are al-builtins `ops/decimal_overflow/field_range.rs`'s (`stored_range_error`); the insert queue that keeps the error of a
//! statement-form Insert is `insert_buffer.rs`'s (`DeferredKind::DecimalRange`).
//!
//! Entries: `insert_decimal_range` and `rename_decimal_range` (from `op_inner.rs`), `modify_decimal_range` (from
//! `stale_own_modify.rs` `finish_modify_database_checks`), `raise_deferred_at` (from `op_inner.rs`, before every record method that
//! reads or writes the table).

use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{AlError, Signal, unsupported};
use al_builtins::ops;
use al_builtins::record_op::RecordOp;
use al_builtins::value::Value;
use al_data::{Store, TableDef};

use super::DeferredKind;
use super::Rec;
use super::ext_trigger_xrec::ExtXrecMiss;
use super::insert_delete_xrec::CallXRec;
use super::sql_range::{ModifyCaller, Write};
use crate::Session;
use crate::globaltriggers::GlobalOp;
use crate::state::ImmediateErrors;

impl Session {
    /// Whether code that runs now is code whose writes of a Decimal past the range are measured: not the one of a page background
    /// task's worker, and not the one of a row the page client saves, whose errors come at once. There main's result stays.
    pub(crate) fn stored_decimals_checked(&self) -> bool {
        self.pages.bg_worker.is_none() && matches!(self.tx.immediate_errors, ImmediateErrors::No)
    }

    /// The range error of the first stored Decimal field of `rec` past its range, in the order of declaration (cells `two fields
    /// *`), when its table is a database table. A CRM table and a write under the page client, whose errors come at once, are not
    /// measured, and neither is a write of the platform itself (the callers ask): main's write stays.
    fn stored_decimal_error(&self, t: &TableDef, rec: &Rec) -> Option<AlError> {
        let r = rec.borrow();
        if r.temporary || r.crm || !self.stored_decimals_checked() {
            return None;
        }
        t.fields.iter().zip(r.fields.iter()).find_map(|(f, v)| match v {
            Value::Decimal(d) if f.stored && ops::past_field_range(d) => {
                ops::stored_range_error(d, self.global_language())
            }
            _ => None,
        })
    }

    /// Whether the range error of an Insert into `t` is deferred.
    fn range_error_deferred(&self, t: &TableDef) -> bool {
        (self.tx.open.deferred_insert.of(t.object)).is_some_and(|d| d.kind == DeferredKind::DecimalRange)
    }

    /// The Insert of `rec` after its triggers: with a value past the range it raises at once, or its error waits in the insert
    /// queue, the After trigger and event run (cells `log insert`, `insert after event *`), and the answer is given here. The check
    /// comes before the one of a taken key (`insert taken key`).
    pub(super) fn insert_decimal_range(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        run: bool,
        call: Result<&CallXRec, &ExtXrecMiss>,
    ) -> Result<Option<Value>, Signal> {
        // An Insert with its result used is not queued: it sends the rows that wait, and with them their range error (cell `next
        // insert used`).
        let waits = self.range_error_deferred(t);
        if waits && self.ret_used {
            self.raise_deferred_insert_of(t, rec)?;
        }
        let of_al = (self.operation_on(rec)).is_some_and(|(facts, _)| facts.of_al || facts.of_recordref);
        if !of_al {
            return Ok(None);
        }
        let Some(e) = self.stored_decimal_error(t, rec) else {
            return Ok(None);
        };
        if self.ret_used && self.tx.open.deferred_insert.of(t.object).is_some() {
            return unsupported(format!(
                "an Insert into {} of a Decimal past its range with its result used, while another error of an Insert into it is deferred: which of the two comes out is not measured",
                t.name
            ));
        }
        if self.ret_used || !self.insert_is_queued(rec) {
            return Err(Signal::Error(Box::new(e)));
        }
        self.defer_insert(rec, t.object, e, DeferredKind::DecimalRange);
        if run {
            self.run_insert_delete_ext_trigger(t, "OnAfterInsert", rec, call)?;
        }
        self.table_event(t, "onafterinsertevent", rec, None, run, None)?;
        Ok(Some(Value::Boolean(true)))
    }

    /// The Modify of `rec` after its triggers and the database trigger, before the errors of a missing and of a changed row
    /// (cells `database modify`, `modify no row`, `modify stale`).
    pub(crate) fn modify_decimal_range(&self, t: &TableDef, rec: &Rec) -> Result<(), Signal> {
        match self.stored_decimal_error(t, rec) {
            Some(e) => Err(Signal::Error(Box::new(e))),
            None => Ok(()),
        }
    }

    /// Whether the Modify of AL code that failed its checks against the stored row goes on to its code and is checked again after it:
    /// BC runs the Before event and the trigger before the errors of the range and of a changed row. Measured for a buffer that read
    /// a committed row by Get, in a table with a stored Decimal field, a trigger and subscribers (cells `stale committed code *`).
    /// Anything else (a buffer of its own write or of a Find, a table extension's or a database trigger) gives main's error before the
    /// code, and is refused when the record holds a value past the range.
    pub(super) fn changed_row_after_hooks(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        caller: ModifyCaller,
    ) -> Result<bool, Signal> {
        if !caller.is_al_statement() || !self.stored_decimals_checked() || !self.modify_hooks(t)? {
            return Ok(false);
        }
        let decimal = |f: &al_data::FieldDef| {
            f.stored && f.id < 2_000_000_000 && matches!(f.ty, al_builtins::value::RtType::Decimal)
        };
        let version = t
            .fields
            .iter()
            .position(|f| f.id == 2_000_000_005)
            .map(|i| rec.borrow().fields[i].clone());
        let read_by_get = (rec.borrow().row_origin).is_some_and(|o| {
            matches!(version, Some(Value::BigInteger(v)) if v == o.version)
                && !o.own_write
                && !o.from_find
                && !o.lock_only
        });
        let other_code = ["OnBeforeModify", "OnModify", "OnAfterModify"]
            .iter()
            .any(|n| !self.ext_triggers(t, n).is_empty())
            || self.global_enabled(t, GlobalOp::Modify)?;
        if t.fields.iter().any(decimal) && read_by_get && !other_code {
            assume(Assumption::StoredDecimalRange);
            return Ok(true);
        }
        if self.stored_decimal_error(t, rec).is_some() {
            return unsupported(format!(
                "a Modify of a changed {} row through a record that holds a Decimal past its range, with code around it that is not measured",
                t.name
            ));
        }
        Ok(false)
    }

    /// The checks of a Modify against the stored row (`modify_version_checks`), for a Modify of `caller`: the range error comes before
    /// the one of a changed row. The value is the one the code left that ran before the check.
    pub(super) fn modify_checks_of_caller(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        cx: &al_data::AccessContext,
        (pk, stored): (&[Value], Option<&[Value]>),
        run: bool,
        caller: ModifyCaller,
    ) -> Result<Option<Value>, Signal> {
        let checked = self.modify_version_checks(t, rec, cx, pk, run, stored);
        self.range_before_changed_row(t, rec, checked, caller.is_al_statement())
    }

    /// The error `checked` of a changed row, for a write of AL code (`of_al`) whose record holds a value past the range: BC raises the
    /// range error (cells `stale committed *`).
    pub(super) fn range_before_changed_row<T>(
        &self,
        t: &TableDef,
        rec: &Rec,
        checked: Result<T, Signal>,
        of_al: bool,
    ) -> Result<T, Signal> {
        if of_al && matches!(checked, Err(Signal::Error(_))) {
            self.modify_decimal_range(t, rec)?;
        }
        checked
    }

    /// The same for a Rename. Code around it is not measured there: it could change the value, and BC may or may not run it.
    pub(super) fn range_before_changed_row_of_rename(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        checked: Result<(), Signal>,
        of_al: bool,
    ) -> Result<(), Signal> {
        let range_error = of_al && checked.is_err() && self.stored_decimal_error(t, rec).is_some();
        if range_error && self.write_runs_code(t, Write::Rename, true)? {
            return unsupported(format!(
                "a Rename of a changed {} row through a record that holds a Decimal past its range, with trigger code or subscribers (not measured)",
                t.name
            ));
        }
        self.range_before_changed_row(t, rec, checked, of_al)
    }

    /// The Rename of `rec`, which held `old`: it writes every field of the row, also with its result used (cells `rename`,
    /// `rename used`). The record is as it was before the Rename.
    pub(super) fn rename_decimal_range(&self, t: &TableDef, rec: &Rec, old: &[Value]) -> Result<(), Signal> {
        let r = self.modify_decimal_range(t, rec);
        if r.is_err() {
            rec.borrow_mut().fields = old.to_vec().into();
        }
        r
    }

    /// Record method `method` of `rec` reads or writes table `t`: the error of a queued Insert comes out. A read of one stored row by
    /// its whole primary key raises nothing for a range error when BC holds the row from an earlier read (cells `next get`,
    /// `next count of a read row`), and raises when it does not (`next get unread`): refused.
    pub(super) fn raise_deferred_at(
        &mut self,
        method: RecordOp,
        t: &TableDef,
        rec: &Rec,
        args: &[Value],
    ) -> Result<(), Signal> {
        let waits = self.range_error_deferred(t);
        if waits && !rec.borrow().temporary && self.reads_one_stored_row(method, t, rec, args)? {
            return unsupported(format!(
                "a read of one row of {} by its primary key while the range error of an Insert into it is deferred: BC raises it only when it has to read the row from the database",
                t.name
            ));
        }
        self.raise_deferred_insert_of(t, rec)
    }

    /// Whether `method` reads by the whole primary key, or by its RecordId, a row the table has.
    fn reads_one_stored_row(
        &mut self,
        method: RecordOp,
        t: &TableDef,
        rec: &Rec,
        args: &[Value],
    ) -> Result<bool, Signal> {
        let key = match method {
            RecordOp::Get if matches!(args, [Value::Library(..)]) => match self.get_record_id_key(t, args) {
                std::ops::ControlFlow::Continue(Some(key)) => key,
                // A RecordId of another table or an empty one: not measured, refused as well.
                _ => return Ok(true),
            },
            RecordOp::Get if args.len() <= t.keys[0].len() => self.get_key(rec, t, args, false)?.pk,
            RecordOp::Count
            | RecordOp::IsEmpty
            | RecordOp::Find
            | RecordOp::FindFirst
            | RecordOp::FindLast
            | RecordOp::FindSet => {
                let r = rec.borrow();
                let one = |i: &usize| {
                    (r.filters.iter().find(|f| f.field == *i))
                        .and_then(|f| crate::platform::mat::single_value_of(&f.expr))
                };
                match t.keys[0].iter().map(one).collect::<Option<Vec<Value>>>() {
                    Some(key) => key,
                    None => return Ok(false),
                }
            }
            _ => return Ok(false),
        };
        let cx = self.cx_for(rec, t)?;
        let row = self.store_for(rec)?.get(&cx, t, &key);
        Ok(row.map_err(|e| Signal::unsupported(format!("{e}")))?.is_some())
    }
}
