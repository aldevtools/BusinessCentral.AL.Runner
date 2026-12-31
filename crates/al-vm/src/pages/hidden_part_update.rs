//! `CurrPage.Update` of a part without a source table that is hidden when it asks does nothing a test can see: it runs no
//! trigger, changes no value and leaves nothing a later step reads, whether the part was shown before or not (al-runner
//! issue 10372). The OpenView/OpenEdit/trapped base cells are the Hidden_* cells of corpus PR 3086; the other measured
//! cells are corpus PR 3098, "USP Source-less Part Tests" and "USPM Host Move Tests", and, beside a part linked through
//! `Provider`, "HPV Tests" (corpus PR 3086) and "HPB Tests" (corpus PR 3132). Served under assumption
//! `hidden-part-update`.
//!
//! The rule applies to an ask that no measured cell or shape of `no_source_part_pins.rs` serves, on a direct part of the
//! top-level host, from an action (a host row trigger rerun after it and a control's OnDrillDown included), on a host the
//! test opened with OpenView or OpenEdit or trapped from a `Page.Run` with a record. Beside another part linked through
//! `Provider` it also applies from the OnValidate of a host control on a page variable (OpenView or OpenEdit), and not on a
//! trapped host: there the runner runs the host's row triggers fewer times after the action than the "HPV Tests" cells.
//! These keep the refusal: a part visible at the ask, a `Visible` expression that calls a procedure (not measured), a host
//! `CurrPage.Update` or `SaveRecord` beside the ask, RunModal, OpenNew, an asking part that is linked through `Provider`
//! itself. Entry points: `hidden_part_update_does_nothing`, `hidden_ask_action_starts`, `hidden_ask_validate_starts`,
//! `refuse_host_ask_beside_hidden_part`.

use super::gotokey_find::calls_a_procedure;
use super::no_source_part_pins::Route;
use super::page_run_close::PageRunCall;
use super::*;

const REFUSAL: &str = "CurrPage.Update of a hidden part without a source table beside a CurrPage.Update or SaveRecord of its \
     host: no cell of testpage/parts/NoSrcPartOwnUpdate.al measures it (al-runner issue 10372)";

/// What a host remembers for this rule about the action or control OnValidate that runs.
#[derive(Default, PartialEq)]
pub struct HiddenAsk {
    /// The host's `updates_asked` and `saves_asked` when the running action started.
    asks_at_start: (u32, u32),
    /// The same counts when the running OnValidate of a page-variable control started; `None` for any other control.
    validate_start: Option<(u32, u32)>,
    /// This rule served a part's ask in the running action or OnValidate.
    served: bool,
}

impl HiddenAsk {
    /// The host asked for its own `CurrPage.Update` since the running action started; `updates_asked`: its count now.
    pub(super) fn host_asked_update(&self, updates_asked: u32) -> bool {
        self.asks_at_start.0 != updates_asked
    }
}

impl Session {
    /// An action of page `st` starts.
    pub(super) fn hidden_ask_action_starts(&self, st: &St) {
        let mut s = st.borrow_mut();
        s.hidden_ask = HiddenAsk {
            asks_at_start: (s.updates_asked, s.saves_asked),
            ..Default::default()
        };
    }

    /// The OnValidate of control `idx` of `st` starts. Only a base-page control on a page variable is measured
    /// (corpus-pr3132:"HPB Tests"/Hidden_BaseProvider_OpenEdit_FromValidate_UpdateFalse_Direct).
    pub(super) fn hidden_ask_validate_starts(&self, st: &St, idx: usize) {
        if st.borrow().running_action.is_some() {
            return;
        }
        let engine = self.engine();
        let control = &page_of(&engine, st).controls[idx];
        let variable = control.owner.is_none() && matches!(control.binding, ir::Binding::Var(_));
        let mut s = st.borrow_mut();
        s.hidden_ask.validate_start = variable.then_some((s.updates_asked, s.saves_asked));
        s.hidden_ask.served = false;
    }

