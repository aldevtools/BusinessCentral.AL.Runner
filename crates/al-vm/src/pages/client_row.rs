//! The row the test client stands on when an action starts, on a temporary Worksheet: how it got there
//! (`PageState::client_arrival`) and whether the server reads it once more before the action. Entry points: `note_client_move`,
//! `note_client_control_call`, `note_open_without_rows`, `note_client_row_at_action`.

use super::state::client_arrival::{ClientArrival, RowRoute, Step};
use super::*;
use al_builtins::page_op::PageMethod;

impl Session {
    /// Notes the test's `First` or `Next`; `triggers_before` is the trigger count before it ran and `moved` its answer. Every
    /// other page call sets `Step::Other` where the call is dispatched.
    pub(super) fn note_client_move(st: &St, method: PageMethod, triggers_before: u64, moved: bool) {
        let mut s = st.borrow_mut();
        let quiet = s.triggers_run == triggers_before;
        s.client_arrival.step = match (method, s.client_arrival.step) {
            (PageMethod::First, Step::None | Step::First) => Step::First,
            (PageMethod::Next, Step::None | Step::First | Step::UnreadNext) if quiet && moved => Step::UnreadNext,
            _ => Step::Other,
        };
    }

    /// Notes a test call on a control of `st`: a field's `Value`, `AssertEquals`, `Caption` or `Visible` read changes nothing
    /// (corpus PR 2971, W_Fill_Edit_H2_S2_Caption and its neighbors read the row twice as without the call), and an action's
    /// `Invoke` is taken by `note_client_row_at_action`.
    pub(super) fn note_client_control_call(st: &St, method: PageMethod, only_reads: bool, action: bool) {
        if only_reads || (action && method == PageMethod::Invoke) {
            return;
        }
        let mut s = st.borrow_mut();
        s.client_arrival.step = match (method, s.client_arrival.step) {
            (PageMethod::SetValue, Step::None) => Step::SetFromOpen,
            (PageMethod::SetValue, Step::UnreadNext) => Step::SetFromUnreadNext,
            _ => Step::Other,
        };
    }

    /// After a temporary Worksheet opened: whether it shows no row because its source has none. No other page counts its
    /// rows here: a count over a database table moves the SQL counters.
    pub(super) fn note_open_without_rows(&mut self, st: &St) -> Result<(), Signal> {
        let none = st.borrow().cursor == Cursor::None
            && self.has_source(st)
            && self.is_worksheet(st)
            && self.page_rec(st).borrow().temporary
            && self.page_rec(st).borrow().filters.is_empty()
            && self.view_row_count(st)? == 0;
        st.borrow_mut().client_arrival.opened_without_rows = none;
        Ok(())
    }

    /// Whether the page is one the refills are measured on: opened by the test or `Page.Run`, not modally, without parts,
    /// page extensions or subscribers, with InsertAllowed, ModifyAllowed and DeleteAllowed false.
    pub(super) fn plain_refill_page(&mut self, st: &St) -> Result<bool, Signal> {
        let (plain, object) = {
            let s = st.borrow();
            (!s.modal && s.parts.is_empty(), s.object as usize)
        };
        if !(plain && self.unextended_unsubscribed(st)) {
            return Ok(false);
        }
        for name in ["InsertAllowed", "ModifyAllowed", "DeleteAllowed"] {
            if !super::flag_denied(&self.engine, object, name)? {
                return Ok(false);
            }
        }
        Ok(true)
    }

