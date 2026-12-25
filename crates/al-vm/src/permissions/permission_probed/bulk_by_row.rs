//! A ModifyAll or DeleteAll that goes row by row reads the rows first, so without Read it raises the Read denial, whatever
//! the session may write. Entry points: `Session::bulk_by_row_read_check`, `Session::bulk_goes_by_row`.
//!
//! Corpus master, tests/al-language/permissions/testpermissions/InherentLowerCaseRowByRow.al ("LT IX Row By Row", 252 cells):
//! grants none, R, r, MD, md and RMD, on three matching rows, no matching row and an empty table.
//! Table extension triggers and Media or MediaSet fields: "LT DR Route" (corpus PR 2783, open).
use crate::Session;
use crate::globaltriggers::GlobalOp;
use crate::permission_bulk_no_match::RecordCaller;
use crate::permissions::permission_probed::grant::Calc;
use crate::permissions::{Access, Op, Verdict};
use crate::records::delete_all_media::media_fields;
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
        self.denied_used_try_write(method)?;
        assume(Assumption::InherentPermissionsLowerCaseLetters);
        if let Some(close) = self.extension_page_denial(read, by) {
            return Err(close);
        }
        let word = if indirect { "IndirectRead" } else { "Read" };
        let denied = Err(self.denial_error(read, word, "Read", by));
        self.in_other_company(rec, read, indirect, denied)
    }

    /// Whether bulk write `method` goes row by row: it runs code for each row, or it is a DeleteAll of a table with a
    /// Media or MediaSet field, its own or a table extension's.
    pub(crate) fn bulk_goes_by_row(
        &mut self,
        rec: &crate::records::Rec,
        method: RecordOp,
        run_trigger: bool,
    ) -> Result<bool, Signal> {
        // Media first: such a DeleteAll runs no database trigger setup here.
        let media = method == RecordOp::DeleteAll && media_fields(&*self.table(rec)?) != (vec![], vec![]);
        Ok(media || self.bulk_runs_row_code(rec, method, run_trigger)?)
    }

    /// Whether bulk write `method` runs code for each row: a subscriber of the table's events (also an unbound manual
    /// one), database events on for the table, or with RunTrigger a trigger of the table or of a table extension for the
    /// operation.
    pub(crate) fn bulk_runs_row_code(
        &mut self,
        rec: &crate::records::Rec,
        method: RecordOp,
        run_trigger: bool,
    ) -> Result<bool, Signal> {
        let t = self.table(rec)?;
        let (events, triggers, op) = match method {
            RecordOp::ModifyAll => (
                ["onbeforemodifyevent", "onaftermodifyevent"],
                ["OnBeforeModify", "OnModify", "OnAfterModify"],
                GlobalOp::Modify,
            ),
            _ => (
                ["onbeforedeleteevent", "onafterdeleteevent"],
                ["OnBeforeDelete", "OnDelete", "OnAfterDelete"],
                GlobalOp::Delete,
            ),
        };
        let subscribed = |e: &&str| self.engine.events.is_subscribed(t.object as usize, e);
        let declared = |name: &&str| self.table_trigger(&t, name).is_some() || !self.ext_triggers(&t, name).is_empty();
        if events.iter().any(subscribed) || (run_trigger && triggers.iter().any(declared)) {
            return Ok(true);
        }
        self.global_enabled(&t, op)
    }

    /// A set-based ModifyAll or DeleteAll over no matching row is denied as one over matching rows, with or without
    /// RunTrigger, through a Record or a RecordRef, whatever the Permissions property of the code grants. The runtime's own
    /// writes are not measured.
    pub(crate) fn bulk_no_match_probed(&self, access: Access, caller: RecordCaller) -> Result<(), Signal> {
        if !caller.al() {
            return self.row_state_write_denial(access, caller, false);
        }
        assume(Assumption::InherentPermissionsLowerCaseLetters);
        Ok(())
    }

    /// In a TryFunction whose result is used the write error of `method` replaces the permission denial, and comes also
    /// where nothing is denied: over an empty table and over no matching row (corpus PR 2487).
    pub(crate) fn denied_used_try_write(&self, method: RecordOp) -> Result<(), Signal> {
        self.gate_used_try_write(&method.name().to_ascii_uppercase())
            .inspect_err(|e| {
                if matches!(e, Signal::Error(_)) {
                    assume(Assumption::InherentPermissionsLowerCaseLetters);
                }
            })
    }
}
