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
