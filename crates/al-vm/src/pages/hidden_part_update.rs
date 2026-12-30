//! `CurrPage.Update` of a part without a source table that a Visible expression hid at open and that was never shown does
//! nothing a test can see (corpus PR 3086, the Hidden_* cells of testpage/parts/NoSrcPartOwnUpdate.al; al-runner issue
//! 10372): no trigger of the part or the host runs, and the part keeps its text. Served under assumption
//! `hidden-never-shown-part-update`.
//!
//! The rule applies to an ask that no measured cell or shape of `no_source_part_pins.rs` serves, on a direct part of the
//! top-level host, from an action (a host row trigger rerun after it included), on a host the test opened with OpenView or
//! OpenEdit or trapped from a `Page.Run` with a record. Not measured, so these keep the refusal: a host `CurrPage.Update` or
//! `SaveRecord` beside the ask, a part first shown inside the asking action, a part shown before, RunModal, OpenNew, a page
//! with a Provider link. Entry points: `hidden_never_shown_ask`, `hidden_ask_action_starts`, `hidden_ask_action_ends`,
//! `refuse_host_ask_beside_hidden_part`, `note_sourceless_part_shown`.

use super::no_source_part_pins::Route;
use super::page_run_close::PageRunCall;
use super::*;

const REFUSAL: &str = "CurrPage.Update of a hidden part without a source table beside a CurrPage.Update or SaveRecord of its \
     host, or with the part shown inside the same action: no cell of testpage/parts/NoSrcPartOwnUpdate.al measures it \
     (al-runner issue 10372)";

/// What a page remembers for this rule: a host about the action that runs, a part about itself.
#[derive(Default)]
pub struct HiddenAsk {
    /// The host's `updates_asked` and `saves_asked` when the running action started.
    asks_at_start: (u32, u32),
    /// The controls of the parts whose ask the running action was served by this rule.
    served: Vec<usize>,
    /// On a part without a source table: its Visible expression has been true at one of the times the runner looks (the
    /// refills of the host, the start and the end of its actions).
    shown: bool,
}

impl HiddenAsk {
    pub(crate) fn is_new(&self) -> bool {
        self.asks_at_start == (0, 0) && self.served.is_empty() && !self.shown
    }
}

impl Session {
    /// Notes on a hidden part without a source table that it is visible now (control `idx` of `host`).
    pub(super) fn note_sourceless_part_shown(&mut self, host: &St, idx: usize, part: &St) -> Result<(), Signal> {
        if !self.has_source(part) && self.control_visible(host, idx)? {
            part.borrow_mut().hidden_ask.shown = true;
        }
        Ok(())
    }

    fn note_hidden_sourceless_parts_shown(&mut self, host: &St) -> Result<(), Signal> {
        let hidden = host.borrow().hidden_parts.clone();
        for (idx, part) in hidden {
            self.note_sourceless_part_shown(host, idx, &part)?;
        }
        Ok(())
    }

    /// An action of page `st` starts.
    pub(super) fn hidden_ask_action_starts(&mut self, st: &St) -> Result<(), Signal> {
        self.note_hidden_sourceless_parts_shown(st)?;
        let mut s = st.borrow_mut();
        s.hidden_ask.asks_at_start = (s.updates_asked, s.saves_asked);
        s.hidden_ask.served.clear();
        Ok(())
    }

    /// The action of page `st` ran to its end: a part whose ask was served must not have been shown by it.
    pub(super) fn hidden_ask_action_ends(&mut self, st: &St) -> Result<(), Signal> {
        self.note_hidden_sourceless_parts_shown(st)?;
        let served = std::mem::take(&mut st.borrow_mut().hidden_ask.served);
        for idx in served {
            if self.control_visible(st, idx)? {
                return unsupported(REFUSAL);
            }
        }
        Ok(())
    }

    /// The host `st` asks for `CurrPage.Update` or `SaveRecord` itself: not beside a part's ask this rule served.
    pub(super) fn refuse_host_ask_beside_hidden_part(&self, st: &St) -> Result<(), Signal> {
        let s = st.borrow();
        if s.running_action.is_some() && !s.hidden_ask.served.is_empty() {
            return unsupported(REFUSAL);
        }
        Ok(())
    }

    /// Whether `part`'s ask is the measured one: a direct part of `host` that is hidden and was never shown, asked from an
    /// action of a host on a measured route with no Update or SaveRecord of its own. Serves it: nothing happens.
    pub(super) fn hidden_never_shown_ask(&mut self, part: &St, host: &St) -> Result<bool, Signal> {
        let route = matches!(
            Self::no_source_part_route(host),
            Some(Route::View | Route::Edit | Route::Trapped(PageRunCall::StaticWithRecord))
        );
        let found = {
            let h = host.borrow();
            h.hidden_parts
                .iter()
                .find(|(_, c)| Rc::ptr_eq(c, part))
                .map(|(idx, _)| *idx)
                .filter(|_| h.running_action.is_some() && h.control_onvalidate.is_none())
                .filter(|_| h.hidden_ask.asks_at_start == (h.updates_asked, h.saves_asked))
        };
        let Some(idx) = found.filter(|_| route && !self.page_has_provider_link(host)) else {
            return Ok(false);
        };
        let shown_before = {
            let p = part.borrow();
            p.seen_visible || p.hidden_ask.shown
        };
        if shown_before || self.control_visible(host, idx)? {
            return Ok(false);
        }
        host.borrow_mut().hidden_ask.served.push(idx);
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::HiddenNeverShownPartUpdate);
        Ok(true)
    }
}
