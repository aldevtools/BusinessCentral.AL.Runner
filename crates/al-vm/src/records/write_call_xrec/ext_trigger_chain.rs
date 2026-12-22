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
//! The same rule with a card as the caller of the insert (assumption `xrec-ext-trigger-chain-page-caller`, corpus PR 2459,
//! the `XPH_` tests of "LT XSM Tests", not pinned): no write call of AL code runs, the trigger's xRec is the page's
//! (`page_insert_xrec.rs`), and the source is [`Session::after_insert_of_card`]. There the Validate in the trigger hands its
//! OnValidate that xRec too ([`Session::card_insert_validate_xrec`]), not Rec before the Validate.
//!
//! The copy is the one a procedure called on Rec from the extension's procedure gets ([`CopyPlace::ExtProcedure`]), read
//! under the same assumption as the trigger's own xRec. Every other chain keeps main's answer (`running_call_xrec.rs`).

use super::{CallKind, CallScope, CopyPlace, Reader, WriteCall};
use crate::records::Rec;
use crate::records::nested_validate::{ProcXrec, ValidateSite};
use crate::records::page_insert_xrec::XREC_OF_PAGE_INSERT;
use crate::{Frame, Session};
use al_builtins::assumptions::{Assumption, assume};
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
        let below = d.checked_sub(1)?;
        let Some(call) = self.live_write_call(rc) else {
            // A card inserts the row: the Validate's xRec and the answer are copies of the trigger's xRec, the page's.
            let page_xrec = |x: &Rec| x.borrow().unpinned_buffer == Some(XREC_OF_PAGE_INSERT);
            let base = self.chain_base(object, rc, below, below.checked_sub(1)?, page_xrec)?;
            let x = self.after_insert_of_card(object, rc, base)?;
            assume(Assumption::XRecExtTriggerChainPageCaller);
            let fields = x.borrow().fields.clone();
            return Some(ProcXrec::PlainMarked(fields, XREC_OF_PAGE_INSERT));
        };
        let base = self.chain_base(object, rc, below, call.depth, |x| call.handed_out(x))?;
        self.after_trigger_of_statement(&call, object, rc, base)
            .then(|| ProcXrec::OfWriteCall(call, CopyPlace::ExtProcedure))
    }

    /// The frame the codeunit step's caller `below` stands for: itself when it is no field trigger, the frame under it when
    /// it is the OnValidate of the pin's Validate ([`Self::validate_step`]), none for another field trigger.
    fn chain_base(
        &self,
        object: usize,
        rc: &Rec,
        below: usize,
        floor: usize,
        handed: impl Fn(&Rec) -> bool,
    ) -> Option<usize> {
        match self.validate_step(object, rc, below, floor, handed) {
            ValidateStep::None => Some(below),
            ValidateStep::Measured => below.checked_sub(1),
            ValidateStep::Other => None,
        }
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
    /// `rc` at depth `floor` or deeper, where the source began; its xRec the copy the source `handed` it), no field trigger
    /// at all, or another field trigger.
    fn validate_step(
        &self,
        object: usize,
        rc: &Rec,
        v: usize,
        floor: usize,
        handed: impl Fn(&Rec) -> bool,
    ) -> ValidateStep {
        let (_, routine) = self.routine_at(v);
        if !(routine.is_trigger && routine.field.is_some()) {
            return ValidateStep::None;
        }
        let handle = Rc::as_ptr(rc) as usize;
        let mut runs = (self.validate_sites.iter()).filter(|r| r.handle == handle && r.depth >= floor);
        let (Some(run), None) = (runs.next(), runs.next()) else {
            return ValidateStep::Other;
        };
        let measured = routine.name.eq_ignore_ascii_case("OnValidate")
            && self.frames[v] == object
            && v > floor
            && std::ptr::eq(self.call_stack[v].instance, self.call_stack[v - 1].instance)
            && run.depth == v
            && run.site == Some(ValidateSite::AlRecordValidate)
            && run.with_value
            && handed(&run.xrec);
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

    /// The xRec of the `OnAfterInsert` trigger of table extension `object` that the measured insert of `rc` by a card runs
    /// (`page_insert_xrec.rs`), when frame `base` is that trigger or a procedure it called unqualified (corpus PR 2459,
    /// the card cells: `LogTrigger`, `ChainStep`): the xRec its instance holds, the page's.
    fn after_insert_of_card(&self, object: usize, rc: &Rec, base: usize) -> Option<Rec> {
        let t = self.caller_on_instance(base, 0);
        let (_, r) = self.routine_at(t);
        let table = rc.borrow().table as usize;
        let instance = self.call_stack[t].instance;
        let on_rc = (rc.borrow().globals.instances().iter())
            .any(|(o, inst)| *o as usize == object && std::ptr::eq(Rc::as_ptr(inst), instance));
        let (_, x) = (self.running_xrecs(table, rc).into_iter()).find(|(o, _)| *o == object)?;
        let measured = self.card_insert_runs(rc)
            && self.frames[t] == object
            && crate::table_facts::extensions_of(&self.engine.program, table).contains(&object)
            && r.is_trigger
            && r.field.is_none()
            && r.name.eq_ignore_ascii_case("OnAfterInsert")
            && on_rc
            && x.borrow().unpinned_buffer == Some(XREC_OF_PAGE_INSERT);
        measured.then_some(x)
    }

    /// The xRec of the OnValidate of a Validate on `rec` that the `OnAfterInsert` trigger of a table extension runs under a
    /// card's insert ([`Self::after_insert_of_card`]), in the pin's shape: a `Validate(Field, Value)` statement of AL code
    /// on a field of that extension (`owner`: the field's OnValidate), in the trigger or a procedure it called unqualified.
    /// A copy of the trigger's xRec, under its mark (corpus PR 2459, the card cells of mode chain3: `chain3 V x=` equals
    /// the trigger's `x=`). Every other Validate keeps main's answer.
    pub(crate) fn card_insert_validate_xrec(
        &self,
        rec: &Rec,
        site: Option<ValidateSite>,
        with_value: bool,
        owner: Option<(usize, usize)>,
    ) -> Option<Rec> {
        if !self.card_insert_runs(rec) {
            return None;
        }
        let d = self.frames.len().checked_sub(1)?;
        let object = self.frames[d];
        let pin = site == Some(ValidateSite::AlRecordValidate) && with_value && owner.map(|(o, _)| o) == Some(object);
        let x = self.after_insert_of_card(object, rec, d).filter(|_| pin)?;
        assume(Assumption::XRecExtTriggerChainPageCaller);
        let copy = Self::xrec_handle(rec, x.borrow().fields.to_vec());
        copy.borrow_mut().unpinned_buffer = Some(XREC_OF_PAGE_INSERT);
        Some(copy)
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
