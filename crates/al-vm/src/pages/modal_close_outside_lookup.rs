//! The close of a modal page outside lookup mode after its ModalPageHandler raised an error (al-runner issue 6924; the pin
//! of `close_modal_after_handler_error`). The platform asks the open part first with None, then the page with OK, and RunModal
//! raises the handler's error. Entry point: `close_outside_lookup_pinned`.
//!
//! The measured shapes (assumption `modal-handler-error-close-outside-lookup`): a modal page run by a Page variable's
//! `RunModal()`, with `LookupMode(false)` or none, of page type Worksheet, Card, List (corpus-pr2350:"LT WB Modal Close Tests"
//! `VarNoLookup_*_Allowed` and `VarLookupFalse_*_Allowed`: `Part:None|Page:OK`, BC 27.5, 28.5 and 29.0) or Document
//! (corpus-pr0000:"LT MC Document Tests", the same trace), with one ListPart whose close the part and the page allow, whose
//! handler raised the error itself (code Dialog) or invoked an action of the page that raised (code TestWrapped:Dialog).
//! Every other page type, run form or part count keeps the refusal.

use super::pinned_shape::{TestCall, TreeCall};
use super::*;
use al_builtins::page_op::PageMethod;

/// The page types of the measured cells.
const PAGE_TYPES: [&str; 4] = ["worksheet", "card", "list", "document"];

impl Session {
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
        let [part] = parts else { return false };
        handler_calls
            && host.modal
            && !host.lookup
            && host.modal_run == ModalRun::Variable
            && host.host.is_none()
            && !host.tree_calls_unknown
            && PAGE_TYPES.contains(&engine.object_facts[host.object as usize].page_type_lower())
            && !self.close_trigger_extended(st)
            && engine.object_facts[part.borrow().object as usize].page_type_lower() == "listpart"
            && !self.is_request_page(st)
    }
}
