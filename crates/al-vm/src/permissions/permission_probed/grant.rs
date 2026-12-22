//! The object grant of a permission decision, and the accesses that reach it besides a record method (al-runner issue 8066).
//! Entry points: `Session::object_grant_of`, `Session::permission_gate_fieldref_calc_sum`, `Session::truncate_denial_measured`.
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

/// What a permission decision reads for: a FlowField needs no object grant (corpus:"LT Y24 Perm Reads"), a `CalcSums` none
/// either when a lower-case letter gives its level (corpus PR 2487).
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

    /// `FieldRef.CalcSum` reads as a `CalcSums` of a RecordRef: BC's denial where a cell measures it (corpus PR 2487); in every
    /// other shape the method runs, as before the check.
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

    /// A denied `Truncate` raises the text of a denied Delete when the filters select a row (corpus PR 2487); on no row, not
    /// measured: refused.
    pub(crate) fn truncate_denial_measured(&mut self, rec: &crate::records::Rec, access: Access) -> Result<(), Signal> {
        let t = self.table(rec)?;
        let cx = self.cx_for(rec, &t)?;
        let filters = rec.borrow().filters.clone();
        let matching = al_data::Store::count(&*self.store_for(rec)?, &cx, &t, &filters)
            .map_err(|e| Signal::unsupported(format!("store error {e}")))?;
        if matching == 0 {
            return Err(Signal::unsupported(unpinned_denial(
                access,
                "a Truncate that removes no row",
            )));
        }
        assume(Assumption::InherentPermissionsLowerCaseLetters);
        Ok(())
    }
}
