//! The order in which a close asks and closes the open parts of a page (al-runner issue 11616), and what a refusal or an
//! error of a part does to that close. Entry points: `ask_parts_at_close`, called by `close_with`, and `close_route`, the
//! one condition of the measured routes.
//!
//! - Measured, assumption `part-close-order-last-first`: BC walks the layout from its end. The parts of the FactBoxes area
//!   are asked before those of the content area, each area last declared first, then the page, and closed in the same order.
//!   Per part: its trigger, its page extensions' triggers, its subscribers, always. The first part that answers false or
//!   raises ends the walk; no write is undone and nothing is swallowed.
//! - Every other close keeps the declared order, except the Card over no table (`no_source_host_part_close_order`).
//!
//! The close after an error of the ModalPageHandler is another walk, in `modal_close_outside_lookup.rs`.

mod order_unseen;

use super::modal_close_outside_lookup::{PAGE_TYPES, is_empty_error, run_form_measured};
use super::page_run_close::{PageRunClose, PageRunPhase};
use super::platform_close::action_value;
use super::state::{ModalRun, PageMode, veto_error};
use super::*;
use crate::ui::UiKind;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::AlError;

/// Who asks the close, as `close_with` knows it.
pub(in crate::pages) struct CloseAsked<'a> {
    pub action: &'a str,
    pub via_action: bool,
    pub test_close: bool,
    /// The close before this one was a measured OK that a false answer refused (`CloseOutcome::close_started`).
    pub after_refused_ok: bool,
    pub page_run: Option<PageRunClose>,
}

impl CloseAsked<'_> {
    /// An `OK().Invoke()` of the test or its handler, which a lookup answers with LookupOK (corpus-pr2401:"LT MX Close Events A"/HTNN_LTNN_LTNN_Ok_VarAct, corpus-pr2401:"LT MX Close Events A"/HTNN_LTNN_LTNN_Ok_VarLookupAct).
    fn by_ok(&self) -> bool {
        self.via_action && !self.test_close && matches!(self.action, "OK" | "LookupOK")
    }

    /// The platform's close after that OK was refused (corpus-pr2401:"LT MX Close Events B"/LH2_Var_Ok_RPage, corpus-pr2401:"LT MX Close Events B"/LH2_VarLookup_Ok_RPage).
    fn by_platform_after_refused_ok(&self) -> bool {
        self.after_refused_ok && !self.via_action && !self.test_close && matches!(self.action, "OK" | "LookupCancel")
    }

    /// `TestPage.Close()`.
    fn by_test_close(&self) -> bool {
        self.test_close && !self.via_action
    }
}

/// The measured close routes. The cells are in corpus PR 2985, codeunit "LT MXR Close Routes", and for `ModalOk` also in
/// corpus PR 2401.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Route {
    /// A page run modally that its ModalPageHandler answers with OK.
    ModalOk,
    /// `Close()` or `OK().Invoke()` of a page the test opened itself, or that page left open at the test's end.
    TestOpened,
    /// A Page.Run page with a PageHandler: it invokes OK, calls Close(), or returns.
    PageRun,
}

impl Session {
    /// The PageType of `page`; a page that declares none is a Card.
    fn declared_page_type(&self, page: &St) -> &str {
        let object = page.borrow().object as usize;
        match self.engine.object_facts[object].page_type_lower() {
            "" => "card",
            other => other,
        }
    }

    /// The measured route of this close of `st`, `parts` its open parts; `None` for every other host, run form, action or
    /// part, which keep the earlier order.
    fn close_route(&self, st: &St, parts: &[St], asked: &CloseAsked) -> Option<Route> {
        let page_type = |page: &St| self.declared_page_type(page);
        let part_kinds_measured = parts
            .iter()
            .all(|part| matches!(page_type(part), "listpart" | "cardpart") && part.borrow().parts.is_empty());
        let has_source = self.has_source(st);
        let host = st.borrow();
        if !part_kinds_measured || host.host.is_some() || !host.hidden_parts.is_empty() || self.is_request_page(st) {
            return None;
        }
        if host.modal {
            // `TestField.Lookup()` over a TableRelation (corpus-pr2401:"LT MX Close Events B"/LH2_Field_Ok_RPage).
            let field_lookup =
                (host.modal_run, host.lookup, host.lookup_kind) == (ModalRun::Other, true, LookupKind::Relation);
            // `Page.RunModal(0, Rec)` with its result used, on the table's lookup page (corpus PR 2985: "LT MXS Close Matrix" Run0_*).
            let table_lookup = (host.modal_run, host.lookup, host.lookup_kind)
                == (ModalRun::Static, true, LookupKind::StaticRunModal)
                && host.lookup_page_from_table
                && host.static_run_record_only;
            let host_measured = page_type(st) == "card" || (has_source && PAGE_TYPES.contains(&page_type(st)));
            let list_lookup = has_source && page_type(st) == "list" && (field_lookup || table_lookup);
            let run_measured = host_measured && (run_form_measured(&host) || list_lookup);
            let by_ok = asked.by_ok() || asked.by_platform_after_refused_ok();
            return (by_ok && run_measured).then_some(Route::ModalOk);
        }
        if !has_source {
            return None;
        }
        let test_ok = asked.by_ok() && asked.action == "OK";
        if let Some(run) = host.page_run {
            // corpus PR 2985: Card_PageRun_Ok, _Close, _HandlerReturns and the same three of the List.
            let by_handler = run.phase == PageRunPhase::Open && (test_ok || asked.by_test_close());
            let returned = run.phase == PageRunPhase::Returned && !asked.via_action && !asked.test_close;
            return (matches!(page_type(st), "card" | "list") && (by_handler || returned)).then_some(Route::PageRun);
        }
        if !host.opened_by_test {
            return None;
        }
        // corpus PR 2985: "LT MXS Close Matrix" Close_*, TClose_* and TestOk_*, each page type in each open mode. BC does
        // not open a Worksheet with OpenNew, so that close keeps the earlier order.
        let host_measured = match host.mode {
            PageMode::Edit | PageMode::View => PAGE_TYPES.contains(&page_type(st)),
            PageMode::New => matches!(page_type(st), "card" | "list" | "document" | "listplus"),
        };
        (host_measured && (test_ok || asked.by_test_close())).then_some(Route::TestOpened)
    }

