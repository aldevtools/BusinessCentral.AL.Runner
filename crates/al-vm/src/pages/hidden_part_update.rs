//! `CurrPage.Update` of a part without a source table that is hidden when it asks does nothing a test can see: it runs no
//! trigger and changes no value, whether the part was shown before or not (26 cells on a local Business Central container,
//! corpus test pending; the OpenView/OpenEdit/trapped base cells are the Hidden_* cells of corpus PR 3086; al-runner issue
//! 10372). Served under assumption `hidden-part-update`.
//!
//! The rule applies to an ask that no measured cell or shape of `no_source_part_pins.rs` serves, on a direct part of the
//! top-level host, from an action (a host row trigger rerun after it included), on a host the test opened with OpenView or
//! OpenEdit or trapped from a `Page.Run` with a record. These keep the refusal: a part visible at the ask, a `Visible`
//! expression that calls a procedure (not measured), a host `CurrPage.Update` or `SaveRecord` beside the ask, RunModal,
//! OpenNew, a page with a Provider link. Entry points: `hidden_part_ask`, `hidden_ask_action_starts`,
//! `refuse_host_ask_beside_hidden_part`.

use super::gotokey_find::calls_a_procedure;
use super::no_source_part_pins::Route;
use super::page_run_close::PageRunCall;
use super::*;

const REFUSAL: &str = "CurrPage.Update of a hidden part without a source table beside a CurrPage.Update or SaveRecord of its \
     host: no cell of testpage/parts/NoSrcPartOwnUpdate.al measures it (al-runner issue 10372)";

/// What a host remembers for this rule about the action that runs.
#[derive(Default, PartialEq)]
pub struct HiddenAsk {
    /// The host's `updates_asked` and `saves_asked` when the running action started.
    asks_at_start: (u32, u32),
    /// This rule served a part's ask in the running action.
    served: bool,
}

impl Session {
    /// An action of page `st` starts.
    pub(super) fn hidden_ask_action_starts(&self, st: &St) {
        let mut s = st.borrow_mut();
        s.hidden_ask = HiddenAsk {
            asks_at_start: (s.updates_asked, s.saves_asked),
            served: false,
        };
    }

    /// The host `st` asks for `CurrPage.Update` or `SaveRecord` itself: not beside a part's ask this rule served.
    pub(super) fn refuse_host_ask_beside_hidden_part(&self, st: &St) -> Result<(), Signal> {
        let s = st.borrow();
        if s.running_action.is_some() && s.hidden_ask.served {
            return unsupported(REFUSAL);
        }
        Ok(())
    }

    /// Whether the `Visible` expression of control `idx` of `st`, or of a group around it, calls a procedure.
    fn visible_calls_procedure(&self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let controls = &page_of(&engine, st).controls;
        std::iter::successors(Some(idx), |&i| controls[i].parent).any(|i| {
            let (owner, routine) = match self.control_expression_prop(st, i, "visible") {
                Some(ir::PropVal::Routine(r)) => (controls[i].owner.unwrap_or(object), r),
                Some(ir::PropVal::Ext(e, r)) => (e, r),
                _ => return false,
            };
            calls_a_procedure(engine.program.objects[owner].routines[routine].body.stmts())
        })
    }

    /// Whether `part`'s ask is the measured one: a direct part of `host` that is hidden now, asked from an action of a host
    /// on a measured route with no Update or SaveRecord of its own. Serves it: nothing happens.
    pub(super) fn hidden_part_ask(&mut self, part: &St, host: &St) -> Result<bool, Signal> {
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
        if self.visible_calls_procedure(host, idx) || self.control_visible(host, idx)? {
            return Ok(false);
        }
        host.borrow_mut().hidden_ask.served = true;
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::HiddenPartUpdate);
        Ok(true)
    }
}
