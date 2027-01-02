//! The writes of a table whose `GetGlobalTableTriggerMask` answered 4, Delete alone ([`GlobalSetup::delete_mask`]).
//!
//! corpus:"DRO Probe" (Seed, AllRowCode_PrimaryKey_Order, AllRowCode_SingleDelete_Control and AllRowCode_OtherForms_Order)
//! measures the mask for these writes, on a normal table of an app, with a setup that turns `OnDatabaseDelete` alone on:
//! - `DeleteAll` of a Record or RecordRef over one or more rows, and the Seed's `RecordRef.DeleteAll(false)` without a
//!   filter, also over an empty table;
//! - the statement `Record.Delete` of a row the record read in full and holds as it is stored, in a table without a Blob
//!   field;
//! - the statement `RecordRef.Insert(false)` of a key that is not stored.
//!
//! Every other write is refused: at its start when the setup is known, else where it asks the setup, before the setup
//! subscribers run. Every other ask of the setup of such a table is refused too. Entry point:
//! `Session::in_measured_delete_mask_write`.

use crate::Session;
use crate::globaltriggers::GlobalSetup;
use crate::records::Rec;
use al_builtins::library_kind::LibraryKind;
use al_builtins::native::Signal;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RtType, Value};
use al_data::TableDef;

/// A record method that writes a database table, while it runs (`EventState::database_writes`).
#[derive(Clone)]
pub(crate) struct DatabaseWrite {
    /// The table object.
    table: usize,
    /// The number of `Session::frames` when it began: code that the write runs is above it.
    depth: usize,
    method: RecordOp,
    rec: Rec,
    /// The first two arguments: RunTrigger and, for an Insert, InsertWithSystemId.
    options: [bool; 2],
    /// Its return value is not used.
    statement: bool,
    /// AL code called it on a Record variable, not through a RecordRef.
    of_record: bool,
    through_recordref: bool,
    /// A TryFunction runs.
    in_try: bool,
}

impl DatabaseWrite {
    /// The record is in the session's company, and ChangeCompany was never called on it.
    fn in_own_company(&self) -> bool {
        let r = self.rec.borrow();
        r.company.is_none() && !r.change_company_called
    }
}

impl Session {
    pub(crate) fn unmeasured_delete_mask(t: &TableDef) -> Signal {
        Signal::unsupported(format!(
            "Global Triggers: table trigger mask 4 for {} (pinned only for a normal table of an app with OnDatabaseDelete as the one database event on, for DeleteAll over rows, Record.Delete of a stored row and RecordRef.Insert(false) of a new key in the session's company)",
            t.name
        ))
    }

    /// Runs the record method `method` of `rec` on `t` as the write that asks for the setup of its table. A write that is
    /// not measured under a mask 4 answered earlier is refused before any of its row code runs: an error of that code
    /// would hide the refusal from an `asserterror`.
    pub(crate) fn as_database_write<R>(
        &mut self,
        method: RecordOp,
        t: &TableDef,
        rec: &Rec,
        args: &mut [Value],
        run: impl FnOnce(&mut Session, &mut [Value]) -> Result<R, Signal>,
    ) -> Result<R, Signal> {
        if !self.engine.events.has_global_triggers || !method.writes() || rec.borrow().temporary {
            return run(self, args);
        }
        let on = |i: usize| {
            args.get(i)
                .is_some_and(|v| !matches!(al_builtins::ops::truthy(v), Ok(false)))
        };
        let write = DatabaseWrite {
            table: t.object as usize,
            depth: self.frames.len(),
            method,
            rec: rec.clone(),
            options: [on(0), on(1)],
            statement: !self.ret_used,
            of_record: self.is_al_record_call(method, rec),
            through_recordref: self.through_recordref,
            in_try: self.tx.try_depth > 0,
        };
        self.events.database_writes.push(write);
        let done = self
            .refuse_unmeasured_under_known_mask(t)
            .and_then(|()| run(self, args));
        self.events.database_writes.pop();
        done
    }

    fn refuse_unmeasured_under_known_mask(&mut self, t: &TableDef) -> Result<(), Signal> {
        let known = self.events.global_setups.get(&(t.object as usize));
        if known.is_some_and(|s| s.delete_mask) && !self.delete_mask_write_measured(t)? {
            return Err(Self::unmeasured_delete_mask(t));
        }
        Ok(())
    }

