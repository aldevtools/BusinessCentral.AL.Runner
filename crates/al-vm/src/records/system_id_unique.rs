//! The SystemId of an Insert: whether another row holds it, and the error when one does (moved out of `records.rs`).

use super::*;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// Whether another row of the record's table holds the SystemId in its buffer. In a CRM table that is no error (SystemIdInsertKeptTwice
    /// and SystemIdInsertKeptEmptyTwice of CrmRecordRefOpen.al).
    pub(super) fn system_id_taken(&mut self, rec: &Rec, t: &TableDef) -> Result<bool, Signal> {
        let Some(i) = t.fields.iter().position(|f| f.id == 2_000_000_000) else {
            return Ok(false);
        };
        let id = rec.borrow().fields[i].clone();
        let crm = self.crm_rows_without_system_id(rec);
        if crm && matches!(id, Value::Guid(g) if g == [0; 16]) {
            return Ok(false);
        }
        let filters = [FieldFilter {
            equal_ends: None,
            lang: al_builtins::filter::filter_language(),
            field: i,
            expr: FilterExpr::Eq(id),
            group: 0,
        }];
        let cx = self.cx_for(rec, t)?;
        let held = (self.store_for(rec)?.exists(&cx, t, &filters)).map_err(|e| Signal::unsupported(format!("{e}")))?;
        if held && crm {
            assume(Assumption::CrmOpenAndRecordReads);
        }
        Ok(held && !crm)
    }

    /// Refuses a SystemId another row already holds, for the SystemId an Insert keeps (`InsertWithSystemId`) and for the one
    /// its triggers and subscribers put into the record. The wording after the pinned fragments is docs/probes-needed.md
    /// (record/TestRecordSystemId.al:86-168, TestAutoIncrementEdges.al:282).
    ///
    /// Two cases answer nothing (assumption `insert-key-error-before-system-id`):
    /// - A row with the record's primary key exists: the Insert reports the primary key, at its write.
    /// - The record is temporary: a temporary table has no unique index on the SystemId.
    pub(super) fn check_system_id_unique(&mut self, rec: &Rec, t: &TableDef) -> Result<(), Signal> {
        let Some(i) = t.fields.iter().position(|f| f.id == 2_000_000_000) else {
            return Ok(());
        };
        if !self.system_id_taken(rec, t)? {
            return Ok(());
        }
        let pk = Self::sql_key(rec, t, &rec.borrow().fields);
        let cx = self.cx_for(rec, t)?;
        let at_key = (self.store_for(rec)?.get(&cx, t, &pk)).map_err(|e| Signal::unsupported(format!("{e}")))?;
        if rec.borrow().temporary || at_key.is_some() {
            assume(Assumption::InsertKeyErrorBeforeSystemId);
            return Ok(());
        }
        let id = rec.borrow().fields[i].clone();
        let shown = al_builtins::format::try_format(&id, 0, 0, self).map_err(Signal::unsupported)?;
        Err(Signal::Error(Box::new(AlError {
            // corpus:"Probe System Field Stamps"/SystemId_Duplicate_And_ModifyAll_Texts (SystemId_Duplicate_And_ModifyAll_Texts;
            // the caption of the field is "System ID").
            message: format!(
                "There is already a record in table {} that has the same values in a unique index for the following fields: System ID='{}'",
                self.caption(t),
                shown
            ),
            code: "DB:RecordExists".into(),
            call_stack: String::new(),
            ..Default::default()
        })))
    }
}
