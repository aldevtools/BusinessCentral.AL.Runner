//! What a linked ListPart reads between a test filter that left rows and the close of its lookup.
//!
//! After such a landing (`part_filter_find.rs` `linked_part_lands_at_start`, `PageState::filter_landed`) the part stands on the
//! first row and OnAfterGetRecord ran last for the last row of the load. BC leaves one read of the current row pending and runs
//! it at the first point that needs the row: OK, Cancel, the end or the error of the handler, or an action. The read is pending
//! exactly while the row the part stands on is not the row OnAfterGetRecord ran for last (`read_deferred_row`), so a move onto
//! that row leaves nothing. Entry points: `landed_parts_before_call` (each test call), `landed_parts_at_close`,
//! `landed_parts_after_write`,
//! `read_rows_filter_left` (handler error), `landed_part_after_own_action`, `landed_part_asks_forward`, `landed_part_on_first_row`.

use super::pinned_shape::TestCall;
use super::state::row_block::fills_a_load;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

impl Session {
    /// The parts of the page tree of `st` whose last landing was such a one.
    fn landed_parts(st: &St) -> Vec<St> {
        let (host, _) = Self::tree_root(st);
        let h = host.borrow();
        let parts = h.parts.iter().chain(h.hidden_parts.iter()).map(|(_, p)| p);
        parts.filter(|p| p.borrow().filter_landed).cloned().collect()
    }

    /// The landed parts run their pending read (corpus-pr2922:"LT R1B Call Tests" Call_Ok, Call_End, Call_Err). Answers the parts.
    pub(super) fn read_rows_filter_left(&mut self, st: &St) -> Result<Vec<St>, Signal> {
        let landed = Self::landed_parts(st);
        landed.iter().try_for_each(|part| self.read_deferred_row(part))?;
        Ok(landed)
    }

    /// The page closes with `action`: the pending read, then at a Cancel each read-only part reads its row once more, asked for with
    /// `=` where the part declares OnFindRecord (corpus-pr2922:"LT R1B Call Tests" Call_Cancel `CA[R1 F=:11 R1]`). A Cancel after a
    /// move other than `First()` is not measured and reads no more.
    pub(super) fn landed_parts_at_close(&mut self, st: &St, action: &str) -> Result<(), Signal> {
        let landed = self.read_rows_filter_left(st)?;
        if action == "Cancel" && Self::only_first_moved(st) {
            for part in &landed {
                if flag_denied(&self.engine(), part.borrow().object as usize, "Editable")?
                    && (!self.declares(part, "onfindrecord") || self.nav_find(part, "=")?)
                {
                    self.page_trigger(part, "onaftergetrecord", vec![])?;
                }
            }
        }
        Self::forget_landings(&landed);
        Ok(())
    }

    /// Whether the test made no move on the pages of `st` but `First()` since the host opened.
    fn only_first_moved(st: &St) -> bool {
        use PageMethod as M;
        let (host, _) = Self::tree_root(st);
        let h = host.borrow();
        let moved = |c: TestCall| matches!(c, TestCall::Page(M::Next | M::Previous | M::Last | M::GoToKey));
        !h.tree_calls_unknown && !h.tree_calls.iter().any(|c| moved(c.call))
    }

    fn forget_landings(parts: &[St]) {
        parts.iter().for_each(|p| p.borrow_mut().filter_landed = false);
    }

    /// The test's call `call` on the page of `st` starts. An action runs the pending read first. A call that is not measured
    /// (`call_keeps_pending_read`) runs it too, so the count of reads stays the one of a landing from `=><`, and ends the landing.
    pub(super) fn landed_parts_before_call(&mut self, st: &St, call: Option<TestCall>) -> Result<(), Signal> {
        let Some(call) = call else { return Ok(()) };
        if Self::landed_parts(st).is_empty() || self.call_keeps_pending_read(st, call)? {
            return Ok(());
        }
        let landed = self.read_rows_filter_left(st)?;
        if call != TestCall::Other(PageMethod::Invoke) {
            Self::forget_landings(&landed);
        }
        Ok(())
    }

    /// The `CurrPage.Update` calls of the page tree of `st` so far.
    pub(super) fn tree_updates(st: &St) -> u32 {
        let (host, _) = Self::tree_root(st);
        let root = host.borrow().updates_asked;
        root + Self::landed_parts(st)
            .iter()
            .map(|p| p.borrow().updates_asked)
            .sum::<u32>()
    }

    /// The test's SetValue `call` on the host is over: where it asked for `CurrPage.Update`, no cell measures the pending read,
    /// so the landing ends without one. `updates` is `tree_updates` before the call.
    pub(super) fn landed_parts_after_write(st: &St, call: Option<TestCall>, updates: u32) {
        if matches!(call, Some(TestCall::Write(_))) && st.borrow().host.is_none() && Self::tree_updates(st) != updates {
            Self::forget_landings(&Self::landed_parts(st));
        }
    }

