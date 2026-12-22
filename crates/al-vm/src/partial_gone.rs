//! Partial records whose row another variable deleted or replaced: the errors BC raises when it loads the missing fields
//! (corpus:"LT PG Jit Load Gone", al-runner issue 6924).

use crate::Session;
use crate::hostvalues::SYSTEM_CREATED_AT;
use crate::records::Rec;
use crate::transactions::al_error_code;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_builtins::value::{FieldSet, Value};
use al_data::{Store, TableDef};

const FIRST_SYSTEM_FIELD: u32 = 2_000_000_000;
const SYSTEM_ID: u32 = 2_000_000_000;

/// The table, the buffer's fields and the loaded set of a partial record.
type GonePartial = (std::sync::Arc<TableDef>, Vec<Value>, FieldSet);

impl Session {
    /// The row under `pk` that a later load of a partial record reads: the row of the company the record has at that moment, also when
    /// ChangeCompany came after the fetch (corpus PR 2461, LateLoadOtherCompany.al, L1 to L12 and G1 to G4).
    pub(crate) fn late_load_row(
        &mut self,
        rec: &Rec,
        t: &TableDef,
        pk: &[Value],
    ) -> Result<Option<al_data::Row>, Signal> {
        let cx = self.cx_for(rec, t)?;
        let session = self.cx.clone();
        self.note_row_code_read();
        let store = self.store_for(rec)?;
        let row_in = |cx| (store.get(cx, t, pk)).map_err(|e| Signal::unsupported(format!("{e}")));
        let row = row_in(&cx)?;
        // The test rests on the company of the load only where the session company gives another answer.
        if t.per_company
            && cx.company != session.company
            && !crate::companies::same_row(row.as_deref(), row_in(&session)?.as_deref())
        {
            assume(Assumption::LateLoadRecordCompany);
        }
        Ok(row)
    }

    /// A read of field `p` that is not loaded, whose row was deleted and inserted again under the same key: the row has another
    /// SystemId, so BC raises InconsistentRead instead of loading it (P170JitLoadGone.al:1006-1020
    /// PG_RowDeletedAndInsertedAgainWithSameKey). A row of another company with the same SystemId that was created at another time
    /// raises it for SystemCreatedAt (corpus PR 2461, L13); in the session company that is not measured. `None` when these are the
    /// same or a side has none.
    pub(crate) fn jit_inconsistent_read(
        &self,
        rec: &Rec,
        t: &TableDef,
        fields: &[Value],
        stored: &[Value],
        p: usize,
    ) -> Result<Option<Signal>, Signal> {
        let differs = |id: u32| {
            let at = t.fields.iter().position(|f| f.id == id);
            at.is_some_and(|at| !fields[at].identical(&stored[at]))
        };
        let changed = if differs(SYSTEM_ID) {
            "$systemId"
        } else if differs(SYSTEM_CREATED_AT) && self.cx_for(rec, t)?.company != self.cx.company {
            "SystemCreatedAt"
        } else {
            return Ok(None);
        };
        let key = self.identification(t, fields)?;
        Ok(Some(al_error_code(
            &format!(
                "The field '{changed}' on table '{}' has changed in the database between initial and JIT load. The fields causing the JIT load are: '{}'.\\\\The error may be transient if multiple users are editing the same record or permanent if the same user edits the record while keeping an old record.\\\\Identification values: '{key}'\\    ",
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
                Some(b) if r.load.partial && !b.cleared && !b.init && !matches!(b.have, FieldSet::All) => {
                    (b.have.clone(), b.row.clone())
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
        let stored = self.late_load_row(rec, &t, &pk)?;
        Ok(stored.is_none().then_some((t, fields.into_vec(), have)))
    }

    /// A Validate of a field that is not loaded, on a partial record whose row is gone: the JIT error naming that field
    /// (P170JitLoadGone.al:618-632 PG_Validate_FieldWithoutTrigger). While the row exists nothing happens here.
    pub(crate) fn validate_jit_gone(&mut self, rec: &Rec, pos: usize) -> Result<(), Signal> {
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
        let Some((t, fields, have)) = self.gone_partial(rec)? else {
            return Ok(());
        };
        let mut missing: Vec<usize> = (0..t.fields.len())
            .filter(|&p| t.fields[p].stored && t.fields[p].id < FIRST_SYSTEM_FIELD && !have.contains(p))
            .collect();
        // In another company BC leaves the Blob out of the list (corpus PR 2461, G4); in the session company that is not measured.
        let blob = |p: &usize| matches!(fields[*p], Value::Blob(_));
        if self.cx_for(rec, &t)?.company != self.cx.company {
            missing.retain(|p| !blob(p));
        } else if missing.iter().any(blob) {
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