    /// The subscribers answered the mask 4 for `t`: refuses the ask unless a measured write of `t` makes it. While the setup
    /// subscribers run, the table counts as one under the mask, so a write of theirs to it is refused.
    pub(crate) fn delete_mask_answered(&mut self, t: &TableDef, setup: &GlobalSetup) -> Result<(), Signal> {
        if !self.normal_table_of_an_app(t) || !self.delete_mask_write_measured(t)? {
            return Err(Self::unmeasured_delete_mask(t));
        }
        self.events.global_setups.insert(t.object as usize, setup.clone());
        Ok(())
    }

    /// Whether the platform's own code of a write of `t` runs, not AL code that the write called. Under the mask 4 that write
    /// is a measured one: every other one was refused ([`Self::as_database_write`], [`Self::delete_mask_answered`]).
    pub(crate) fn in_measured_delete_mask_write(&self, t: &TableDef) -> bool {
        (self.events.database_writes.last())
            .is_some_and(|w| w.table == t.object as usize && w.depth == self.frames.len())
    }

    /// Whether the innermost running record write is one of table object `table`, in the session's company.
    pub(crate) fn write_in_own_company_runs(&self, table: usize) -> bool {
        (self.events.database_writes.last()).is_some_and(|w| w.table == table && w.in_own_company())
    }

    /// Whether the running write of `t` is one of the module header. No row code there writes its own table.
    fn delete_mask_write_measured(&mut self, t: &TableDef) -> Result<bool, Signal> {
        if !self.in_measured_delete_mask_write(t) {
            return Ok(false);
        }
        let Some((write, outer)) = self.events.database_writes.split_last() else {
            return Ok(false);
        };
        let nested = outer.iter().any(|w| w.table == write.table);
        if nested || !write.in_own_company() || write.in_try {
            return Ok(false);
        }
        let write = write.clone();
        match write.method {
            RecordOp::DeleteAll => self.delete_all_measured(&write),
            RecordOp::Delete => Ok(write.of_record && write.statement && self.holds_the_stored_row(t, &write.rec)?),
            RecordOp::Insert => Ok(write.through_recordref
                && !write.of_record
                && write.statement
                && write.options == [false; 2]
                && !self.listened(t, "onbeforeinsertevent", None)?
                && !self.listened(t, "onafterinsertevent", None)?
                && !self.insert_key_is_stored(t, &write.rec)?),
            _ => Ok(false),
        }
    }

    fn delete_all_measured(&mut self, write: &DatabaseWrite) -> Result<bool, Signal> {
        if write.rec.borrow().marked_only {
            return Ok(false);
        }
        let (filters, flow_field_filters) = self.split_filters(&write.rec)?;
        if !flow_field_filters.is_empty() {
            return Ok(false);
        }
        let of_the_seed = filters.is_empty() && write.through_recordref && !write.of_record && !write.options[0];
        Ok(of_the_seed || self.permission_row_count(&write.rec, &filters)? > 0)
    }

    /// Whether `rec` was read in full and holds the row of its key as it is stored: every stored field, the row version
    /// among them. Never for a table with a stored Blob field: whether its buffer is the stored content is not judged.
    fn holds_the_stored_row(&mut self, t: &TableDef, rec: &Rec) -> Result<bool, Signal> {
        let blob = t
            .fields
            .iter()
            .any(|f| f.stored && f.ty == RtType::Library(LibraryKind::Blob));
        if blob || rec.borrow().load.partial || !t.fields.iter().any(|f| f.id == 2_000_000_005) {
            return Ok(false);
        }
        let cx = self.cx_for(rec, t)?;
        let pk = Self::sql_key(rec, t, &rec.borrow().fields);
        let stored = al_data::Store::get(&*self.store_for(rec)?, &cx, t, &pk)
            .map_err(|e| Signal::unsupported(format!("store error {e}")))?;
        let Some(row) = stored else {
            return Ok(false);
        };
        let held = rec.borrow();
        Ok((0..t.fields.len())
            .filter(|&i| t.fields[i].stored)
            .all(|i| held.fields[i].identical(&row[i])))
    }

    /// Whether a row holds the primary key of `rec` or its values of a unique key.
    fn insert_key_is_stored(&mut self, t: &TableDef, rec: &Rec) -> Result<bool, Signal> {
        let row = rec.borrow().fields.clone();
        Ok(self.row_exists(rec)? || self.unique_violation(rec, t, &row, None)?.is_some())
    }
}
