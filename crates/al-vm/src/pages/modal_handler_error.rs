//! A modal page its ModalPageHandler left open by raising an error, and a modal close the page's OnQueryClosePage refused
//! (moved out of `rows.rs`). Owns the close the platform still asks after the handler's error (`close_modal_after_handler_error`).
//!
//! A modal page its ModalPageHandler left open by raising an error, and a modal close its OnQueryClosePage refused
//! (moved out of `rows.rs`). Owns the close the platform still asks after the handler's error. Entry points:
//! `close_modal_after_handler_error`, `refuse_unpinned_modal_veto` (both by `answer_page`).

use super::*;

impl Session {
    /// A modal page whose close was refused by OnQueryClosePage: the corpus pins the page's own trigger answering false,
    /// on a page with no extension that declares OnQueryClosePage and no subscriber to OnQueryClosePageEvent (a modal page with
    /// open parts is refused in `close_with`).
    pub(super) fn refuse_unpinned_modal_veto(&self, st: &St) -> Result<(), Signal> {
        if self.modal_veto_unpinned(st) {
            return unsupported(
                "a page whose close was refused, with an extension's OnQueryClosePage or a subscriber to its close event (not pinned)",
            );
        }
        Ok(())
    }

    /// Whether an extension's OnQueryClosePage or a subscriber to the close event takes part in a veto of `st`.
    pub(super) fn modal_veto_unpinned(&self, st: &St) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let ext_query = page_of(&engine, st)
            .ext_triggers
            .iter()
            .any(|(n, _, _)| n == "onqueryclosepage");
        ext_query || engine.events.is_subscribed(object, "onqueryclosepageevent")
    }

    /// A ModalPageHandler that raised an error left its page open: the platform still asks the close, the parts first with
    /// None, then the page with its own action, and RunModal raises the handler's error (pages/triggers/
    /// corpus:"LT Modal Close Veto"/RP_ListWithFactBox_HandlerCancel_HostVetoes, where the page refuses the close). Pinned only
    /// for a refusal by a page with open parts, and for a close allowed in lookup mode (corpus:"LT WB Modal Close Tests"); a page without
    /// parts, or one where no close trigger is declared, closes as before without asking (a part the page refilled after its
    /// CurrPage.Update reads the row it stands on first, `read_refilled_parts_after_handler_error`); another allowed close, or one with an
    /// unsaved row, is refused. `caught_before`: the session's count of caught errors before the handler ran (caught_errors.rs).
    /// `Some(error)`: RunModal raises that error in place of the handler's (`modal_close_outside_lookup.rs`).
    pub(super) fn close_modal_after_handler_error(
        &mut self,
        st: &St,
        e: &Signal,
        caught_before: u64,
    ) -> Result<Option<AlError>, Signal> {
        // The part order after a refused OK is not measured where the handler then raised: every close below keeps its walk.
        st.borrow_mut().close.forget_measured_ok();
        // A part that raised at the OK was asked once, and RunModal raises its error (corpus PR 2985:
        // SubscriberConfirm_Modal_NoHandler).
        if st.borrow_mut().close.take_part_raised() {
            self.mark_closed(st);
            return Ok(None);
        }
        if self.relation_closed_in_handler(st) {
            return self.close_relation_lookup_after_handler_error(st).map(|()| None);
        }
        if self.document_close_pinned(st)? {
            return self
                .close_document_after_handler_error(st, e, caught_before)
                .map(|()| None);
        }
        if self.plain_modal_close_pinned(st)? {
            return self
                .close_plain_modal_after_handler_error(st, e, caught_before)
                .map(|()| None);
        }
        let parts: Vec<St> = st
            .borrow()
            .parts
            .iter()
            .map(|(_, c)| c.clone())
            .filter(|c| c.borrow().open)
            .collect();
        // Kept, not pinned: a page without open parts closes without its close triggers, as before (handlers/
        // corpus:"MQC Tests" PlainModal_HasNoBuiltInCancelAction, codeunit 60338's dialog cases,
        // corpus:"QCE Query Close Error Tests" ErrorInQueryClosePage_*, corpus:"LT P106 Run Instance" P106_Inst_RunModal_List pass through it).
        if parts.is_empty() && self.no_source_handler_error_close_pinned(st) {
            return self.close_no_source_modal_after_handler_error(st).map(|()| None);
        }
        if self.handler_error_walk_pinned(st, &parts, e) {
            return self.close_by_handler_error_walk(st, &parts);
        }
        self.refuse_no_source_close_outside_walk(st)?;
        let asks = self.declares(st, "onqueryclosepage") || parts.iter().any(|p| self.declares(p, "onqueryclosepage"));
        if !asks || parts.is_empty() {
            // A part the host refilled after CurrPage.Update reads the row it stands on first (part_refill_from_host.rs).
            return self.read_refilled_parts_after_handler_error(st).map(|()| None);
        }
        if st.borrow().dirty || st.borrow().draft || !st.borrow().hidden_parts.is_empty() {
            return unsupported(
                "a page left open by a ModalPageHandler that raised an error, with an unsaved row or a hidden part (not pinned)",
            );
        }
        let close_three_drafts = self.three_draft_parts_close_pinned(st, &parts, e);
        let a = self.unattended_action(st);
        let lookup = st.borrow().lookup;
        match self.close_with(st, a, false, false) {
            Ok(_) if st.borrow().open && st.borrow().close.vetoed() => {
                self.refuse_unpinned_modal_veto(st).map(|()| None)
            }
            // Allowed in lookup mode: the part answers None, the page LookupCancel, the page closes and RunModal raises the
            // handler's error, also an error of a page action the handler invoked (corpus:"LT WB Modal Close Tests"/HandlerErrorLeavesPageOpenAndCloseIsAllowed, corpus:"LT WB Modal Close Tests"/PageActionErrorLeavesPageOpenAndCloseIsAllowed
            // `Part:None|Page:LookupCancel`, al-runner issue 6291). Outside lookup mode it is not pinned.
            Ok(_) if lookup && !st.borrow().open => Ok(None),
            Ok(_) if close_three_drafts && !st.borrow().open => Ok(None),
            Err(Signal::Error(_)) | Ok(_) => unsupported(
                "a page left open by a ModalPageHandler that raised an error, whose close is allowed (not pinned)",
            ),
            Err(e) => Err(e),
        }
    }

    /// Whether `st` is the Card or the List of the close-errors fixtures run by the static `Page.RunModal` with a record, every
    /// fact by equality (corpus:page:"CEM Card", corpus:page:"CEM List", corpus:"CEM Modal Handler Tests"/CardStaticRunModal_HandlerError_NoError,
    /// corpus:"CEM Modal Handler Tests"/ListStaticRunModal_HandlerError_NoError, CemHandlerCaughtErrors.al:370-391):
    /// - a top-level Card or List of a stored table, run modally in lookup mode by the static `Page.RunModal`, no part;
    /// - the page code and properties of the pinned Page.Run cells (`cem_plain_page_code`), the table's own code exactly
    ///   OnInsert and OnModify;
    /// - the handler made no call on the page and the row is not changed.
    fn plain_modal_close_pinned(&self, st: &St) -> Result<bool, Signal> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let shape = {
            let s = st.borrow();
            s.host.is_none()
                && s.modal
                && s.lookup
                && s.modal_run == ModalRun::Static
                && !s.tree_calls_unknown
                && s.tree_calls.is_empty()
                && s.parts.is_empty()
                && s.hidden_parts.is_empty()
                && !s.dirty
                && !s.draft
        };
        if !shape || !Self::cem_plain_page_code(&engine, object) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        if rec.borrow().temporary {
            return Ok(false);
        }
        let table = self.table(&rec)?.object as usize;
        Ok(super::pinned_shape::table_code(&engine, table)
            .is_some_and(|(triggers, more)| !more && triggers == ["oninsert", "onmodify"]))
    }

    /// The handler of the pinned Card or List raised an error and left the page open: the platform asks the close with
    /// LookupCancel, OnQueryClosePage and OnClosePage run, and RunModal raises the handler's error
    /// (corpus:"CEM Modal Handler Tests"/CardStaticRunModal_HandlerError_NoError `Q-card LookupCancel; C-card; ` `Dialog`, and the same for the List). A handler that
    /// caught an error first closes the page the same way (CemHandlerCaughtErrors.al:370 and :391 through the assumption
    /// `page-handler-caught-error-close`, flagged when the count of caught errors moved). A close that fails or is refused,
    /// and an error that is not an AL Error, keep main's path (`Ok(())`).
    fn close_plain_modal_after_handler_error(&mut self, st: &St, e: &Signal, caught_before: u64) -> Result<(), Signal> {
        let Signal::Error(err) = e else { return Ok(()) };
        // Only the AL Error is measured; any other error keeps main's path (no close asked).
        if err.code != "Dialog" {
            return Ok(());
        }
        let a = self.unattended_action(st);
        match self.close_with(st, a, false, false) {
            Ok(_) if !st.borrow().open => {
                if self.caught_errors() != caught_before {
                    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::PageHandlerCaughtErrorClose);
                }
                Ok(())
            }
            // A close that fails or is refused is not measured: main's path (return as before, no refusal).
            Ok(_) | Err(Signal::Error(_)) => Ok(()),
            Err(other) => Err(other),
        }
    }

    /// The measured page: corpus:"PAG ModalThreeDraftPa Tests"/ThreeDraftListPartsCloseAndKeepValidationError (codeunit 51771
    /// ThreeDraftListPartsCloseAndKeepValidationError) keeps the field validation error after the three parts and the Document
    /// close, with the objects of corpus:page:"Three Part Probe Document" (the Document, one OnQueryClosePage, three parts with
    /// a one-field SubPageLink, no control trigger) and corpus:page:"Three Part Probe Part" (the ListPart, one
    /// OnQueryClosePage, one control trigger: the OnValidate of Payload that raises, corpus:page:"Three Part Probe Part"), and the handler calls of
    /// corpus:"PAG ModalThreeDraftPa Tests"/InvokeFailure.
    fn three_draft_parts_close_pinned(&self, st: &St, parts: &[St], error: &Signal) -> bool {
        use super::pinned_shape::{TestCall, TreeCall, table_code};
        use al_builtins::page_op::PageMethod;
        let Signal::Error(error) = error else { return false };
        if error.code != "TestValidation" {
            return false;
        }
        let host = st.borrow();
        let engine = self.engine();
        let object = host.object as usize;
        if host.lookup
            || host.modal_run != ModalRun::Variable
            || host.tree_calls_unknown
            || engine.object_facts[object].page_type != Some(ir::PageType::Document)
        {
            return false;
        }
        let [first, second, third] = parts else { return false };
        let part_object = first.borrow().object;
        let shape = |state: &St| {
            let object = state.borrow().object as usize;
            let page = page_of(&engine, state);
            page.triggers.len() == 1
                && page.triggers[0].0 == "onqueryclosepage"
                && page.extensions.is_empty()
                && page.ext_triggers.is_empty()
                && !engine.events.any_subscriber_of(object)
                && table_code(&engine, self.page_rec(state).borrow().table as usize) == Some((Vec::new(), false))
        };
        drop(host);
        if !shape(st)
            || !shape(first)
            || !engine.object_facts[part_object as usize]
                .page_type
                .as_ref()
                .is_some_and(|p| p.lower() == "listpart")
            || ![first, second, third].iter().all(|p| {
                let p = p.borrow();
                p.object == part_object && p.draft && !p.dirty
            })
        {
            return false;
        }
        let host = st.borrow();
        let page = page_of(&engine, st);
        let indices: Vec<_> = host.parts.iter().map(|(i, _)| *i).collect();
        let [a, b, c] = indices.as_slice() else { return false };
        if !indices.iter().all(|&i| {
            page.controls[i].part_link.as_ref().is_some_and(|link| {
                link.provider.is_none()
                    && link.view.is_none()
                    && matches!(link.entries.as_slice(), [ir::LinkEntry::Field(..)])
            })
        }) {
            return false;
        }
        let [
            new_a,
            new_b,
            new_c,
            TreeCall {
                part: Some(part),
                call: TestCall::Write(field),
                failed: true,
                ..
            },
        ] = host.tree_calls.as_slice()
        else {
            return false;
        };
        let new_on = |step: &TreeCall, index| {
            step.part == Some(index) && step.call == TestCall::Page(PageMethod::New) && !step.failed && !step.no
        };
        if !new_on(new_a, *a) || !new_on(new_b, *b) || !new_on(new_c, *c) || *part != *a {
            return false;
        }
        let part_page = page_of(&engine, first);
        let control = &part_page.controls[*field];
        // The only control triggers: the OnValidate of the written part control.
        let only_written_validate = part_page.controls.iter().enumerate().all(|(i, c)| {
            if i == *field {
                matches!(c.triggers.as_slice(), [(name, _)] if name == "onvalidate")
            } else {
                c.triggers.is_empty()
            }
        }) && page.controls.iter().all(|c| c.triggers.is_empty());
        only_written_validate
            && first.borrow().trigger_errors.iter().any(|(index, message)| {
                *index == *field
                    && error.message
                        == format!("Validation error for Field: {},  Message = '{}'", control.name, message)
            })
    }
}
