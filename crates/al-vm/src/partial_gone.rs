//! Partial records whose row another variable deleted or replaced: the errors BC raises when it loads the missing fields
//! (corpus:"LT PG Jit Load Gone", al-runner issue 6924).

use crate::Session;
use crate::records::Rec;
use crate::transactions::al_error_code;
use al_builtins::native::Signal;
use al_builtins::value::{FieldSet, Value};
use al_data::{Store, TableDef};

pub(crate) const FIRST_SYSTEM_FIELD: u32 = 2_000_000_000;
const SYSTEM_ID: u32 = 2_000_000_000;

/// The table, the buffer's fields and the loaded set of a partial record.
type GonePartial = (std::sync::Arc<TableDef>, Vec<Value>, FieldSet);

impl Session {
    /// A read of field `p` that is not loaded, when the stored row no longer holds a value the record fetched: BC raises
    /// InconsistentRead instead of loading it, and names the field. `held` is the record's fields now, `fetched` the row
    /// as it was fetched (under a key assigned since, the row read is still the fetched one), `have` the loaded fields.
    /// - Its SystemId: the row was deleted and inserted again under the same key (P170JitLoadGone.al:1006-1020
    ///   PG_RowDeletedAndInsertedAgainWithSameKey). A SystemId assigned in the buffer is not compared: the read gives
    ///   the row's value with no error (al-runner PR 11106 review round 2, cells `C_S22`, `C_S42`, corpus PR 2478), as
    ///   after an `Insert` under a new key gave the buffer a new one (review round 1, cells `C_S1I_*`).
    /// - A loaded field the record still holds as fetched, changed through another variable (P81LoadFields.al:1316
    ///   Y64_ModifyAll_PartialRecord_LoadedField: `Name`, loaded, changed by a `ModifyAll`; the read of `Qty` names
    ///   `Name`). A change of a field that is not loaded raises nothing at the read (PR 11106 cell `C_S10`).
    ///
    /// `None` when every compared value is the same.
    pub(crate) fn jit_inconsistent_read(
        &self,
        t: &TableDef,
        (held, fetched, have): (&[Value], &[Value], &FieldSet),
        stored: &[Value],
        p: usize,
    ) -> Result<Option<Signal>, Signal> {
        let changed = |q: usize| match (fetched.get(q), stored.get(q)) {
            (Some(Value::Blob(_)), _) | (_, Some(Value::Blob(_))) => false,
            (Some(a), Some(b)) => !a.identical(b),
            _ => false,
        };
        let system_id = (t.fields.iter().position(|f| f.id == SYSTEM_ID)).filter(|&q| {
            matches!(
                (fetched.get(q), stored.get(q)),
                (Some(Value::Guid(_)), Some(Value::Guid(_)))
            ) && changed(q)
        });
        let loaded = || {
            (0..t.fields.len()).find(|&q| {
                let f = &t.fields[q];
                f.stored
                    && f.id < FIRST_SYSTEM_FIELD
                    && have.contains(q)
                    && held.get(q).zip(fetched.get(q)).is_some_and(|(h, f)| h.identical(f))
                    && changed(q)
            })
        };
        let buffer_only = t
            .fields
            .iter()
            .zip(held)
            .zip(stored)
            .any(|((f, h), s)| f.id == SYSTEM_ID && matches!((h, s), (Value::Guid(a), Value::Guid(b)) if a != b));
        if system_id.is_none() && buffer_only {
            // The buffer's SystemId differs and the fetched one does not: no error for it (`xrec-insert-delete-call`).
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::XRecInsertDeleteCall);
        }
        let Some(q) = system_id.or_else(loaded) else {
            return Ok(None);
        };
        let name = if t.fields[q].id == SYSTEM_ID {
            "$systemId"
        } else {
            t.fields[q].name.as_str()
        };
        let key = self.identification(t, held)?;
        Ok(Some(al_error_code(
            &format!(
                "The field '{name}' on table '{}' has changed in the database between initial and JIT load. The fields causing the JIT load are: '{}'.\\\\The error may be transient if multiple users are editing the same record or permanent if the same user edits the record while keeping an old record.\\\\Identification values: '{key}'\\    ",
                self.caption(t),
                t.fields[p].name
            ),
            "InconsistentRead",
        )))
    }

    /// The table, the buffer's fields and the loaded set of a partial record that holds a row another variable removed; `None` when
    /// the record is not partial, does not hold the row's key, or the row exists.
    fn gone_partial(&mut self, rec: &Rec) -> Result<Option<GonePartial>, Signal> {
        let (have, held) = {
            let r = rec.borrow();
            match &r.load.buffer {
                Some(b)
                    if *r.load.partial.noted() && !b.cleared && !b.init && !matches!(b.have.noted(), FieldSet::All) =>
                {
                    (b.have.noted().clone(), b.row.clone())
                }
                _ => return Ok(None),
            }
        };
        let t = self.table(rec)?;
        let fields = rec.borrow().fields.clone();
        if held.as_deref() != Some(crate::partial::row_id(&t, &fields).as_str()) {
            return Ok(None);
        }
        let pk = Self::sql_key(rec, &t, &fields);
        let cx = self.cx.clone();
        self.note_row_code_read();
        let stored = self
            .store_for(rec)?
            .get(&cx, &t, &pk)
            .map_err(|e| Signal::unsupported(format!("{e}")))?;
        Ok(stored.is_none().then_some((t, fields.into_vec(), have)))
    }

    /// A Validate of a field that is not loaded, on a partial record whose row is gone: the JIT error naming that field
    /// (P170JitLoadGone.al:618-632 PG_Validate_FieldWithoutTrigger). While the row exists nothing happens here.
    pub(crate) fn validate_jit_gone(&mut self, rec: &Rec, pos: usize) -> Result<(), Signal> {
        self.note_gone_without(rec, Some(pos))?;
        let Some((t, fields, have)) = self.gone_partial(rec)? else {
            return Ok(());
        };
        let f = &t.fields[pos];
        if !f.stored || f.id >= FIRST_SYSTEM_FIELD || have.contains(pos) || matches!(fields[pos], Value::Blob(_)) {
            return Ok(());
        }
        Err(self.jit_row_gone(&t, &fields, &[pos]).unwrap_or_else(|e| e))
    }

    /// A Rename of a partial record whose row is gone: BC loads every unloaded field first and raises the JIT error naming them all,
    /// in field order (P170JitLoadGone.al:653-666 PG_Rename_AfterGone). Nothing happens while the row exists (that load is not
    /// pinned here) or when the buffer does not hold the row's key.
    pub(crate) fn rename_jit_gone(&mut self, rec: &Rec) -> Result<(), Signal> {
        self.note_gone_without(rec, None)?;
        let Some((t, fields, have)) = self.gone_partial(rec)? else {
            return Ok(());
        };
        let missing: Vec<usize> = (0..t.fields.len())
            .filter(|&p| t.fields[p].stored && t.fields[p].id < FIRST_SYSTEM_FIELD && !have.contains(p))
            .collect();
        if missing.iter().any(|&p| matches!(fields[p], Value::Blob(_))) {
            return Err(Signal::Unsupported(
                "a Rename of a partial record whose row is gone, with a Blob field not loaded (not pinned)".into(),
            ));
        }
        if missing.is_empty() {
            return Ok(());
        }
        Err(self.jit_row_gone(&t, &fields, &missing).unwrap_or_else(|e| e))
    }
}
