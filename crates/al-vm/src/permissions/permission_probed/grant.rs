//! The object grant of a permission decision, and the accesses that reach it besides a record method (al-runner issue 8066).
//! Entry points: `Session::object_grant_of`, `Session::permission_gate_fieldref_calc_sum`, `Session::truncates_empty_table`,
//! `Session::truncate_denial`, `Session::row_state_write_denial`.
//!
//! Corpus PR 2487 (open; assumption `inherent-permissions-lower-case-letters`) measures: the grant is the `Permissions` property
//! of the object whose code makes the access; for extension code, of the table or page it extends; for a query, of the query or
//! of the codeunit that runs it.
use crate::Session;
use crate::permission_bulk_no_match::RecordCaller;
use crate::permissions::{Access, SetModel, unpinned_denial};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_builtins::record_op::RecordOp;

/// What a permission decision reads for: a FlowField (corpus:"LT Y24 Perm Reads") and a `CalcSums` (corpus PR 2487) need no
/// object grant.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum Calc {
    No,
    FlowField,
    Sums,
}

impl Session {
    /// Whether the code of object `caller` making `access` has the object grant; `Err` with the refusal when not known.
    pub(crate) fn object_grant_of(&self, access: Access, caller: usize) -> Result<bool, String> {
        let engine = self.engine.clone();
        let heads = engine.program.objects.heads();
        let o = &heads[caller];
        if o.kind.extended().is_some() {
            return self
                .extension_code_grant(access, caller)
                .or_else(|| self.extended_object_grant(access, caller))
                .ok_or_else(|| {
                    format!(
                        "the code of {} {} makes an access the assigned permission sets do not grant directly; which Permissions property covers an extension object's code is not pinned (ADR-062)",
                        o.kind, o.name
                    )
                });
        }
        let model = SetModel::of(&engine);
        let grants = |object: usize| match &*model.object_grants(&engine, object) {
            Ok(c) => Ok(c.level_of(access.kind, access.id, access.op as usize) != 0),
            Err(why) => Err(why.clone()),
        };
        let own = grants(caller)
            .map_err(|why| format!("the Permissions property of {} {} is not read: {why}", o.kind, o.name))?;
        let runs_query = |c: usize| heads[c].kind == al_ir::ObjKind::Codeunit && grants(c) == Ok(true);
        if !own && o.kind == al_ir::ObjKind::Query && self.frames.last().is_some_and(|&c| runs_query(c)) {
            assume(Assumption::InherentPermissionsLowerCaseLetters);
            return Ok(true);
        }
        Ok(own)
    }

    /// `FieldRef.CalcSum` reads as a `CalcSums` of a RecordRef (corpus PR 2487): BC's denial; where the gate refuses (a FlowField
    /// filter, marked records, a system table) the method runs, as before the check.
    pub(crate) fn permission_gate_fieldref_calc_sum(&mut self, rec: &crate::records::Rec) -> Result<(), Signal> {
        if !self.permission_checks() {
            return Ok(());
        }
        match self.permission_gate_record(RecordOp::CalcSums, rec, &[], RecordCaller::RecordRef) {
            Err(denial @ Signal::Error(_)) => {
                assume(Assumption::InherentPermissionsLowerCaseLetters);
                Err(denial)
            }
            _ => Ok(()),
        }
    }

    /// Whether a denied `Truncate` of `rec` raises nothing: the table holds no row (corpus PR 2487). The cells truncate a
    /// Record variable; a RecordRef keeps the same answer unflagged, as before the RecordRef was checked.
    pub(crate) fn truncates_empty_table(
        &mut self,
        rec: &crate::records::Rec,
        caller: RecordCaller,
    ) -> Result<bool, Signal> {
        let empty = self.permission_row_count(rec, &[])? == 0;
        if empty && caller == RecordCaller::Record {
            assume(Assumption::InherentPermissionsLowerCaseLetters);
        }
        Ok(empty)
    }

    /// A denied `Truncate` of a table with rows raises the text of a denied Delete, whether its filters select a row or not
    /// (corpus PR 2487).
    pub(crate) fn truncate_denial(
        &mut self,
        rec: &crate::records::Rec,
        access: Access,
        caller: RecordCaller,
    ) -> Result<(), Signal> {
        let filters = rec.borrow().filters.clone();
        if self.permission_row_count(rec, &filters)? == 0 {
            return self.row_state_write_denial(access, caller, false);
        }
        assume(Assumption::InherentPermissionsLowerCaseLetters);
        Ok(())
    }

    fn permission_row_count(
        &mut self,
        rec: &crate::records::Rec,
        filters: &[al_builtins::filter::FieldFilter],
    ) -> Result<usize, Signal> {
        let t = self.table(rec)?;
        let cx = self.cx_for(rec, &t)?;
        al_data::Store::count(&*self.store_for(rec)?, &cx, &t, filters)
            .map_err(|e| Signal::unsupported(format!("store error {e}")))
    }

    /// A denied write whose row state has its own error (no row to touch, an Insert of a key that exists) is denied first, as
    /// one without that state (corpus PR 2487). The cells write through a Record variable and run no trigger: every other
    /// such write is refused.
    pub(crate) fn row_state_write_denial(
        &self,
        access: Access,
        caller: RecordCaller,
        triggers: bool,
    ) -> Result<(), Signal> {
        if caller != RecordCaller::Record || triggers {
            return Err(Signal::unsupported(unpinned_denial(
                access,
                "a write on a missing or existing row, through a RecordRef or with triggers",
            )));
        }
        assume(Assumption::InherentPermissionsLowerCaseLetters);
        Ok(())
    }
}
