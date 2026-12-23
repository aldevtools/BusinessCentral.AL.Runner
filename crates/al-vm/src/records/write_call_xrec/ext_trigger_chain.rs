//! The xRec of the running `OnAfterInsert` or `OnAfterDelete` trigger of a table extension, handed on along the chain that
//! leaves the extension's instance and comes back: a codeunit procedure that got Rec as a `var` parameter calls a procedure
//! of the extension on it. The procedure reads the xRec of the running trigger (corpus:"LT XSM Tests"/Location_Chain_OnAfterInsert_CodeunitProc,
//! corpus:"LT XSM Tests"/Location_Chain_OnAfterDelete_CodeunitProc: `chain1 rp=` equals the trigger's `x=`), also when a
//! Validate of a field of the extension stands between the trigger and the codeunit
//! (corpus:"LT XSM Tests"/Location_Chain_OnAfterInsert_Validate, corpus:"LT XSM Tests"/Location_Chain_OnAfterDelete_Validate: `chain2 rp=`).
//!
//! One rule: the owner of the running write call says what the trigger's xRec is ([`Session::trigger_of_call_at`],
//! [`WriteCall::fill`]); the steps only pass it on. Each step is one predicate, every pinned fact by equality:
//! - the codeunit step ([`Session::codeunit_step`], XRecMsTablesObjects.al:612-625 `FromTrigger`, `FromValidate`), and under
//!   it any number of further codeunit procedures the `var` passed through ([`Session::plain_codeunit_frame`]): a `var`
//!   pass changes neither the source nor the value, so the walk counts no steps;
//! - the Validate step ([`Session::validate_step`], XRecMsTablesObjects.al:231 `Validate("LT XSM Chain", 1)`), whose
//!   OnValidate already holds the call's copy ([`Session::write_call_validate_xrec`]);
//! - the source ([`Session::after_trigger_of_statement`]): the extension's own `OnAfterInsert` or `OnAfterDelete` of a single
//!   `Insert` or `Delete` statement in its measured shape, or a procedure that trigger called unqualified
//!   (XRecMsTablesObjects.al:209-233 `ChainStep`).
//!
//! The same rule with a card as the caller of the insert (assumption `xrec-ext-trigger-chain-page-caller`, corpus PR 2459,
//! the `XPH_` tests of "LT XSM Tests", not pinned): no write call of AL code runs, the trigger's xRec is the page's
//! (`page_insert_xrec.rs`), and the source is [`Session::after_insert_of_card`]. There the Validate in the trigger hands its
//! OnValidate and its validate events that xRec itself, the same object ([`Session::card_insert_validate_xrec`]), not Rec
//! before the Validate: a write to it there shows in the trigger and along the chain afterwards. What code did to Rec
//! before the step does not change it. The test is flagged where the xRec is read, not where it is handed out. The cells for
//! the OnValidate's uses, the validate events, the acts and the further codeunit procedures are the `XPR_` tests of
//! "LT XPR Tests" (corpus PR 2485, not pinned).
//!
//! With a statement as the caller the copy is the one a procedure called on Rec from the extension's procedure gets
//! ([`CopyPlace::ExtProcedure`]), read under the same assumption as the trigger's own xRec. Every other chain keeps main's
//! answer (`running_call_xrec.rs`).

