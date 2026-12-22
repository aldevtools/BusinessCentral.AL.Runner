//! The SystemId of an Insert: whether another row holds it, and the error when one does (moved out of `records.rs`).

use super::*;

impl Session {
    /// Whether another row of the record's table holds the SystemId in its buffer.
    pub(super) fn system_id_taken(&mut self, rec: &Rec, t: &TableDef) -> Result<bool, Signal> {
        let Some(i) = t.fields.iter().position(|f| f.id == 2_000_000_000) else {
            return Ok(false);
        };
        let id = rec.borrow().fields[i].clone();
        let filters = [FieldFilter {
            typed_equal_ends: false,
            lang: al_builtins::filter::filter_language(),
            field: i,
            expr: FilterExpr::Eq(id),
            group: 0,
        }];
        let cx = self.cx_for(rec, t)?;
        self.store_for(rec)?
            .exists(&cx, t, &filters)
            .map_err(|e| Signal::unsupported(format!("{e}")))
    }

    /// Refuses an explicit SystemId another row already holds. The wording after the pinned
    /// fragments is docs/probes-needed.md (record/TestRecordSystemId.al:86-168, TestAutoIncrementEdges.al:282).
    ///
    /// `key_first`: the row versions a served nested statement stored at the record's primary key
    /// (`Session::key_first_versions`). A SystemId that the table's triggers put into the record (the cells of assumption
    /// `insert-key-error-before-system-id`) answers nothing when the row with the record's primary key still has one of them, the
    /// Insert then raises the key's error. A row another write put there and an `InsertWithSystemId` Insert keep main's answer,
    /// the SystemId's error (not measured).
    pub(super) fn check_system_id_unique(&mut self, rec: &Rec, t: &TableDef, key_first: &[i64]) -> Result<(), Signal> {
        let Some(i) = t.fields.iter().position(|f| f.id == 2_000_000_000) else {
            return Ok(());
        };
        if !self.system_id_taken(rec, t)? {
            return Ok(());
        }
        // A row with the record's primary key exists as well: the Insert reports the primary key, at its write (assumption
        // `insert-key-error-before-system-id`: cells `EI_R1V_ModOther`, `EI_R1V_RenOther`, `EI_R1V_InsOther_NoTrig`).
        if let (false, Some(v)) = (
            key_first.is_empty(),
            t.fields.iter().position(|f| f.id == 2_000_000_005),
        ) {
            let pk = Self::sql_key(rec, t, &rec.borrow().fields);
            let cx = self.cx_for(rec, t)?;
            let at_key = (self.store_for(rec)?.get(&cx, t, &pk)).map_err(|e| Signal::unsupported(format!("{e}")))?;
            if at_key.is_some_and(|row| matches!(row[v], Value::BigInteger(now) if key_first.contains(&now))) {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::InsertKeyErrorBeforeSystemId);
                return Ok(());
            }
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