    /// Whether a refusal of a part on `route` ends the close as measured, by its trigger or a subscriber. No page type, part
    /// kind, area or open mode changes it (corpus PR 2985: "LT MXS Close Matrix" *_R, *_V, *_TS).
    fn part_refusal_measured(route: Option<Route>) -> bool {
        matches!(route, Some(Route::ModalOk | Route::TestOpened))
    }

    /// Whether the error `e` of a part on `route` ends the close as measured: as a refusal does, whether the trigger or a
    /// subscriber raised it, whatever the trigger answered and also for `Error('')` (corpus PR 2985: *_TS, *_TE, *_SA, *_EA,
    /// *_SR, *_ER). No cell has a Confirm or Message statement without a handler at the OK of a test-opened page.
    fn part_raise_measured(&self, route: Option<Route>, asked: &CloseAsked, e: &AlError) -> bool {
        let test_ok = route == Some(Route::TestOpened) && asked.by_ok();
        Self::part_refusal_measured(route) && !(test_ok && self.unhandled_statement(e))
    }

    /// `e` is a Confirm or Message statement that no handler answered.
    fn unhandled_statement(&self, e: &AlError) -> bool {
        self.unhandled_ui_is(e, UiKind::Confirm) || self.unhandled_ui_is(e, UiKind::Message)
    }

    /// Puts the open `parts` of `st` into the order the close asks and closes them, and asks each one with the action None.
    /// `false`: a part refused or raised, the page stays open.
    pub(in crate::pages) fn ask_parts_at_close(
        &mut self,
        st: &St,
        parts: &mut [St],
        asked: &CloseAsked,
    ) -> Result<bool, Signal> {
        let route = self.close_route(st, parts, asked);
        if route == Some(Route::ModalOk) && asked.by_ok() {
            st.borrow_mut().close.measured_ok_asks();
        }
        if route.is_some() {
            // The walk goes from the end of the layout: the content area comes before the FactBoxes area, whatever the source
            // declares first (corpus PR 2985: FactBoxFirst_ModalOk, FactBoxFirst_OpenEdit_Close).
            let mut ordered = parts.to_vec();
            ordered.sort_by_key(|part| self.part_in_factboxes(st, part));
            ordered.reverse();
            if self.main_close_order_differs(st, parts, &ordered) && !self.part_order_unseen(parts) {
                assume(Assumption::PartCloseOrderLastFirst);
            }
            parts.clone_from_slice(&ordered);
        } else {
            self.no_source_host_part_close_order(st, parts)?;
        }
        let modal = st.borrow().modal;
        for part in parts.iter() {
            if !part.borrow().parts.is_empty() {
                return unsupported("closing a host whose part page has parts of its own (close order not pinned)");
            }
            let refused = match self.query_close_answer(part, vec![action_value("None")]) {
                // The second arm: the platform closes a modal page its refused forced close left (`forced_close_events.rs`,
                // cells CM1pq_h, CM2pq_h, DocM1pq_h, DocM2pq_h; other error kinds G_CM*pq_{get,fe,div}_h).
                Err(Signal::Error(e))
                    if self.part_raise_measured(route, asked, &e)
                        || modal && !asked.via_action && self.is_kept_page_error(st, &e) =>
                {
                    st.borrow_mut().close.part_error_ends_ok(false);
                    return self.part_close_raised(st, e, asked);
                }
                Err(Signal::Error(_)) => {
                    return unsupported("an error in a part's OnQueryClosePage (not pinned)");
                }
                other => other? == Some(false),
            };
            let mut serves = Self::part_refusal_measured(route);
            // A part is asked as the page is: the subscribers run after a trigger that refused, too.
            let after_refusal = refused && serves && self.query_close_subscribed(part);
            if after_refusal {
                assume(Assumption::PartCloseOrderLastFirst);
            }
            let mut vetoed = false;
            if !refused || after_refusal {
                match self.page_event(part, "onqueryclosepageevent", Some(true), None) {
                    Ok(allowed) => vetoed = !allowed,
                    Err(Signal::Error(e)) if self.part_raise_measured(route, asked, &e) => {
                        // Error('') after a trigger's false answer shows nothing, so that answer is what ended the OK.
                        if !(refused && is_empty_error(&e)) {
                            st.borrow_mut().close.part_error_ends_ok(refused);
                        }
                        return self.part_close_raised(st, e, asked);
                    }
                    // An unmeasured error after the refusal: the close answers as it does without the subscribers.
                    Err(Signal::Error(_)) if refused => serves = false,
                    Err(other) => return Err(other),
                }
            }
            if !refused && !vetoed {
                continue;
            }
            // A modal page whose part's own OnQueryClosePage answers false is refused like the host's own veto, and the host
            // is not asked (pages/triggers/PageModalQueryCloseVeto.al:530 RP_ListWithFactBox_PartVetoes_HostAllows:
            // `part_noinvoke_hostcount` 0, None, FormCloseNotAllowed).
            if !(serves || modal && refused) {
                return unsupported("a part's OnQueryClosePage that refuses the close (not pinned)");
            }
            // corpus-pr2401:"LT MX Close Events A"/HTNN_LTBN_LTBN_Ok_VarAct_V2LTBN
            if !refused || !modal {
                assume(Assumption::PartCloseOrderLastFirst);
            }
            self.refuse_veto_after_previous_on_top_row(st)?;
            if !modal {
                self.refuse_relation_close_veto(st)?;
                // corpus PR 2985: RefusedClose_LastError, RefusedOk_LastError.
                self.replace_last_error(veto_error());
            }
            let mut s = st.borrow_mut();
            s.close.vetoed_by_part();
            if route == Some(Route::ModalOk) && !refused {
                s.close.part_error_ends_ok(false);
            }
            return Ok(false);
        }
        Ok(true)
    }

