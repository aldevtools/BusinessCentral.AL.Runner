//! Rows the test runner writes before a test codeunit runs (ADR-066 decision 2): the "AL Test Suite" and
//! "Test Method Line" rows Microsoft's runner reads, written as `Insert(false)` writes them.

use crate::Session;
use al_builtins::native::Signal;
use al_builtins::ops;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RtType, Value};

/// What [`Session::ask_database_triggers`] found.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct TriggersAsked {
    /// The subscribers turn on a database event of the table, or the Rename bit of its global trigger mask.
    pub turns_on: bool,
    /// What the ask did with the globals of marked single instances (globaltriggers.rs `GlobalSetup::uses`).
    pub uses: crate::MarkedUses,
}

impl Session {
    /// Inserts a row of table object `table`: the fields named by id in `values` hold those values (converted to the
    /// field's type), the others their InitValue, as a record variable initialized and inserted with `Insert(false)`.
    /// The record is returned, positioned on the new row.
    pub fn insert_row(&mut self, table: usize, values: &[(u32, Value)]) -> Result<Value, Signal> {
        let rec = self.record_with(table, values)?;
        let Value::Record(r) = &rec else {
            unreachable!("a record")
        };
        self.record_op(RecordOp::Insert, r, &mut [Value::Boolean(false)])?;
        Ok(rec)
    }

    /// Deletes every row of table object `table` in the session company, as `DeleteAll(false)` on an unfiltered record.
    pub fn delete_all_rows(&mut self, table: usize) -> Result<(), Signal> {
        let rec = self.record_with(table, &[])?;
        let Value::Record(r) = &rec else {
            unreachable!("a record")
        };
        self.record_op(RecordOp::DeleteAll, r, &mut [Value::Boolean(false)])?;
        Ok(())
    }

    /// Asks the subscribers of `Global Triggers` for the setup of table object `table` now, as the first write to the
    /// table would ask them (once per session, `globaltriggers.rs`), so a write that follows asks nothing more.
    pub fn ask_database_triggers(&mut self, table: usize) -> Result<TriggersAsked, Signal> {
        if !self.engine.events.has_global_triggers {
            return Ok(TriggersAsked::default());
        }
        let rec = self.record_with(table, &[])?;
        let Value::Record(r) = &rec else {
            unreachable!("a record")
        };
        let t = self.table(r)?;
        let s = self.global_setup(&t)?;
        Ok(TriggersAsked {
            turns_on: s.insert || s.modify || s.delete || s.rename || s.global_rename,
            uses: s.uses,
        })
    }

    /// A record variable of table object `table`, initialized, with the fields named by id in `values` set (converted
    /// to the field's type). Nothing is written.
    pub fn record_with(&mut self, table: usize, values: &[(u32, Value)]) -> Result<Value, Signal> {
        let Value::Record(rec) = self.default_value(&RtType::Record(table as u32, false)) else {
            return Err(Signal::unsupported(format!("object {table} is not a table")));
        };
        let t = self.table(&rec)?;
        for (id, v) in values {
            let Some(at) = t.fields.iter().position(|f| f.id == *id) else {
                return Err(Signal::unsupported(format!("table {} has no field {id}", t.name)));
            };
            let v = ops::convert(v.clone(), &t.fields[at].ty)
                .map_err(|_| Signal::unsupported(format!("field {id} of table {}: a value of another type", t.name)))?;
            crate::platform::relation_field_no_readers::al_write(&mut rec.borrow_mut().fields, at, v);
        }
        Ok(Value::Record(rec))
    }
}
