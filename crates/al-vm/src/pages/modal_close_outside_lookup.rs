//! The close of a modal page after its ModalPageHandler raised an error, in the forms the probes measured (al-runner issue
//! 6924; the pin of `close_modal_after_handler_error`). The platform asks the open parts that declare OnQueryClosePage with None,
//! the last part of the layout first, and stops at the first part that refuses; it asks the page only when no part refused. The
//! form of the call does not change this order. It decides the page's close action alone: OK for a Page variable's `RunModal()`
//! and the static statement `Page.RunModal(Id)`; LookupCancel for `LookupMode(true)` and for the static form with its result used
//! (the platform opens it as a lookup). OnClosePage runs only on an allowed close: the parts last first, then the page. A Commit
//! in a close trigger is accepted in every form and changes nothing the caller sees. RunModal then raises the handler's error.
//! Entry point: `handler_error_close_pinned` (the names with "outside lookup" are the first measured shape's: the assumption id).
//!
//! The measured shapes (assumption `modal-handler-error-close-outside-lookup`): a modal page of page type Worksheet, Card, List or
//! Document, run by a Page variable's `RunModal()` (no LookupMode call, `LookupMode(false)` or `LookupMode(true)`, the result used
//! or not) or by the static `Page.RunModal(Id)` or `Page.RunModal(Id, Rec)` (a statement, or its result used). Its open parts
//! are ListParts or CardParts, any number, with or without a source table, on a host with or without one. Cells: corpus PR 2350
//! (WbModalHandlerCloseTests.al, `VarNoLookup_*_Allowed`: `Part:None|Page:OK`), corpus PR 2352 (ModalCloseOutsideLookup*.al,
//! ModalCloseTwoParts.al, ModalCloseThreeParts.al: `PartC:None|PartB:None|PartA:None|Page:OK`) and the probe files
//! ModalFormsParts.al (every mix of parts: `NSN_Part1Refuses_Direct` `Y:None|A:None|X:None`), ModalFormsStatement.al
//! (`StaticAssign_Herr_Allowed`: `Page:LookupCancel`; `StaticPlain_Herr_Allowed`: `Page:OK`), ModalLookupParts*.al
//! (`SS_AllAllow_StaticAct`: `B:None|A:None|Page:LookupCancel|BC|AC|PageC`; `SSS_Part2Refuses_VarLookupAct`: `C:None|B:None`;
//! `WkSS_AllAllow_StaticRecAct`) and ModalCommit*.al (`PageQ_NoWrite_PageRefuses_VarPlain`: `B:None|A:None|Page:OK|Committed@PageQ`,
//! FormCloseNotAllowed; `PartBQ_Write_AllAllow_StaticAct`: rows PRE and CW both stay). All cells equal on each of the three
//! majors. The handler raised the error itself (code Dialog) or invoked an action of the page that raised (code
//! TestWrapped:Dialog). A write before the error changes no answer (ModalFormsWrites.al), so the gate reads none. Every other run
//! form or part kind keeps main's answer.
//!
//! A refused close (a part or the page answered false) raises FormCloseNotAllowed ("The page cannot be closed at this time.")
//! from RunModal when the RunModal call is compiled in the method body of the `asserterror` (`Session::run_modal_asserted`, the
//! frame rule: ModalFormsStatement.al `<Form>_{Herr,Aerr}_Refused`, 45 statement forms, none decides but the frame), and leaves the
//! handler's or the action's error when the call is one or more frames below it (corpus PR 2350 `Var*_Refused`; `Below*_Refused`).
//! The page keeps the answer in `PageState::run_asserted`.

use super::pinned_shape::{TestCall, TreeCall};
use super::*;
use al_builtins::page_op::PageMethod;

/// The page types of the measured cells.
const PAGE_TYPES: [&str; 4] = ["worksheet", "card", "list", "document"];

/// How the page was run, by equality with the measured forms (ModalLookupParts*.al `<Host>_<Cfg>_<Form>`): a Page variable's
/// `RunModal()` outside lookup mode (none or `LookupMode(false)`) or in it (`LookupMode(true)`); the static `Page.RunModal(Id)` or
/// `Page.RunModal(Id, Rec)` (a record and no field) as a statement, or with its result used (a lookup the platform opens). The
/// table's lookup page (`Page.RunModal(0)`) and a field argument keep main's answer.
fn run_form_measured(s: &PageState) -> bool {
    match (s.modal_run, s.lookup, s.lookup_kind) {
        (ModalRun::Variable, false, LookupKind::None | LookupKind::Variable)
        | (ModalRun::Variable, true, LookupKind::Variable) => true,
        (ModalRun::Static, false, LookupKind::None) | (ModalRun::Static, true, LookupKind::StaticRunModal) => {
            !s.lookup_page_from_table && (!s.static_run_record || s.static_run_record_only)
        }
        _ => false,
    }
}

impl Session {
    /// The `RunModal` that runs now is compiled in the method body of the innermost running `asserterror`: the call depth of that
    /// asserterror (`tx.assert_frames`) is the depth now. The statement form does not matter, a call one or more frames below
    /// does (corpus PR 2352 `NoLookup_*_Refused`; the probe ModalFormsStatement.al, 45 statement forms, each in the test method
    /// and in a local procedure, with the RunModal in the asserterror's own body or one frame below).
    pub(super) fn run_modal_asserted(&self) -> bool {
        self.tx.assert_frames.last() == Some(&self.call_stack.len())
    }

    /// Whether the close of `st` after the handler's error `e` is the measured one: every fact below by equality with the
    /// cells, `parts` the open parts of `st`.
    pub(super) fn handler_error_close_pinned(&self, st: &St, parts: &[St], e: &Signal) -> bool {
        let Signal::Error(error) = e else { return false };
        let engine = self.engine();
        let host = st.borrow();
        let handler_calls = match (error.code.as_str(), host.tree_calls.as_slice()) {
            // The handler's own `Error(...)`: no call on the page.
            ("Dialog", []) => true,
            // The handler invoked an action of the page whose OnAction raised.
            (
                "TestWrapped:Dialog",
                [
                    TreeCall {
                        part: None,
                        call: TestCall::Other(PageMethod::Invoke),
                        no: false,
                        failed: true,
                        ..
                    },
                ],
            ) => true,
            _ => false,
        };
        handler_calls
            && host.modal
            && run_form_measured(&host)
            && host.host.is_none()
            && !host.tree_calls_unknown
            && PAGE_TYPES.contains(&engine.object_facts[host.object as usize].page_type_lower())
            && !self.close_trigger_extended(st)
            && parts.iter().all(|part| {
                matches!(
                    engine.object_facts[part.borrow().object as usize].page_type_lower(),
                    "listpart" | "cardpart"
                ) && !self.close_trigger_extended(part)
            })
            && !self.is_request_page(st)
    }
}
