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
//! Events (assumption text; corpus PR 2401, ModalCloseEvents*.al): per element the
//! trigger, its page extension's trigger, then its OnQueryClosePageEvent subscriber, whatever the trigger answered; a refusal by a
//! trigger or a subscriber stops the walk after that element's own events; the close phase runs OnClosePage, the extension's, then
//! OnClosePageEvent in the same order. A page without parts runs its own triggers and events. Measured on a Card over no table
//! (host and parts) and on the parts of a List over a table (`close_code`, `blank_list_row`).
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
        let host_kind = engine.object_facts[host.object as usize].page_type_lower();
        let list_host = host_kind == "list";
        // A List host is served in the run forms its cells hold, by the number of its open parts (`list_form_measured`); every
        // other form keeps main's answer.
        if !((!list_host || list_form_measured(&host, parts.len()))
            && handler_calls
            && host.modal
            && run_form_measured(&host)
            && host.host.is_none()
            && !host.tree_calls_unknown
            && PAGE_TYPES.contains(&host_kind)
            && parts.iter().all(|part| {
                matches!(
                    engine.object_facts[part.borrow().object as usize].page_type_lower(),
                    "listpart" | "cardpart"
                )
            })
            && !self.is_request_page(st))
        {
            return false;
        }
        drop(host);
        let source = self.has_source(st);
        // A page without open parts: the Card over no table has cells (ModalCloseEventsParts.al `HTNN_P0_Err_VarPlain`:
        // `H.q(OK)|H.c`; `HTNN_P0_O_*`), and the Card and the List (over a table or not) run by the static form with its result used
        // are pinned by corpus:"CEM Modal Handler Tests"/CardStaticRunModal_HandlerError_NoError and
        // corpus:"CEM Modal Handler Tests"/ListStaticRunModal_HandlerError_NoError (`Q-list LookupCancel; C-list; `). Every other page without parts keeps main's answer.
        let p0_measured = (host_kind == "card" && !source)
            // A List over a table, its row not unsaved (ModalCloseEventsLookup.al `LH0_Var_Err`, `LH0_VarLookup_Err`; the caller
            // refuses a row that is dirty or a draft, a blank one apart).
            || (host_kind == "list" && source)
            || {
            let h = st.borrow();
            matches!(host_kind, "card" | "list") && h.lookup && h.modal_run == ModalRun::Static
        };
        if parts.is_empty() && !p0_measured {
            return false;
        }
        // Close code beyond the pages' own triggers (an extension, a subscriber of a close event): measured on a Card over no
        // table (ModalCloseEventsParts.al `H*_Err_*`, the six forms) and on the parts of a List over a table (`*_LST_Err_*`:
        // no LookupMode call, `LookupMode(true)`, the used static result). On the host page itself only the Card has cells with it.
        let events_here = |host_side: bool| match (host_kind, source) {
            ("card", false) => true,
            // `parts.len()` 1 is left out: `LookupMode(false)` has no cell with events.
            ("list", true) => !host_side && list_form_measured(&st.borrow(), 0),
            _ => false,
        };
        // With events in the walk every element has both close triggers or none (the cells' `T` and `U`): a page that declares
        // one of them is not measured next to events.
        let with_events = self.close_walk_has_events(st, parts);
        let element = |x: &St, host_side: bool| match self.close_code(x) {
            Some((CloseCode::Triggers, complete)) => complete || !with_events,
            Some((CloseCode::WithEvents, complete)) => complete && events_here(host_side),
            None => false,
        };
        element(st, true) && parts.iter().all(|part| element(part, false))
    }

    /// The only unsaved state of the cells: a List page over a table shows its blank row (`draft`) with nothing typed.
    pub(super) fn blank_list_row(&self, st: &St) -> bool {
        let s = st.borrow();
        s.draft
            && !s.dirty
            && s.hidden_parts.is_empty()
            && self.engine().object_facts[s.object as usize].page_type_lower() == "list"
            && self.has_source(st)
    }

    /// Whether an element runs events or extension triggers in its close (`close_code`) anywhere in the walk of host `st`.
    pub(super) fn close_walk_has_events(&self, st: &St, parts: &[St]) -> bool {
        std::iter::once(st)
            .chain(parts)
            .any(|x| matches!(self.close_code(x), Some((CloseCode::WithEvents, _))))
    }

    /// What page `st` runs when it closes, by equality with the cells (ModalCloseEventsParts.al: per element `T`/`U` trigger, `N`,
    /// `B`, `Q`, `C` subscriber, `E` extension): its own triggers (both of OnQueryClosePage and OnClosePage, or none), at most one
    /// page extension that declares both, at most one subscriber of each close event. Any other mix, two extensions that split the
    /// two triggers among them, is not measured (`None`). The flag tells whether the page and its extension each declare both
    /// triggers or none.
    fn close_code(&self, st: &St) -> Option<(CloseCode, bool)> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        let own = |name: &str| page.triggers.iter().filter(|(n, _)| n == name).count();
        let ext = |name: &str| page.ext_triggers.iter().filter(|(n, _, _)| n == name).count();
        let subscribers = |event: &str| engine.events.subscribers_at(object, event).map_or(0, Vec::len);
        let (own_q, own_c, ext_q, ext_c) = (
            own("onqueryclosepage"),
            own("onclosepage"),
            ext("onqueryclosepage"),
            ext("onclosepage"),
        );
        let (sub_q, sub_c) = (subscribers("onqueryclosepageevent"), subscribers("onclosepageevent"));
        let complete = own_q == own_c && ext_q == ext_c;
        let close_extensions: std::collections::BTreeSet<usize> = page
            .ext_triggers
            .iter()
            .filter(|(n, _, _)| n == "onqueryclosepage" || n == "onclosepage")
            .map(|(_, extension, _)| *extension)
            .collect();
        let shape = own_q <= 1
            && own_c <= 1
            && ext_q <= 1
            && ext_c <= 1
            && sub_q <= 1
            && sub_c <= 1
            && close_extensions.len() <= 1;
        match (shape, ext_q + ext_c + sub_q + sub_c) {
            (false, _) => None,
            (true, 0) => Some((CloseCode::Triggers, complete)),
            (true, _) => Some((CloseCode::WithEvents, complete)),
        }
    }
}

/// What a page runs at its close (`Session::close_code`).
#[derive(Clone, Copy, PartialEq, Eq)]
enum CloseCode {
    /// Its own OnQueryClosePage and OnClosePage, or nothing.
    Triggers,
    /// An extension's triggers or a subscriber of a close event besides.
    WithEvents,
}

/// The run forms of the List host cells, `open_parts` the number of its open parts: a Page variable's `RunModal()` outside lookup
/// mode and with `LookupMode(true)`, and the static `Page.RunModal(Id)` or `Page.RunModal(Id, Rec)` with its result used
/// (ModalCloseEventsLookup.al `LH*_{Var,VarLookup,Static,StaticRec}_Err`, 0 to 3 parts; `run_form_measured` has the record and
/// field rule). `LookupMode(false)` has a List cell with one part only (corpus PR 2350
/// `VarLookupFalse_List_TempRow_Exit_*`). The static statement has no List cell.
fn list_form_measured(s: &PageState, open_parts: usize) -> bool {
    match (s.modal_run, s.lookup, s.lookup_kind) {
        (ModalRun::Variable, false, LookupKind::None) | (ModalRun::Variable, true, LookupKind::Variable) => true,
        (ModalRun::Static, true, LookupKind::StaticRunModal) => true,
        (ModalRun::Variable, false, LookupKind::Variable) => open_parts == 1,
        _ => false,
    }
}