    /// An error `e` a part's OnQueryClosePage or its subscriber raised ends the walk. A Confirm or a Message statement no
    /// handler answers comes out as it is; every other error is shown as the page's own is (corpus PR 2985:
    /// SubscriberConfirm_NoHandler, SubscriberRaises_MessageHandler).
    fn part_close_raised(&mut self, st: &St, mut e: Box<AlError>, asked: &CloseAsked) -> Result<bool, Signal> {
        assume(Assumption::PartCloseOrderLastFirst);
        let test_ok = asked.by_ok();
        let modal = st.borrow().modal;
        // Error('') is shown to nobody and stays the last error (corpus PR 2985, "LT MXE Caught Raise": Card_RN_No,
        // List_AN_No, CardClose_RN_No). A test-opened page stays open after its OK, so the parts are asked again at the next
        // close (CardOk_RN_No; "LT MXS Close Matrix" TestOk_TE).
        if is_empty_error(&e) {
            st.borrow_mut().close.refused_by_error(&e.code);
            self.hold_error(*e)?;
            if modal {
                st.borrow_mut().close.part_raise_shown();
            }
            return Ok(false);
        }
        let raised = if self.unhandled_statement(&e) {
            st.borrow_mut().close.refused_by_error(&e.code);
            e.code = "TestWrapped".into();
            e
        } else {
            match self.show_query_close_error(st, e, asked.page_run) {
                // The page stays open and a test-opened page's OK returns (corpus PR 2985: "LT MXS Close Matrix" TestOk_TS_MH, TestOk_SA_MH, TestOk_SR_MH).
                Ok(_) => {
                    // The platform's close after a modal OK refused by the raise asks in the same order, and raises
                    // again (corpus PR 2985, "LT MXR Close Routes", RaiseAfterRefusal_ModalOk).
                    if modal {
                        st.borrow_mut().close.part_raise_shown();
                    }
                    return Ok(false);
                }
                // At a test's OK the code is wrapped (corpus PR 2985: SubscriberRaises_Ok_NoHandler; at a modal OK the
                // standalone app of runner issue 11616).
                Err(Signal::Error(mut shown)) if test_ok && shown.code == "MissingUIHandler" => {
                    shown.code = "TestWrapped:MissingUIHandler".into();
                    shown
                }
                Err(Signal::Error(shown)) => shown,
                Err(other) => return Err(other),
            }
        };
        // The error reached the ModalPageHandler: its page is closed and nothing is asked again, whatever the handler does
        // next. A handler that catches the error and returns gives RunModal the action of its OK (corpus PR 2985,
        // "LT MXE Caught Raise": Card_S_AN_return, List_S_AN_return, CardLookup_S_A1_return), but the row of a lookup is not
        // taken ("LT MXS Close Matrix" Field_TS, Run0_TS). A test-opened page is closed too (TestOk_TS).
        if test_ok {
            self.mark_closed(st);
            if modal {
                st.borrow_mut().result = Some(asked.action.to_string());
                st.borrow_mut().close.part_raise_closed();
            }
        }
        Err(Signal::Error(raised))
    }

    /// A subscriber listens to the OnQueryClosePageEvent of page `st`.
    fn query_close_subscribed(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        self.engine().events.is_subscribed(object, "onqueryclosepageevent")
    }
}