use super::{CallKind, CallScope, CopyPlace, Reader, WriteCall};
use crate::records::Rec;
use crate::records::nested_validate::{ProcXrec, ValidateSite};
use crate::records::page_insert_xrec::XREC_OF_PAGE_INSERT;
use crate::{Frame, Session};
use al_builtins::assumptions::Assumption;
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
        let mut below = d.checked_sub(1)?;
        while self.plain_codeunit_frame(below) {
            below = below.checked_sub(1)?;
        }
        let Some(call) = self.live_write_call(rc) else {
            // A card inserts the row: the Validate holds the trigger's xRec, the page's, and the answer is a copy of it.
            let lent = |x: &Rec| self.card_xrec_lent(x);
            let base = self.chain_base(object, rc, below, below.checked_sub(1)?, lent)?;
            let x = self.after_insert_of_card(object, rc, base)?;
            let fields = x.borrow().fields.clone();
            let read_under = Assumption::XRecExtTriggerChainPageCaller;
            return Some(ProcXrec::PlainMarked(fields, XREC_OF_PAGE_INSERT, read_under));
        };
        let base = self.chain_base(object, rc, below, call.depth, |x| call.handed_out(x))?;
        (call.copies_as_given.get() && self.after_trigger_of_statement(&call, object, rc, base))
            .then(|| ProcXrec::OfWriteCall(call, CopyPlace::ExtProcedure))
    }

    /// The Validate on `rec` ended whose OnValidate got `x`: when `x` is a copy of the live call on `rec` and no longer
    /// holds the call's fields, the call's copies are not as given (`WriteCall::copies_as_given`).
    ///
    /// A lent xRec of a card's insert goes back first (`Session::card_xrec_back`).
    pub(crate) fn validate_xrec_back(&mut self, rec: &Rec, x: &Rec) {
        self.card_xrec_back(x);
        if let Some(call) = self.live_write_call(rec)
            && call.handed_out(x)
            && !crate::records::insert_delete_xrec::fields_identical(&x.borrow().fields, &call.fields)
        {
            call.copies_as_given.set(false);
            call.copy_acted_on(x);
        }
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

    /// Whether frame `d` (`f`), the newest, runs a procedure of a codeunit as the pin's `FromTrigger` and `FromValidate`
    /// do ([`Self::plain_codeunit_frame`]), holding `rc` as a `var` parameter.
    fn codeunit_step(&self, d: usize, rc: &Rec, f: &Frame) -> bool {
        let routine = self.routine_at(d).1;
        let rec_by_var = (0..routine.params).any(|i| {
            routine.by_var.get(i) == Some(&true)
                && matches!(f.locals.get(i), Some(Value::Record(p)) if Rc::ptr_eq(p, rc))
        });
        self.frames[d] == f.object
            && self.call_stack[d].routine == f.routine
            && self.plain_codeunit_frame(d)
            && rec_by_var
    }

    /// Whether frame `d` runs a procedure of a codeunit: no trigger, no attribute, no subscription, not raised as an event.
    /// Called directly, or through an interface, or a local procedure (assumption `xrec-ext-trigger-chain-page-caller`,
    /// corpus PR 2485, the `XPR_` hop cells: one, two and three procedures, a local one and an interface call read the same
    /// xRec). Under the newest frame, which holds the trigger's Rec as a `var` parameter ([`Self::codeunit_step`]), such a
    /// frame can have got that handle only as a `var` parameter itself.
    fn plain_codeunit_frame(&self, d: usize) -> bool {
        let (object, routine) = self.routine_at(d);
        let frame = self.call_stack[d];
        object.kind == ObjKind::Codeunit
            && !frame.event
            && !routine.is_trigger
            && routine.attributes.is_empty()
            && (self.engine.events)
                .subscriptions_of(self.frames[d], frame.routine)
                .is_empty()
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
    /// the card cells: `LogTrigger`, `ChainStep`): the xRec its instance holds, the page's, also while a Validate holds it.
    /// What the trigger or the codeunit did to Rec before does not change it (corpus PR 2485, the cells with `Modify`, `Get`,
    /// `Init`, `SetRange` and a field assignment before the step), so no fact about Rec is read.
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
            && self.card_trigger_xrec(&x);
        measured.then_some(x)
    }

    /// The xRec of the OnValidate of a Validate on `rec` that the `OnAfterInsert` trigger of a table extension runs under a
    /// card's insert ([`Self::after_insert_of_card`]), in the pin's shape: a `Validate(Field, Value)` statement of AL code
    /// on a field of that extension (`owner`: the field's OnValidate), in the trigger or a procedure it called unqualified.
    /// The trigger's xRec itself, lent for the Validate (`page_insert_xrec.rs`; the caller gives it back with
    /// `Session::card_xrec_back`): corpus PR 2459, the card cells of mode chain3 (`chain3 V x=` equals the trigger's `x=`)
    /// and corpus PR 2485, the `XPR_` use cells (a copy from it, a field write, `Init`, a whole assignment, `GetFilters`,
    /// `GetPosition`, `Find`; the validate subscribers read it; a write shows in the trigger afterwards). Every other
    /// Validate keeps main's answer.
    pub(crate) fn card_insert_validate_xrec(
        &mut self,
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
        let x = self
            .after_insert_of_card(object, rec, d)
            .filter(|x| pin && !self.card_xrec_lent(x))?;
        self.lend_card_xrec(&x);
        Some(x)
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