    /// An action starts. On a page the test opened, a client that reached a later row of a temporary Worksheet by `Next`
    /// alone, with no trigger, has the server read that row once more first, on a page with OnAfterGetRecord and no
    /// OnAfterGetCurrRecord, whatever the action does (assumption `temp-worksheet-refill-read-order`, corpus PR 2971:
    /// W_Nothing_Edit_H2_S2, W_MoveFirst_Edit_H3_S3, W_Keep_Edit_H3_S2). Also notes the route to the row for the reads after
    /// a refill (`RowRoute`). `reads_rows`: the action reads its row first. Returns whether to read it once more.
    pub(super) fn note_client_row_at_action(&mut self, st: &St, reads_rows: bool) -> Result<bool, Signal> {
        let step = st.borrow().client_arrival.step;
        let held_first = self.stands_on_first_held_row(st)?;
        let later_unread = !held_first && step == Step::UnreadNext;
        let plain = self.plain_refill_page(st)?;
        // The corpus pins open with `Page.Run` and call `First` (RmTempRefill.al `TdRunNoCur`); corpus PR 2947's and 2971's cells open from the test, hold two rows or more and never call `First`.
        let (by_test, several) = {
            let s = st.borrow();
            (s.opened_by_test, s.window.len() >= 2)
        };
        // Every measured route that runs under the assumption is on a Worksheet.
        let sheet = plain && self.is_worksheet(st);
        let route = match step {
            Step::First if plain && !by_test && held_first => RowRoute::Pinned,
            Step::None if sheet && by_test && several && held_first => RowRoute::Assumed,
            Step::UnreadNext if sheet && by_test && several && later_unread => RowRoute::Assumed,
            Step::None | Step::First | Step::UnreadNext | Step::SetFromOpen | Step::SetFromUnreadNext | Step::Other => {
                RowRoute::Unbuilt
            }
        };
        let read = reads_rows
            && route == RowRoute::Assumed
            && later_unread
            && self.temp_refill_source(st)
            && self.declares(st, "onaftergetrecord")
            && !self.declares(st, "onaftergetcurrrecord");
        // Whether the view is longer than a load decides how a refill to two rows is read; counted before the action.
        let long_view = route == RowRoute::Assumed && {
            let rec = self.page_rec(st);
            exceeds_a_load(self.view_rows(&rec, load_size() + 1)?.len())
        };
        {
            let mut s = st.borrow_mut();
            s.client_arrival = ClientArrival {
                step: Step::Other,
                action_route: route,
                read_unread_row: read,
                long_view,
                ..s.client_arrival
            };
        }
        if read {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TempWorksheetRefillReadOrder);
        }
        Ok(read)
    }

    /// A header field's SetValue on the pages of `note_client_row_at_action`, the client on a later row reached by `Next`:
    /// the server reads that row once more before the OnValidate, on a page with OnAfterGetRecord and no
    /// OnAfterGetCurrRecord (al-runner issue 12455; corpus-pr3044:"PGWR Gone AGR Tests"
    /// G_Fld_Edit_AGR_H2_S2_All2_First_UpdF, G_Fld_Edit_AGR_H3_S3_All2_First_UpdF_Shows101Of2Rows).
    pub(super) fn read_held_row_before_header_set(&mut self, st: &St, idx: usize) -> Result<(), Signal> {
        let engine = self.engine();
        let ctl = &page_of(&engine, st).controls[idx];
        if !matches!(ctl.binding, ir::Binding::Var(_) | ir::Binding::BaseVar(_)) || ctl.trigger("onvalidate").is_none()
        {
            return Ok(());
        }
        let shape = {
            let s = st.borrow();
            s.client_arrival.step == Step::SetFromUnreadNext && s.opened_by_test && s.window.len() >= 2
        };
        if !shape
            || !self.declares(st, "onaftergetrecord")
            || self.declares(st, "onaftergetcurrrecord")
            || !self.temp_refill_source(st)
            || !self.is_worksheet(st)
            || !self.plain_refill_page(st)?
            || self.stands_on_first_held_row(st)?
        {
            return Ok(());
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TempWorksheetRefillReadOrder);
        self.populate_current(st)
    }

    fn stands_on_first_held_row(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.has_source(st) || st.borrow().cursor != Cursor::Row {
            return Ok(false);
        }
        let first = {
            let s = st.borrow();
            s.window
                .from_start
                .then(|| s.window.first().map(|w| w.key.clone()))
                .flatten()
        };
        let now = self.row_key(&self.page_rec(st))?;
        Ok(first.is_some_and(|k| Self::same_key(&k, &now)))
    }
}
