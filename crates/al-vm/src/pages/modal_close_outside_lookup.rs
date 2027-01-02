//! The close of a modal page after its ModalPageHandler raised an error, outside the older special shapes of
//! `modal_handler_error.rs` (al-runner issue 6924). One walk for every host page type, part count and form of the RunModal
//! call: the open parts last layout position first, then the page. Per page: the trigger, its page extension's, then every
//! subscriber; all of them run whatever an earlier one answered.
//!
//! - Query phase: parts are asked with None, the page with OK, or with LookupCancel when the run is a lookup. A refusal ends
//!   the walk after that page. RunModal raises FormCloseNotAllowed when its call is compiled in the method body of the
//!   `asserterror` (`run_modal_asserted`), and the handler's error when it is a frame below.
//! - An error of query-close code ends the walk and is shown as a Message: under the `asserterror` RunModal raises it (or the
//!   unhandled Message), a frame below the handler's error.
//! - Close phase, only when every page allowed: an error ends that page's remaining code, the next pages run; RunModal raises
//!   the first one wrapped by the close (`closing_error`), a frame below the handler's error.
//!
//! Cells: corpus PRs 2350, 2352, 2390 and 2401, and a standalone matrix on a local BC (assumption
//! `modal-handler-error-close-outside-lookup`). Entry points: `handler_error_walk_pinned` (the one condition),
//! `close_by_handler_error_walk`, and `handler_error_walk`, which `close_with` runs (the names with "outside lookup" are the
//! first measured shape's: the assumption id).

use super::pinned_shape::{TestCall, TreeCall};
use super::*;
use crate::records::DeferredKind;
use al_builtins::native::AlError;
use al_builtins::page_op::PageMethod;

/// The page types of the measured hosts.
pub(in crate::pages) const PAGE_TYPES: [&str; 5] = ["card", "document", "list", "listplus", "worksheet"];

