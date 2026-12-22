//! The xRec of the running `OnAfterInsert` or `OnAfterDelete` trigger of a table extension, handed on along the chain that
//! leaves the extension's instance and comes back: a codeunit procedure that got Rec as a `var` parameter calls a procedure
//! of the extension on it. The procedure reads the xRec of the running trigger (corpus:"LT XSM Tests"/Location_Chain_OnAfterInsert_CodeunitProc,
//! corpus:"LT XSM Tests"/Location_Chain_OnAfterDelete_CodeunitProc: `chain1 rp=` equals the trigger's `x=`), also when a
//! Validate of a field of the extension stands between the trigger and the codeunit
//! (corpus:"LT XSM Tests"/Location_Chain_OnAfterInsert_Validate, corpus:"LT XSM Tests"/Location_Chain_OnAfterDelete_Validate: `chain2 rp=`).
//!
//! One rule: the owner of the running write call says what the trigger's xRec is ([`Session::trigger_of_call_at`],
//! [`WriteCall::fill`]); the steps only pass it on. Each step is one predicate, every pinned fact by equality:
//! - the codeunit step ([`Session::codeunit_step`], XRecMsTablesObjects.al:612-625 `FromTrigger`, `FromValidate`);
//! - the Validate step ([`Session::validate_step`], XRecMsTablesObjects.al:231 `Validate("LT XSM Chain", 1)`), whose
//!   OnValidate already holds the call's copy ([`Session::write_call_validate_xrec`]);
//! - the source ([`Session::after_trigger_of_statement`]): the extension's own `OnAfterInsert` or `OnAfterDelete` of a single
//!   `Insert` or `Delete` statement in its measured shape, or a procedure that trigger called unqualified
//!   (XRecMsTablesObjects.al:209-233 `ChainStep`).
//!
//! The copy is the one a procedure called on Rec from the extension's procedure gets ([`CopyPlace::ExtProcedure`]), read
//! under the same assumption as the trigger's own xRec. Every other chain keeps main's answer (`running_call_xrec.rs`).

use super::{CallKind, CallScope, CopyPlace, Reader, WriteCall};
use crate::records::Rec;
use crate::records::nested_validate::{ProcXrec, ValidateSite};
use crate::{Frame, Session};
use al_builtins::value::Value;
use al_ir::ObjKind;
use std::rc::Rc;

impl Session {
    /// The xRec of a procedure of table extension `object` called on `rc` from frame `f`, the newest, when the chain below
    /// it is the measured one (module comment); `None` keeps main's answer.
    pub(in crate::records) fn ext_trigger_chain_xrec(
        &mut self,
        object: usize,
        rc: &Rec,
        f: &Frame,
    ) -> Option<ProcXrec> {
        let d = self.frames.len().checked_sub(1)?;
        if self.call_stack.len() != d + 1 || !self.codeunit_step(d, rc, f) {
            return None;
        }
        let call = self.live_write_call(rc)?;
        let below = d.checked_sub(1)?;
        let base = match self.validate_step(&call, object, rc, below) {
            ValidateStep::None => below,
            ValidateStep::Measured => below.checked_sub(1)?,
            ValidateStep::Other => return None,
        };
        self.after_trigger_of_statement(&call, object, rc, base)
            .then(|| ProcXrec::OfWriteCall(call, CopyPlace::ExtProcedure))
    }

    /// Whether frame `d` (`f`) runs a procedure of a codeunit as the pin's `FromTrigger` and `FromValidate` do: no trigger,
    /// no attribute, no subscription, not raised as an event, holding `rc` as a `var` parameter.
    fn codeunit_step(&self, d: usize, rc: &Rec, f: &Frame) -> bool {
        let (object, routine) = self.routine_at(d);
        let frame = self.call_stack[d];
        let rec_by_var = (0..routine.params).any(|i| {
            routine.by_var.get(i) == Some(&true)
                && matches!(f.locals.get(i), Some(Value::Record(p)) if Rc::ptr_eq(p, rc))
        });
        self.frames[d] == f.object
            && frame.routine == f.routine
            && object.kind == ObjKind::Codeunit
            && !frame.event
            && !routine.is_trigger
            && routine.attributes.is_empty()
            && (self.engine.events)
                .subscriptions_of(self.frames[d], frame.routine)
                .is_empty()
            && rec_by_var
    }

    /// What frame `v` is to the chain: the OnValidate of the pin's Validate (a field of extension `object`, validated with a
    /// value by a `Validate` statement of AL code in the frame below, on the same instance; the only Validate running on
    /// `rc` since `call` began; its xRec the copy `call` handed it), no field trigger at all, or another field trigger.
    fn validate_step(&self, call: &WriteCall, object: usize, rc: &Rec, v: usize) -> ValidateStep {
        let (_, routine) = self.routine_at(v);
        if !(routine.is_trigger && routine.field.is_some()) {
            return ValidateStep::None;
        }
        let handle = Rc::as_ptr(rc) as usize;
        let mut runs = (self.validate_sites.iter()).filter(|r| r.handle == handle && r.depth >= call.depth);
        let (Some(run), None) = (runs.next(), runs.next()) else {
            return ValidateStep::Other;
        };
        let measured = routine.name.eq_ignore_ascii_case("OnValidate")
            && self.frames[v] == object
            && v > call.depth
            && std::ptr::eq(self.call_stack[v].instance, self.call_stack[v - 1].instance)
            && run.depth == v
            && run.site == Some(ValidateSite::AlRecordValidate)
            && run.with_value
            && call.handed_out(&run.xrec);
        if measured {
            ValidateStep::Measured
        } else {
            ValidateStep::Other
        }
    }

    /// Whether frame `base` is the `OnAfterInsert` or `OnAfterDelete` trigger of table extension `object` in `call`, a single
    /// `Insert` or `Delete` statement on `rc` in its measured shape, or a procedure that trigger called unqualified, holding
    /// the xRec the call handed that trigger ([`Self::trigger_of_call_at`]).
    fn after_trigger_of_statement(&self, call: &WriteCall, object: usize, rc: &Rec, base: usize) -> bool {
        let after = match call.kind {
            CallKind::Insert => "OnAfterInsert",
            CallKind::Delete => "OnAfterDelete",
            CallKind::Modify | CallKind::Rename => return false,
        };
        let Some(t) = self.trigger_of_call_at(call, rc, base, Reader::ProcedureOrModify) else {
            return false;
        };
        let table = rc.borrow().table as usize;
        matches!(call.scope, CallScope::Statement)
            && call.insert_delete.is_some()
            && self.frames[t] == object
            && crate::table_facts::extensions_of(&self.engine.program, table).contains(&object)
            && self.routine_at(t).1.name.eq_ignore_ascii_case(after)
    }
}

/// [`Session::validate_step`].
enum ValidateStep {
    /// The frame is no field trigger: the codeunit was called from the trigger's own code.
    None,
    /// The OnValidate of the pin's Validate.
    Measured,
    /// A field trigger outside the pin: main's answer.
    Other,
}
