//! A ModifyAll or DeleteAll that goes row by row reads the rows first, so without Read it raises the Read denial, whatever
//! the session may write. Entry points: `Session::bulk_by_row_read_check`, then for a denied write
//! `Session::bulk_write_denied`; both ask the route with `Session::bulk_goes_by_row`.
//!
//! Corpus master, tests/al-language/permissions/testpermissions/InherentLowerCaseRowByRow.al ("LT IX Row By Row", 252 cells):
//! grants none, R, r, MD, md and RMD, on three matching rows, no matching row and an empty table.
//! Table extension triggers and Media or MediaSet fields: "LT DR Route" (corpus PR 2783, open).
use crate::Session;
use crate::globaltriggers::GlobalOp;
use crate::permission_bulk_no_match::RecordCaller;
use crate::permissions::permission_probed::grant::Calc;
use crate::permissions::{Access, Op, Verdict, unpinned_denial};
use crate::records::Rec;
use crate::records::delete_all_media::media_fields;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_builtins::record_op::RecordOp;
use al_builtins::value::Value;
use al_data::TableDef;

/// The RunTrigger argument of a ModifyAll or DeleteAll.
pub(crate) fn bulk_run_trigger(method: RecordOp, args: &[Value]) -> bool {
    (method != RecordOp::ModifyAll || args.len() > 2) && matches!(args.last(), Some(Value::Boolean(true)))
}

/// The table events, the triggers (the `On` one second) and the database event of bulk write `method`.
fn bulk_row_code(method: RecordOp) -> ([&'static str; 2], [&'static str; 3], GlobalOp) {
    match method {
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
    }
}

