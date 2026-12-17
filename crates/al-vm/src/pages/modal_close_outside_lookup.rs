//! The close of a modal page outside lookup mode after its ModalPageHandler raised an error (al-runner issue 6924; the pin
//! of `close_modal_after_handler_error`). The platform asks the open parts that declare OnQueryClosePage with None, the last
//! part of the layout first, and stops at the first part that refuses; it asks the page with OK only when no part refused.
//! RunModal then raises the handler's error. Entry point: `close_outside_lookup_pinned`.
//!
//! The measured shapes (assumption `modal-handler-error-close-outside-lookup`): a modal page run by a Page variable's
//! `RunModal()`, with `LookupMode(false)` or none, of page type Worksheet, Card, List (corpus-pr2350:"LT WB Modal Close Tests"
//! `VarNoLookup_*_Allowed` and `VarLookupFalse_*_Allowed`: `Part:None|Page:OK`, each of the three majors) or Document, Card, List
//! and Worksheet (corpus-pr2352:ModalCloseOutsideLookup{Document,Card,List,Worksheet}.al, cells `NoLookup_<type>_*_Allowed`: a
//! part that declares OnQueryClosePage gets None, one that declares none is not asked, then the page gets OK). Parts of any
//! number: two ListParts (corpus-pr2352:ModalCloseTwoParts.al, all TrigTrig, TrigPlain and PlainTrig cells: `PartB:None|PartA:None|Page:OK`,
//! `PartA:None|Page:OK`, `PartB:None|Page:OK`) and three (ModalCloseThreeParts.al, TrigTrigTrig `PartC:None|PartB:None|PartA:None|Page:OK`,
//! PlainTrigPlain `PartB:None|Page:OK`), all cells equal on each of the three majors. The handler raised the error itself (code
//! Dialog) or invoked an action of the page that raised (code TestWrapped:Dialog). Every other page type, run form or part kind
//! keeps the refusal.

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
        // A host without a source table was measured with one part only (corpus-pr2350 pages); the order of several parts of such
        // a host is `no_source_host_part_close_order`'s.
        let order_measured = self.has_source(st) || parts.len() == 1;
        handler_calls
            && order_measured
            && host.modal
            && !host.lookup
            && host.modal_run == ModalRun::Variable
            && host.host.is_none()
            && !host.tree_calls_unknown
            && PAGE_TYPES.contains(&engine.object_facts[host.object as usize].page_type_lower())
            && !self.close_trigger_extended(st)
            && parts.iter().all(|part| {
                engine.object_facts[part.borrow().object as usize].page_type_lower() == "listpart"
                    && !self.close_trigger_extended(part)
            })
            && !self.is_request_page(st)
    }
}
