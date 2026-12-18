//! The close of a modal page outside lookup mode after its ModalPageHandler raised an error (al-runner issue 6924; the pin
//! of `close_modal_after_handler_error`). The platform asks the open parts that declare OnQueryClosePage with None, the last
//! part of the layout first, and stops at the first part that refuses; it asks the page with OK only when no part refused.
//! RunModal then raises the handler's error. Entry point: `close_outside_lookup_pinned`.
//!
//! The measured shapes (assumption `modal-handler-error-close-outside-lookup`): a modal page of page type Worksheet, Card, List or
//! Document, run by a Page variable's `RunModal()` with `LookupMode(false)` or none, or by the static `Page.RunModal(Id)` (a
//! statement, or its result used: then the platform opens it as a lookup and the close action is LookupCancel, not OK). Its open
//! parts are ListParts or CardParts, any number, with or without a source table, on a host with or without one. Cells of corpus
//! PR 2350 (WbModalHandlerCloseTests.al, `VarNoLookup_*_Allowed`: `Part:None|Page:OK`), corpus PR 2352 (ModalCloseOutsideLookup*.al,
//! ModalCloseTwoParts.al, ModalCloseThreeParts.al: `PartC:None|PartB:None|PartA:None|Page:OK`) and the probe files
//! ModalFormsParts.al (every mix of parts with and without a source table, on a host with and without one: the parts are asked with
//! None, the last declared first, the walk stops at the first that answers false, the page is asked with OK only when every part
//! allowed; e.g. `NSN_Part1Refuses_Direct` `Y:None|A:None|X:None`) and ModalFormsStatement.al (`StaticAssign_Herr_Allowed`,
//! `StaticIf_Herr_Allowed`, `StaticProcArg_Herr_Allowed`: `Page:LookupCancel`; `StaticPlain_`, `StaticBeginEnd_`, `StaticWithRecord_Herr_Allowed`:
//! `Page:OK`). All cells equal on each of the three majors. The handler raised the error itself (code Dialog) or invoked an action
//! of the page that raised (code TestWrapped:Dialog). A write before the error changes no answer (ModalFormsWrites.al), so the
//! gate reads none. Every other run form or part kind keeps main's answer.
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

/// How the page was run, by equality with the measured forms: a Page variable's `RunModal()` outside lookup mode (none or
/// `LookupMode(false)`); the static `Page.RunModal(Id)` as a statement, with no record or with a record and no field; the static
/// `Page.RunModal(Id)` whose result is used (a lookup opened by the platform) with no record. The table's lookup page
/// (`Page.RunModal(0)`) and a used result with a record keep main's answer.
fn run_form_measured(s: &PageState) -> bool {
    match (s.modal_run, s.lookup, s.lookup_kind) {
        (ModalRun::Variable, false, LookupKind::None | LookupKind::Variable) => true,
        (ModalRun::Static, false, LookupKind::None) => {
            !s.lookup_page_from_table && (!s.static_run_record || s.static_run_record_only)
        }
        (ModalRun::Static, true, LookupKind::StaticRunModal) => !s.lookup_page_from_table && !s.static_run_record,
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
    pub(super) fn close_outside_lookup_pinned(&self, st: &St, parts: &[St], e: &Signal) -> bool {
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
                )
                    && !self.close_trigger_extended(part)
            })
            && !self.is_request_page(st)
    }
}