    /// Whether `call` leaves the read pending: a value or property read, a filter, the call that closes the page, a move of the landed
    /// part and a SetValue on the host. On a load that is full Caption, `Last()`, `GoToKey` and a `Next()` off the load read
    /// at the call, in ways the runner does not follow.
    fn call_keeps_pending_read(&self, st: &St, call: TestCall) -> Result<bool, Signal> {
        use PageMethod as M;
        let full = Self::landed_parts(st)
            .iter()
            .any(|p| fills_a_load(p.borrow().window.len()));
        let (landed, on_host, last) = {
            let s = st.borrow();
            (
                s.filter_landed,
                s.host.is_none(),
                s.window.last().map(|w| w.key.clone()),
            )
        };
        Ok(match call {
            TestCall::Read | TestCall::Page(M::Filter | M::OK | M::Cancel) => true,
            TestCall::Other(M::SetFilter | M::Editable | M::Enabled | M::Visible) => true,
            TestCall::Other(M::Caption) => !full,
            TestCall::Other(M::Invoke) => {
                let (host, _) = Self::tree_root(st);
                let h = host.borrow();
                matches!(&h.tree_calls[..], [.., button, invoke]
                    if invoke.part.is_none() && matches!(button.call, TestCall::Page(M::OK | M::Cancel)))
            }
            TestCall::Other(m) => Self::field_read(m),
            TestCall::Page(M::First | M::Previous) => landed,
            TestCall::Page(M::Next) => {
                let off_the_load = full && landed && {
                    let stands_on = self.row_key(&self.page_rec(st))?;
                    last.is_some_and(|k| Self::same_key(&k, &stands_on))
                };
                landed && !off_the_load
            }
            TestCall::Page(M::Last | M::GoToKey) => landed && !full,
            TestCall::Write(_) => on_host,
            TestCall::Page(_) => false,
        })
    }

    /// Whether the part `st` stands on the first row of the view a filter landed it on: `Previous()` answers No there and asks
    /// OnNextRecord nothing.
    pub(super) fn landed_part_on_first_row(&mut self, st: &St) -> Result<bool, Signal> {
        let key = {
            let s = st.borrow();
            if !s.filter_landed || !s.find_window_at_view_start || s.cursor != Cursor::Row || s.draft || s.dirty {
                return Ok(false);
            }
            s.window.first().map(|w| w.key.clone())
        };
        let stands_on = self.row_key(&self.page_rec(st))?;
        let first = key.is_some_and(|k| Self::same_key(&k, &stands_on));
        if first {
            assume(Assumption::LinkedPartFilterLanding);
        }
        Ok(first)
    }

    /// Whether a landed part that reads its rows again after an action of its host or of its own asks OnFindRecord(`=>`): it
    /// stands on the first row of its view. On another row or another view it asks `=><` as before.
    pub(super) fn landed_part_asks_forward(&mut self, st: &St) -> Result<bool, Signal> {
        let row = {
            let s = st.borrow();
            let host = s.host.as_ref().and_then(|(h, _)| h.upgrade());
            let action = s.running_action.is_some() || host.is_some_and(|h| h.borrow().running_action.is_some());
            if !(s.filter_landed && action) {
                return Ok(false);
            }
            s.agr_row.clone()
        };
        let first = self.first_view_row_key(st)?;
        let forward = matches!((&row, &first), (Some(row), Some(first)) if Self::same_key(row, first));
        if forward {
            assume(Assumption::LinkedPartFilterLanding);
        }
        Ok(forward)
    }

    /// An action of the landed part `st` ran: a part with OnFindRecord that still stands on the first row of its view reads that
    /// row and then its rows again. Every other part, and one that was asked for an Update, does what it does without a landing.
    pub(super) fn landed_part_after_own_action(&mut self, st: &St) -> Result<(), Signal> {
        let due = {
            let s = st.borrow();
            s.filter_landed && s.open && s.cursor == Cursor::Row && !s.draft && !s.dirty && !s.refresh.asked()
        };
        if !due || !self.declares(st, "onfindrecord") {
            return Ok(());
        }
        let stands_on = self.row_key(&self.page_rec(st))?;
        let read_last = st
            .borrow()
            .agr_row
            .as_ref()
            .is_some_and(|k| Self::same_key(k, &stands_on));
        if read_last && self.landed_part_asks_forward(st)? {
            // In another key than the primary key `read_part_from_its_row` reads the row first itself.
            if self.page_rec(st).borrow().key == 0 {
                self.page_trigger(st, "onaftergetrecord", vec![])?;
            }
            self.read_part_from_its_row(st, "=>")?;
        }
        Ok(())
    }
}
