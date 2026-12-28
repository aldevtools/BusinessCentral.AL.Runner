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

use super::modal_close_outside_lookup::{is_empty_error, run_form_measured};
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
    /// A page the test opened itself: `Close()` or `OK().Invoke()`.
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
            let run_measured = match (page_type(st), has_source) {
                ("card", _) => run_form_measured(&host),
                ("list", true) => run_form_measured(&host) || field_lookup,
                _ => false,
            };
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
        // corpus PR 2985: <Type>_OpenEdit_Close, _OpenView_Close, _OpenNew_Close and <Type>_Open{Edit,View}_Ok.
        let close = asked.by_test_close()
            && matches!(
                (page_type(st), host.mode),
                ("card", PageMode::Edit | PageMode::View | PageMode::New)
                    | ("list", PageMode::Edit | PageMode::View)
                    | ("document" | "listplus" | "worksheet", PageMode::Edit)
            );
        let ok =
            test_ok && matches!(page_type(st), "card" | "list") && matches!(host.mode, PageMode::Edit | PageMode::View);
        (host.opened_by_test && (close || ok)).then_some(Route::TestOpened)
    }

    /// Whether an error a part raises on `route` is measured and served: a Card host, which the test opened with OpenEdit or
    /// ran modally (corpus PR 2985: SubscriberRaises_*, TriggerRaises_*). A Page.Run page keeps the earlier answer.
    fn part_raise_measured(&self, st: &St, route: Route) -> bool {
        self.declared_page_type(st) == "card"
            && match route {
                Route::ModalOk => true,
                Route::TestOpened => st.borrow().mode == PageMode::Edit,
                Route::PageRun => false,
            }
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
        let host_raise_measured = route.is_some_and(|route| self.part_raise_measured(st, route));
        let modal = st.borrow().modal;
        for part in parts.iter() {
            if !part.borrow().parts.is_empty() {
                return unsupported("closing a host whose part page has parts of its own (close order not pinned)");
            }
            // The part kinds with a cell: a raise and a refusal from a ListPart in the content area (corpus PR 2985:
            // SubscriberRaises_MessageHandler, VetoSubscriber1_Close), a refusal also from a ListPart in the FactBoxes area
            // (Box_Veto_Close) and from a CardPart in the content area (CardPart_Veto_Close).
            let list_part = self.declared_page_type(part) == "listpart";
            let in_factboxes = self.part_in_factboxes(st, part);
            let raise_measured = host_raise_measured && list_part && !in_factboxes;
            let modal_list_part = route == Some(Route::ModalOk) && list_part && !in_factboxes;
            let refused = match self.query_close_answer(part, vec![action_value("None")]) {
                Err(Signal::Error(e)) if raise_measured && !is_empty_error(&e) => {
                    return self.part_close_raised(st, e, asked, false);
                }
                Err(Signal::Error(_)) => {
                    return unsupported("an error in a part's OnQueryClosePage (not pinned)");
                }
                other => other? == Some(false),
            };
            // The measured rule applies to this part. A CardPart or a FactBox part whose subscriber refuses the test's own OK
            // of a test-opened or Page.Run page has no cell, and neither has a refusing CardPart in the FactBoxes area.
            let mut serves = matches!(route, Some(Route::ModalOk | Route::TestOpened))
                && (list_part || !in_factboxes)
                && (refused || route == Some(Route::ModalOk) || !asked.by_ok() || (list_part && !in_factboxes));
            // A part is asked as the page is: the subscribers run after a trigger that refused, too.
            let after_refusal = refused && serves && self.query_close_subscribed(part);
            if after_refusal {
                assume(Assumption::PartCloseOrderLastFirst);
            }
            // A raise after the trigger refused is measured on every served host and part kind, not only where a raise
            // after an allowing trigger is (corpus PR 2985, "LT MXR Close Routes", the RaiseAfterRefusal tests);
            // at the test's OK only on a page opened for editing.
            let raises_after_refusal = after_refusal && (modal || !asked.by_ok() || st.borrow().mode == PageMode::Edit);
            let mut vetoed = false;
            if !refused || after_refusal {
                match self.page_event(part, "onqueryclosepageevent", Some(true), None) {
                    Ok(allowed) => vetoed = !allowed,
                    Err(Signal::Error(e)) if (raise_measured || raises_after_refusal) && !is_empty_error(&e) => {
                        return self.part_close_raised(st, e, asked, refused);
                    }
                    // Error('') is shown to nobody and stays the last error: a modal Card and List and TestPage.Close
                    // (corpus PR 2985, "LT MXE Caught Raise": Card_RN_No, List_AN_No, CardClose_RN_No). The OK of a
                    // test-opened page asks once more (CardOk_RN_No), which this close cannot do.
                    Err(Signal::Error(e))
                        if is_empty_error(&e)
                            && (modal || !asked.by_ok())
                            && (raise_measured || raises_after_refusal || modal_list_part) =>
                    {
                        assume(Assumption::PartCloseOrderLastFirst);
                        st.borrow_mut().close.refused_by_error(&e.code);
                        self.hold_error(*e)?;
                        if modal {
                            st.borrow_mut().close.part_raise_shown();
                        }
                        return Ok(false);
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
                self.last_error = veto_error();
            }
            st.borrow_mut().close.vetoed_by_part();
            return Ok(false);
        }
        Ok(true)
    }

    /// An error `e` a part's OnQueryClosePage or its subscriber raised ends the walk. A Confirm or a Message statement no
    /// handler answers comes out as it is; every other error is shown as the page's own is (corpus PR 2985:
    /// SubscriberConfirm_NoHandler, SubscriberRaises_MessageHandler).
    fn part_close_raised(
        &mut self,
        st: &St,
        mut e: Box<AlError>,
        asked: &CloseAsked,
        refused: bool,
    ) -> Result<bool, Signal> {
        assume(Assumption::PartCloseOrderLastFirst);
        let test_ok = asked.by_ok();
        let unshown = e.clone();
        let modal = st.borrow().modal;
        let raised = if self.unhandled_ui_is(&e, UiKind::Confirm) || self.unhandled_ui_is(&e, UiKind::Message) {
            st.borrow_mut().close.refused_by_error(&e.code);
            e.code = "TestWrapped".into();
            e
        } else {
            match self.show_query_close_error(st, e, asked.page_run) {
                // At the OK of a test-opened page BC fails the test with the error although a MessageHandler took the
                // message (runner issue 11616), which this close cannot do: the earlier answer stays, not run after a
                // refusal, else the error as it comes.
                Ok(_) if test_ok && !modal && refused => {
                    return unsupported("a part's OnQueryClosePage that refuses the close (not pinned)");
                }
                Ok(_) if test_ok && !modal => return Err(Signal::Error(unshown)),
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
        // "LT MXE Caught Raise": Card_S_AN_return, List_S_AN_return, CardLookup_S_A1_return).
        if modal && test_ok {
            self.mark_closed(st);
            st.borrow_mut().result = Some(asked.action.to_string());
        }
        Err(Signal::Error(raised))
    }

    /// A subscriber listens to the OnQueryClosePageEvent of page `st`.
    fn query_close_subscribed(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        self.engine().events.is_subscribed(object, "onqueryclosepageevent")
    }
}
