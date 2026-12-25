//! A ModifyAll or DeleteAll that goes row by row reads the rows first, so without Read it raises the Read denial, whatever
//! the session may write. Entry points: `Session::bulk_by_row_read_check`, `Session::bulk_goes_by_row`.
//!
//! Corpus master, tests/al-language/permissions/testpermissions/InherentLowerCaseRowByRow.al ("LT IX Row By Row", 252 cells):
//! grants none, R, r, MD, md and RMD, on three matching rows, no matching row and an empty table.
use crate::Session;
use crate::permission_bulk_no_match::RecordCaller;
use crate::permissions::permission_probed::grant::Calc;
use crate::permissions::{Access, Op, Verdict};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_builtins::record_op::RecordOp;
use al_builtins::value::Value;

/// The RunTrigger argument of a ModifyAll or DeleteAll.
pub(crate) fn bulk_run_trigger(method: RecordOp, args: &[Value]) -> bool {
    (method != RecordOp::ModifyAll || args.len() > 2) && matches!(args.last(), Some(Value::Boolean(true)))
}

impl Session {
    /// The Read denial of bulk write `method` where it goes row by row over a table with rows. `Ok`: the write decision
    /// answers. Over an empty table BC raises nothing.
    pub(crate) fn bulk_by_row_read_check(
        &mut self,
        method: RecordOp,
        rec: &crate::records::Rec,
        args: &[Value],
        write: Access,
        caller: RecordCaller,
    ) -> Result<(), Signal> {
        if !matches!(method, RecordOp::ModifyAll | RecordOp::DeleteAll) || !caller.al() || write.id >= 2_000_000_000 {
            return Ok(());
        }
        let read = Access { op: Op::Read, ..write };
        let table = rec.borrow().table as usize;
        // Asked before the database trigger setup: a session that may read runs no setup code here.
        let Verdict::Deny { indirect, by } = self.permission_verdict(read, Some(table), Calc::No) else {
            return Ok(());
        };
        if self.permission_row_count(rec, &[])? == 0 {
            return Ok(());
        }
        match self.bulk_goes_by_row(rec, method, bulk_run_trigger(method, args)) {
            Ok(true) => {}
            // A setup the runner cannot run says nothing about the route: the write decision answers, as before.
            Ok(false) | Err(Signal::Unsupported(..)) => return Ok(()),
            Err(e) => return Err(e),
        }
        // In a TryFunction whose result is used the write error comes before the permission check (corpus PR 2487).
        self.gate_used_try_write(&method.name().to_ascii_uppercase())?;
        assume(Assumption::InherentPermissionsLowerCaseLetters);
        if let Some(close) = self.extension_page_denial(read, by) {
            return Err(close);
        }
        let word = if indirect { "IndirectRead" } else { "Read" };
        let denied = Err(self.denial_error(read, word, "Read", by));
        self.in_other_company(rec, read, indirect, denied)
    }

    /// Whether bulk write `method` goes row by row: a subscriber of the table's events (also an unbound manual one), the
    /// table's trigger with RunTrigger, or database events on for the table.
    pub(crate) fn bulk_goes_by_row(
        &mut self,
        rec: &crate::records::Rec,
        method: RecordOp,
        run_trigger: bool,
    ) -> Result<bool, Signal> {
        use crate::globaltriggers::GlobalOp;
        let t = self.table(rec)?;
        let (events, trigger, op) = match method {
            RecordOp::ModifyAll => (
                ["onbeforemodifyevent", "onaftermodifyevent"],
                "OnModify",
                GlobalOp::Modify,
            ),
            _ => (
                ["onbeforedeleteevent", "onafterdeleteevent"],
                "OnDelete",
                GlobalOp::Delete,
            ),
        };
        let subscribed = |e: &&str| self.engine.events.is_subscribed(t.object as usize, e);
        if events.iter().any(|e| subscribed(&e)) || (run_trigger && self.table_trigger(&t, trigger).is_some()) {
            return Ok(true);
        }
        self.global_enabled(&t, op)
    }
}
