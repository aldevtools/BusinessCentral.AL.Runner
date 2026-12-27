//! The row the test client stands on when an action starts, on a temporary Worksheet: how it got there
//! (`PageState::client_arrival`) and whether the server reads it once more before the action. Entry points: `note_client_step`,
//! `note_client_row_at_action`.

use super::state::client_arrival::{ClientArrival, Step};
use super::*;
use al_builtins::page_op::PageMethod;

impl Session {
    /// Notes the test's page call `method`; `triggers_before` is the trigger count before it ran and `moved` its answer.
    pub(super) fn note_client_step(st: &St, method: PageMethod, triggers_before: u64, moved: bool) {
        let mut s = st.borrow_mut();
        let quiet = s.triggers_run == triggers_before;
        s.client_arrival.step = match (method, s.client_arrival.step) {
            (PageMethod::First, Step::None | Step::First) => Step::First,
            (PageMethod::Next, Step::None | Step::First | Step::UnreadNext) if quiet && moved => Step::UnreadNext,
            _ => Step::Other,
        };
    }

    /// An action starts. A client that reached a later row of a temporary Worksheet by `Next` alone, with no trigger, has the
    /// server read that row once more first, on a page with OnAfterGetRecord and no OnAfterGetCurrRecord (corpus:"LT RM Refill
    /// Tests"/TD_RefillFewer_NoCurrRecord_25To2_FromRow23 `R:R23;R:R23;...`, an action that removes the row; with the rows kept
    /// it is assumption `temp-worksheet-refill-read-order`, corpus pull request 2947 G_Act_Edit_AGR_H2_S2_Kept_First_UpdF). Also notes whether this row and route are pinned for the reads
    /// after a refill: the first row with no move or only `First`, or a later row by `Next`. Returns whether to read it now.
    pub(super) fn note_client_row_at_action(&mut self, st: &St) -> Result<bool, Signal> {
        let step = st.borrow().client_arrival.step;
        let held_first = self.stands_on_first_held_row(st)?;
        let later_unread = !held_first && step == Step::UnreadNext;
        st.borrow_mut().client_arrival = ClientArrival {
            step: Step::Other,
            action_row_pinned: later_unread || held_first && matches!(step, Step::None | Step::First),
        };
        let read = later_unread
            && self.temp_refill_source(st)
            && self.is_worksheet(st)
            && self.declares(st, "onaftergetrecord")
            && !self.declares(st, "onaftergetcurrrecord");
        if read {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TempWorksheetRefillReadOrder);
        }
        Ok(read)
    }

    fn stands_on_first_held_row(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.has_source(st) || st.borrow().cursor != Cursor::Row {
            return Ok(false);
        }
        let first = st.borrow().window.first().map(|w| w.key.clone());
        let now = self.row_key(&self.page_rec(st))?;
        Ok(first.is_some_and(|k| Self::same_key(&k, &now)))
    }
}