impl Session {
    /// The Read denial of bulk write `method` where it goes row by row over a table with rows. `Ok`: the write decision
    /// answers. Over an empty table BC raises nothing.
    pub(crate) fn bulk_by_row_read_check(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        args: &[Value],
        write: Access,
        caller: RecordCaller,
    ) -> Result<(), Signal> {
        if !matches!(method, RecordOp::ModifyAll | RecordOp::DeleteAll) || !caller.al() || write.id >= 2_000_000_000 {
            return Ok(());
        }
        // No cell has a license that limits this read: `bulk_write_denied` answers without this check (issue 11762).
        if !self.engine.license_leaves_read(write.id) {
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
        match self.bulk_goes_by_row(rec, method, args) {
            Ok(true) => {}
            // A setup the runner cannot run says nothing about the route: the write decision answers, as before.
            Ok(false) | Err(Signal::Unsupported(..)) => return Ok(()),
            Err(e) => return Err(e),
        }
        self.denied_used_try_write(method)?;
        assume(Assumption::InherentPermissionsLowerCaseLetters);
        let word = if indirect { "IndirectRead" } else { "Read" };
        let denied = Err(self.denial_error(read, word, "Read", by));
        self.in_other_company(rec, read, indirect, denied)
    }

    /// Whether the write denial of bulk write `method`, which the session may not make, is raised. `false`: the write touches
    /// no row and BC raises nothing.
    #[allow(clippy::too_many_arguments)]
    pub(crate) fn bulk_write_denied(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        args: &[Value],
        access: Access,
        indirect: bool,
        by: usize,
        caller: RecordCaller,
    ) -> Result<bool, Signal> {
        if !self.engine.license_leaves_read(access.id) {
            return self.bulk_write_denied_unread(method, rec, args, access, indirect, by, caller);
        }
        let rows = self.permission_row_count(rec, &[])?;
        if rows == 0 {
            // Over an empty table BC raises nothing without Read, on every route (corpus PR 2487). Set-based, without
            // RunTrigger: corpus:"LT P116 Mock Basics"/P116_ReadOnlySet. A Media field alone adds no flag here: the
            // empty DeleteAll cells of "LT DR Route".EmptyTable_NothingDenied (corpus PR 2783) are all allowed.
            // A set-based one raises its TryFunction error at the write call, unflagged.
            if bulk_run_trigger(method, args)
                || self.bulk_row_code_declared(&*self.table(rec)?, method, args)
                || self.bulk_database_event(rec, method, args)?
            {
                self.denied_used_try_write(method)?;
                assume(Assumption::InherentPermissionsLowerCaseLetters);
            }
            return Ok(false);
        }
        let filters = rec.borrow().filters.clone();
        if self.permission_row_count(rec, &filters)? > 0 {
            return Ok(true);
        }
        if self.bulk_goes_by_row(rec, method, args)? {
            // `bulk_by_row_read_check` raised a denied Read before: allowed, no row is written and nothing raised.
            self.denied_used_try_write(method)?;
            assume(Assumption::InherentPermissionsLowerCaseLetters);
            return self
                .permission_gate_record(RecordOp::Count, rec, &[], caller)
                .map(|()| false);
        }
        // Set-based, it is denied as one over matching rows, with or without RunTrigger, through a Record or a RecordRef,
        // whatever the Permissions property of the code grants: the no-matching-row cells of "LT IX Row By Row"
        // (InherentLowerCaseRowByRow.al) and "LT DR Route" (corpus PR 2783).
        if !self.bulk_no_match_denied(method, rec, args, access, indirect, by, caller, rows)? {
            assume(Assumption::InherentPermissionsLowerCaseLetters);
        }
        Ok(true)
    }

    /// [`Session::bulk_write_denied`] where the license does not give Read in full. No cell measures such a license, so each
    /// row state keeps the answer it had before the read check (issue 11762): only a subscriber of the table's events, its
    /// OnModify or OnDelete with RunTrigger and database events make the write go row by row.
    #[allow(clippy::too_many_arguments)]
    fn bulk_write_denied_unread(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        args: &[Value],
        access: Access,
        indirect: bool,
        by: usize,
        caller: RecordCaller,
    ) -> Result<bool, Signal> {
        let run_trigger = bulk_run_trigger(method, args);
        let refuse = |why: &str| Err(Signal::unsupported(unpinned_denial(access, why)));
        let rows = self.permission_row_count(rec, &[])?;
        let filters = rec.borrow().filters.clone();
        if rows > 0 && self.permission_row_count(rec, &filters)? > 0 {
            return Ok(true);
        }
        if rows == 0 && run_trigger && (indirect || caller != RecordCaller::Record) {
            return refuse("on an empty table with triggers, through a RecordRef or with the object's Permissions");
        }
        let t = self.table(rec)?;
        let (_, [_, on, _], op) = bulk_row_code(method);
        if rows == 0 {
            // With RunTrigger the database trigger setup is not asked here.
            if run_trigger || self.bulk_subscribed(&t, method) || self.global_enabled(&t, op)? {
                assume(Assumption::InherentPermissionsLowerCaseLetters);
            }
            return Ok(false);
        }
        if self.bulk_subscribed(&t, method)
            || (run_trigger && self.table_trigger(&t, on).is_some())
            || self.global_enabled(&t, op)?
        {
            self.row_state_write_denial(access, caller, false)?;
            let read = self.permission_gate_record(RecordOp::Count, rec, &[], caller);
            let used_try = self.gate_used_try_write(&method.name().to_ascii_uppercase()).is_err();
            if matches!(read, Err(Signal::Error(_))) && used_try {
                return refuse("a row-by-row bulk write over no matching row without Read in a used TryFunction");
            }
            return read.map(|()| false);
        }
        if !self.bulk_no_match_denied(method, rec, args, access, indirect, by, caller, rows)? {
            self.row_state_write_denial(access, caller, run_trigger)?;
        }
        Ok(true)
    }

    /// Whether bulk write `method` goes row by row: it runs code for each row, or it is a DeleteAll of a table with a Media or
    /// MediaSet field, its own or a table extension's. The facts that need no database trigger setup are asked first: a
    /// setup the runner refuses hides none of them.
    pub(crate) fn bulk_goes_by_row(&mut self, rec: &Rec, method: RecordOp, args: &[Value]) -> Result<bool, Signal> {
        let t = self.table(rec)?;
        Ok(self.bulk_row_code_of(&t, method, args, |_| true) || self.bulk_database_event(rec, method, args)?)
    }

    /// [`Session::bulk_goes_by_row`] from what the session knows: it asks no database trigger setup, so it runs no AL code
    /// and raises nothing, also after the write. `counted`: the Media and MediaSet fields that decide the route.
    /// `None`: not known. The setup of `t` was not asked (or is being asked, or has the delete mask), or only a field
    /// that `counted` leaves out would decide it.
    pub(crate) fn bulk_goes_by_row_known(
        &mut self,
        t: &TableDef,
        method: RecordOp,
        args: &[Value],
        counted: impl Fn(usize) -> bool,
    ) -> Option<bool> {
        if self.bulk_row_code_of(t, method, args, counted) {
            return Some(true);
        }
        let by_event = if self.engine.events.has_global_triggers {
            let s = self.events.global_setups.get(&(t.object as usize))?.clone();
            if !s.answered || s.delete_mask {
                return None;
            }
            // The answer is taken as `Session::global_setup` takes it, with what the ask read.
            self.reads_again(&s.uses, &s.held);
            s.raises(bulk_row_code(method).2)
        } else {
            false
        };
        // A field left out: not known to be a set statement either.
        (by_event || !self.bulk_row_code_of(t, method, args, |_| true)).then_some(by_event)
    }

    /// What makes bulk write `method` go row by row without a database event: a `counted` Media or MediaSet field of a
    /// DeleteAll, a subscriber of the table's events or, with RunTrigger, a trigger of the table or of a table extension.
    fn bulk_row_code_of(
        &self,
        t: &TableDef,
        method: RecordOp,
        args: &[Value],
        counted: impl Fn(usize) -> bool,
    ) -> bool {
        let (media, sets) = match method {
            RecordOp::DeleteAll => media_fields(t),
            _ => Default::default(),
        };
        media.into_iter().chain(sets).any(counted) || self.bulk_row_code_declared(t, method, args)
    }

    /// Whether an event of `t` that bulk write `method` raises has a subscriber, also an unbound manual one.
    fn bulk_subscribed(&self, t: &TableDef, method: RecordOp) -> bool {
        let (events, _, _) = bulk_row_code(method);
        (events.iter()).any(|e| self.engine.events.is_subscribed(t.object as usize, e))
    }

    /// Whether a subscriber of the table's events or, with RunTrigger, a trigger of the table or
    /// of a table extension for the operation makes bulk write `method` run code for each row.
    fn bulk_row_code_declared(&self, t: &TableDef, method: RecordOp, args: &[Value]) -> bool {
        let (_, triggers, _) = bulk_row_code(method);
        let declared = |name: &&str| self.table_trigger(t, name).is_some() || !self.ext_triggers(t, name).is_empty();
        self.bulk_subscribed(t, method) || (bulk_run_trigger(method, args) && triggers.iter().any(declared))
    }

    /// Whether the database event of bulk write `method` is on for the table. Asked as the write asks: only so does a table
    /// under a delete mask answer its setup, once ("LT DR Route".DeleteMask_ReadsFirst, corpus PR 2783).
    fn bulk_database_event(&mut self, rec: &Rec, method: RecordOp, args: &[Value]) -> Result<bool, Signal> {
        let t = self.table(rec)?;
        let (_, _, op) = bulk_row_code(method);
        self.as_database_write(method, &t, rec, &mut args.to_vec(), |s, _| s.global_enabled(&t, op))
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
