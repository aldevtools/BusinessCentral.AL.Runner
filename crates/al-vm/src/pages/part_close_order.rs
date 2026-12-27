//! The order in which a close asks and closes the open parts of a page (al-runner issue 11616), and what a refusal of a part
//! does to that close. Entry points: `ask_parts_at_close`, called by `close_with`, and `modal_ok_close_measured`, the one
//! condition of the measured order.
//!
//! - Measured, assumption `part-close-order-last-first`: a page run modally that its ModalPageHandler answers with OK. The
//!   parts are asked last declared first, then the page, and closed in the same order. Per part: its trigger, its page
//!   extensions' triggers, its subscribers. A refusal of any of them ends the walk after that part. The close the platform
//!   asks after the refusal is the same walk.
//! - Every other close keeps the declared order, except the Card over no table (`no_source_host_part_close_order`).
//!
//! The close after an error of the ModalPageHandler is another walk, in `modal_close_outside_lookup.rs`.

use super::modal_close_outside_lookup::run_form_measured;
use super::platform_close::action_value;
use super::state::ModalRun;
use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// Who asks the close, as `close_with` knows it.
pub(in crate::pages) struct CloseAsked<'a> {
    pub action: &'a str,
    pub via_action: bool,
    pub test_close: bool,
    /// The close before this one was a measured OK that a false answer refused (`CloseOutcome::close_started`).
    pub after_refused_ok: bool,
}

impl CloseAsked<'_> {
    /// The handler's `OK().Invoke()`, which a lookup answers with LookupOK (corpus-pr2401:"LT MX Close Events A"/HTNN_LTNN_LTNN_Ok_VarAct, corpus-pr2401:"LT MX Close Events A"/HTNN_LTNN_LTNN_Ok_VarLookupAct).
    fn by_ok(&self) -> bool {
        self.via_action && !self.test_close && matches!(self.action, "OK" | "LookupOK")
    }

    /// The platform's close after that OK was refused (corpus-pr2401:"LT MX Close Events B"/LH2_Var_Ok_RPage, corpus-pr2401:"LT MX Close Events B"/LH2_VarLookup_Ok_RPage).
    fn by_platform_after_refused_ok(&self) -> bool {
        self.after_refused_ok && !self.via_action && !self.test_close && matches!(self.action, "OK" | "LookupCancel")
    }
}

impl Session {
    /// Whether this close of `st` is one whose part order is measured; `parts` are its open parts. The host is a Card over no
    /// table or a List over one, as in the cells. Any other host, run form or part keeps the earlier order.
    fn modal_ok_close_measured(&self, st: &St, parts: &[St], asked: &CloseAsked) -> bool {
        let engine = self.engine();
        let page_type = |page: &St| engine.object_facts[page.borrow().object as usize].page_type_lower();
        let host = st.borrow();
        // `TestField.Lookup()` over a TableRelation (corpus-pr2401:"LT MX Close Events B"/LH2_Field_Ok_RPage).
        let field_lookup =
            (host.modal_run, host.lookup, host.lookup_kind) == (ModalRun::Other, true, LookupKind::Relation);
        let run_measured = match (page_type(st), self.has_source(st)) {
            ("card", false) => run_form_measured(&host),
            ("list", true) => run_form_measured(&host) || field_lookup,
            _ => false,
        };
        (asked.by_ok() || asked.by_platform_after_refused_ok())
            && host.modal
            && run_measured
            && host.host.is_none()
            && host.hidden_parts.is_empty()
            && !self.is_request_page(st)
            && host
                .parts
                .iter()
                .all(|(idx, _)| !page_of(&engine, st).controls[*idx].factbox)
            && parts
                .iter()
                .all(|part| matches!(page_type(part), "listpart" | "cardpart") && part.borrow().parts.is_empty())
    }

    /// Puts the open `parts` of `st` into the order the close asks and closes them, and asks each one with the action None.
    /// `false`: a part refused, the page stays open.
    pub(in crate::pages) fn ask_parts_at_close(
        &mut self,
        st: &St,
        parts: &mut [St],
        asked: &CloseAsked,
    ) -> Result<bool, Signal> {
        let measured = self.modal_ok_close_measured(st, parts, asked);
        if measured && asked.by_ok() {
            st.borrow_mut().close.measured_ok_asks();
        }
        if measured {
            if self.main_close_order_not_last_first(st, parts) {
                assume(Assumption::PartCloseOrderLastFirst);
            }
            parts.reverse();
        } else {
            self.no_source_host_part_close_order(st, parts)?;
        }
        for part in parts.iter() {
            if !part.borrow().parts.is_empty() {
                return unsupported("closing a host whose part page has parts of its own (close order not pinned)");
            }
            let refused = match self.query_close_answer(part, vec![action_value("None")]) {
                Err(Signal::Error(_)) => {
                    return unsupported("an error in a part's OnQueryClosePage (not pinned)");
                }
                other => other? == Some(false),
            };
            // The subscribers of a part that refused itself run too (corpus PR 2401, ModalCloseEventsParts.al, the header);
            // an unmeasured close ends before them.
            if refused && measured && self.query_close_subscribed(part) {
                assume(Assumption::PartCloseOrderLastFirst);
            }
            let subscribers_allow =
                (!refused || measured) && self.page_event(part, "onqueryclosepageevent", Some(true), None)?;
            if !refused && subscribers_allow {
                continue;
            }
            // A modal page whose part's own OnQueryClosePage answers false is refused like the host's own veto, and the host
            // is not asked (pages/triggers/PageModalQueryCloseVeto.al:530 RP_ListWithFactBox_PartVetoes_HostAllows:
            // `part_noinvoke_hostcount` 0, None, FormCloseNotAllowed). A part's veto of a page not run modally is not pinned.
            if refused && st.borrow().modal || measured {
                if !refused {
                    // corpus-pr2401:"LT MX Close Events A"/HTNN_LTBN_LTBN_Ok_VarAct_V2LTBN
                    assume(Assumption::PartCloseOrderLastFirst);
                }
                self.refuse_veto_after_previous_on_top_row(st)?;
                st.borrow_mut().close.vetoed_by_part();
                return Ok(false);
            }
            return unsupported("a part's OnQueryClosePage that refuses the close (not pinned)");
        }
        Ok(true)
    }

    /// A subscriber listens to the OnQueryClosePageEvent of page `st`.
    fn query_close_subscribed(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        self.engine().events.is_subscribed(object, "onqueryclosepageevent")
    }
}