/// How the page was run, by equality with the measured forms: a Page variable's `RunModal()` outside lookup mode (none or
/// `LookupMode(false)`) or in it (`LookupMode(true)`); the static `Page.RunModal(Id)` or `Page.RunModal(Id, Rec)` (a record
/// and no field) as a statement, or with its result used (a lookup the platform opens). The table's lookup page
/// (`Page.RunModal(0)`) and a field argument keep the earlier answer.
pub(super) fn run_form_measured(s: &PageState) -> bool {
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
    /// does (corpus PR 2352 `NoLookup_*_Refused`; corpus PR 2390 ModalFormsStatement.al, 45 statement forms).
    pub(super) fn run_modal_asserted(&self) -> bool {
        self.tx.assert_frames.last() == Some(&self.call_stack.len())
    }

    /// Whether the close of `st` after the handler's error `e` runs the walk: every fact below by equality with the cells,
    /// `parts` the open parts of `st`. A walk with no close code anywhere shows nothing, and is left to the earlier path.
    pub(super) fn handler_error_walk_pinned(&self, st: &St, parts: &[St], e: &Signal) -> bool {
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
        let page_type = |page: &St| {
            engine.object_facts[page.borrow().object as usize]
                .page_type_lower()
                .to_string()
        };
        // Page extensions with close triggers: none, one, or two of which one is in the page's own app (the measured
        // arrangement: its extension, then a dependent app's).
        let extensions_measured = |page: &St| {
            let extensions: std::collections::BTreeSet<usize> = page_of(&engine, page)
                .ext_triggers
                .iter()
                .filter(|(n, _, _)| n == "onqueryclosepage" || n == "onclosepage")
                .map(|(_, extension, _)| *extension)
                .collect();
            let app = |object: usize| engine.program.objects[object].app;
            match extensions.iter().copied().collect::<Vec<_>>().as_slice() {
                [] | [_] => true,
                [x, y] => {
                    let own = app(page.borrow().object as usize);
                    (app(*x) == own) != (app(*y) == own)
                }
                _ => false,
            }
        };
        let shape = handler_calls
            && host.modal
            && run_form_measured(&host)
            && host.host.is_none()
            && !host.tree_calls_unknown
            && host.hidden_parts.is_empty()
            && !host.dirty
            && !self.is_request_page(st);
        // A new line the page shows with nothing typed (an empty table) is no unsaved row.
        let draft = host.draft;
        drop(host);
        shape
            && (!draft || self.has_source(st))
            && PAGE_TYPES.contains(&page_type(st).as_str())
            && parts.iter().all(|part| {
                matches!(page_type(part).as_str(), "listpart" | "cardpart") && part.borrow().parts.is_empty()
            })
            && std::iter::once(st).chain(parts).all(extensions_measured)
            && std::iter::once(st).chain(parts).any(|page| self.runs_close_code(page))
    }

    /// Whether the earlier path closes `parts` in another order than `ordered`, their measured order: two or more of them
    /// run close code and `no_source_host_part_close_order` refuses or orders them otherwise.
    pub(super) fn main_close_order_differs(&self, st: &St, parts: &[St], ordered: &[St]) -> bool {
        if parts.iter().filter(|p| self.runs_close_code(p)).count() < 2 {
            return false;
        }
        let mut main = parts.to_vec();
        self.no_source_host_part_close_order(st, &mut main).is_err()
            || !main.iter().zip(ordered).all(|(a, b)| std::rc::Rc::ptr_eq(a, b))
    }

    /// Runs the walk through `close_with` and gives the error RunModal raises in place of the handler's. The assumption is
    /// passed on every run that answers otherwise than the earlier path, which ran no close code of a page without parts, or
    /// of no page that declares OnQueryClosePage, asked the parts first declared first, and refused every other close
    /// outside lookup mode and every error of close code.
    pub(super) fn close_by_handler_error_walk(&mut self, st: &St, parts: &[St]) -> Result<Option<AlError>, Signal> {
        let engine = self.engine();
        let extended = std::iter::once(st).chain(parts).any(|page| {
            self.close_events_subscribed(page)
                || page_of(&engine, page)
                    .ext_triggers
                    .iter()
                    .any(|(n, _, _)| n == "onqueryclosepage" || n == "onclosepage")
        });
        let differs = parts.is_empty()
            || extended
            || st.borrow().draft
            || !std::iter::once(st)
                .chain(parts)
                .any(|page| self.declares(page, "onqueryclosepage"))
            || {
                let last_first: Vec<St> = parts.iter().rev().cloned().collect();
                self.main_close_order_differs(st, parts, &last_first)
            };
        let assume_pinned = || {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ModalHandlerErrorCloseOutsideLookup)
        };
        if differs {
            assume_pinned();
        }
        let action = self.unattended_action(st);
        let lookup = st.borrow().lookup;
        self.pages.measured_close_walk = true;
        match self.close_with(st, action, false, false) {
            Err(Signal::Error(_)) => {
                return unsupported("an error while the page closes after its ModalPageHandler's error (not pinned)");
            }
            other => other?,
        };
        let refused = st.borrow().open && st.borrow().close.vetoed();
        let errored = self.pages.walk_raised.take();
        let asserted = st.borrow().run_asserted;
        if errored.is_some() || (refused && asserted) || (!refused && !lookup) {
            assume_pinned();
        }
        let raised = if refused {
            Some(crate::pages::state::veto_error())
        } else {
            errored
        };
        Ok(raised.filter(|_| asserted))
    }

    /// The walk itself (the module header), `parts` in layout order and `action` the page's own close action. `false`: the
    /// page stays open (a refusal, or an error of query-close code).
    pub(super) fn handler_error_walk(&mut self, st: &St, parts: &[St], action: &str) -> Result<bool, Signal> {
        let pages: Vec<&St> = parts.iter().rev().chain(std::iter::once(st)).collect();
        let pending_before = self.tx.open.deferred_insert.has_other_than_range();
        for (i, page) in pages.iter().enumerate() {
            let is_host = i == parts.len();
            let action = crate::pages::platform_close::action_value(if is_host { action } else { "None" });
            match self.ask_one_page(page, action) {
                Ok(true) => {}
                Ok(false) if is_host => {
                    st.borrow_mut().close.query_answered(true);
                    return Ok(false);
                }
                Ok(false) => {
                    st.borrow_mut().close.vetoed_by_part();
                    return Ok(false);
                }
                Err(Signal::Error(e)) => {
                    al_builtins::native::refuse_unpinned_text(
                        &e,
                        "The message shown for an error of OnQueryClosePage",
                    )?;
                    self.hold_error((*e).clone())?;
                    let raised = self.raised_by_query_code_error(e)?;
                    self.pages.walk_raised = Some(*raised);
                    return Ok(false);
                }
                Err(other) => return Err(other),
            }
        }
        // A duplicate-key Insert without a return value does not raise at its statement: the walk goes on through both
        // phases and raises it afterwards as an error of close code (the queue is records/insert_buffer.rs).
        let mut first = None;
        for page in pages {
            match self.close_one_page(page) {
                Err(Signal::Error(e)) => {
                    first.get_or_insert(e);
                }
                other => other?,
            }
        }
        if first.is_none() && !pending_before && self.deferred_insert_is_duplicate_key() {
            first = (self.tx.open.deferred_insert)
                .take_if(|d| d.kind == DeferredKind::DuplicateKey)
                .map(|d| Box::new(d.error));
        }
        if let Some(e) = first {
            al_builtins::native::refuse_unpinned_text(&e, "The error of close code after a ModalPageHandler's error")?;
            // `Error('')` has no text of its own in the closing error: the platform's exception text stands there.
            let text = if is_empty_error(&e) {
                EMPTY_ERROR_TEXT
            } else {
                e.message.as_str()
            };
            if let Signal::Error(wrapped) = crate::pages::relation_lookup_close::closing_error(text) {
                self.pages.walk_raised = Some(*wrapped);
            }
        }
        Ok(true)
    }

    /// What RunModal raises for error `e` of query-close code: its text is shown as a Message first, and without a
    /// MessageHandler the unhandled Message is raised instead. `Error('')` shows nothing. An unhandled Confirm shows
    /// nothing and is raised with code TestWrapped.
    fn raised_by_query_code_error(&mut self, e: Box<AlError>) -> Result<Box<AlError>, Signal> {
        if is_empty_error(&e) {
            return Ok(e);
        }
        if self.unhandled_ui_is(&e, crate::ui::UiKind::Confirm) {
            let mut wrapped = e;
            wrapped.code = "TestWrapped".into();
            return Ok(wrapped);
        }
        match self.ui_message(e.message.clone()) {
            Ok(()) => Ok(e),
            Err(Signal::Error(unhandled)) => Ok(unhandled),
            Err(other) => Err(other),
        }
    }

    /// The query phase of one page: whether its triggers and its subscribers all allow the close.
    fn ask_one_page(&mut self, page: &St, action: Value) -> Result<bool, Signal> {
        let answer = self.query_close_answer(page, vec![action])?;
        let allowed = self.page_event(page, "onqueryclosepageevent", Some(true), None)?;
        Ok(answer != Some(false) && allowed)
    }

    /// The close phase of one page.
    fn close_one_page(&mut self, page: &St) -> Result<(), Signal> {
        self.page_trigger(page, "onclosepage", vec![])?;
        self.page_event(page, "onclosepageevent", None, None).map(|_| ())
    }
}

/// The text the closing error holds for `Error('')` in close code.
pub(super) const EMPTY_ERROR_TEXT: &str =
    "Exception of type 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException' was thrown.";

/// `Error('')`.
pub(super) fn is_empty_error(e: &AlError) -> bool {
    e.message.is_empty() && e.code == "Dialog"
}