    /// The host `st` asks for `CurrPage.Update` or `SaveRecord` itself: not beside a part's ask this rule served.
    pub(super) fn refuse_host_ask_beside_hidden_part(&self, st: &St) -> Result<(), Signal> {
        let s = st.borrow();
        if (s.running_action.is_some() || s.control_onvalidate.is_some()) && s.hidden_ask.served {
            return unsupported(REFUSAL);
        }
        Ok(())
    }

    /// Whether the part of control `idx` of `st` is linked through a `Provider`.
    fn has_provider(&self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        let control = &page_of(&engine, st).controls[idx];
        control.part_link.as_ref().is_some_and(|l| l.provider.is_some())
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

    /// Whether the `CurrPage.Update` that `part` asks for does nothing, decided before the ask records anything: a later
    /// step of the same action sees no refresh, save or kept view of it (`Update(true)` and the host's Next or Previous
    /// after it run the triggers they run without it). The measured cells and shapes of `no_source_part_pins.rs` go first.
    pub(super) fn hidden_part_update_does_nothing(&mut self, part: &St) -> Result<bool, Signal> {
        if self.host_move_running.is_some() || self.part_open_running || self.has_source(part) {
            return Ok(false);
        }
        let (host, _) = Self::tree_root(part);
        if Rc::ptr_eq(&host, part) || !host.borrow().open || self.no_source_part_measured(part, &host) {
            return Ok(false);
        }
        self.hidden_part_ask(part, &host)
    }

    /// The `Visible` of control `idx` of `st` now, read without handing the page's view back to the client: the trigger
    /// that runs keeps its per-field `SetAscending` (corpus:"SPR Tests"/Action_SetAscending_ReadInTheSameTrigger_IsDescending).
    fn visible_keeping_view(&mut self, st: &St, idx: usize) -> Result<bool, Signal> {
        let records = self.page_records(st);
        let bits: Vec<_> = records.iter().map(|r| r.borrow().field_descending).collect();
        let visible = self.control_visible(st, idx);
        for (record, bits) in records.iter().zip(bits) {
            record.borrow_mut().field_descending = bits;
        }
        visible
    }

    /// Whether `part`'s ask is the measured one: a direct part of `host` whose `Visible` is false now, asked from an action
    /// or a control's OnValidate of a host on a measured route with no Update or SaveRecord of its own. Serves it: nothing
    /// happens.
    fn hidden_part_ask(&mut self, part: &St, host: &St) -> Result<bool, Signal> {
        let trapped = match Self::no_source_part_route(host) {
            Some(Route::View | Route::Edit) => false,
            Some(Route::Trapped(PageRunCall::StaticWithRecord)) => true,
            _ => return Ok(false),
        };
        // Shown or hidden when the host opened: the live `Visible` below decides.
        let listed = Self::open_parts_with_hidden(host);
        let found = {
            let h = host.borrow();
            let validating = h.control_onvalidate.is_some();
            let start = match (h.running_action, validating) {
                (Some(_), false) => Some(h.hidden_ask.asks_at_start),
                (None, true) => h.hidden_ask.validate_start,
                _ => None,
            };
            listed
                .iter()
                .find(|(_, c)| Rc::ptr_eq(c, part))
                .map(|(idx, _)| (*idx, validating))
                .filter(|_| start == Some((h.updates_asked, h.saves_asked)))
        };
        // An asking part that is linked through `Provider` itself has no cell.
        let Some((idx, validating)) = found.filter(|&(idx, _)| !self.has_provider(host, idx)) else {
            return Ok(false);
        };
        // Beside a part linked through `Provider`: no equal cell on a trapped host. From a control's OnValidate: cells only
        // beside such a part (corpus-pr3132:"HPB Tests"/Hidden_BaseProvider_OpenView_FromValidate_UpdateFalse_Direct).
        let provider = self.page_has_provider_link(host);
        if (provider && trapped) || (validating && !provider) {
            return Ok(false);
        }
        if self.visible_calls_procedure(host, idx) || self.visible_keeping_view(host, idx)? {
            return Ok(false);
        }
        host.borrow_mut().hidden_ask.served = true;
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::HiddenPartUpdate);
        Ok(true)
    }
}
