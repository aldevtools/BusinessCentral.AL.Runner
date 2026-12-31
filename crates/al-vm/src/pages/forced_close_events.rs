//! The close events of a Card or Document that closes because an action deleted its row: whether they are raised, what a
//! subscriber that vetoes leaves, and the close code. Entry point: `run_forced_close_code` (by `card_closes_itself`).

use super::*;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// Whether the forced close of page `st` raises OnQueryClosePageEvent and OnClosePageEvent: a measured shape with a
    /// subscriber. Every other one raises neither, the answer before the rule.
    fn forced_close_raises_events(&self, st: &St, row_deleted: bool) -> bool {
        if !row_deleted || !self.close_events_subscribed(st) || self.page_rec(st).borrow().temporary {
            return false;
        }
        let (object, parts) = {
            let s = st.borrow();
            let parts: Vec<St> = s.parts.iter().chain(&s.hidden_parts).map(|(_, p)| p.clone()).collect();
            (s.object as usize, parts)
        };
        let engine = self.engine();
        let page = page_of(&engine, st);
        matches!(engine.object_facts[object].page_type_lower(), "card" | "document")
            && !page.ext_triggers.iter().any(|(n, _, _)| n == "onqueryclosepage" || n == "onclosepage")
            // No cell has a page that finds its own rows.
            && !self.declares(st, "onfindrecord")
            && !self.declares(st, "onnextrecord")
            // A part that runs close code would have to be ordered among the page's, which no cell does. A part that runs
            // none has nothing to order.
            && !parts.iter().any(|p| self.runs_close_code(p))
    }

    /// Raises one of the two close events. A subscriber that raises an error is not measured, and the runner cannot take back
    /// what it wrote: refused. Before the rule the subscriber did not run, so its error was never seen.
    fn forced_close_event(&mut self, st: &St, event: &str, allow: Option<bool>) -> Result<bool, Signal> {
        match self.page_event(st, event, allow, None) {
            Err(Signal::Error(_)) => {
                unsupported("a close event subscriber raised an error on the close a deleted row forces (not pinned)")
            }
            answer => answer,
        }
    }

    /// OnQueryClosePage, its event, OnClosePage, its event. Returns false where a subscriber vetoed: the page stays open.
    /// corpus-pr3152:"EVT GoneClose Tests"
    pub(super) fn run_forced_close_code(&mut self, st: &St, row_deleted: bool) -> Result<bool, Signal> {
        self.card_query_close_before_forced_close(st)?;
        let events = self.forced_close_raises_events(st, row_deleted);
        if events {
            assume(Assumption::ForcedCloseEvents);
            if !self.forced_close_event(st, "onqueryclosepageevent", Some(true))? {
                self.stay_after_vetoed_forced_close(st)?;
                return Ok(false);
            }
        }
        self.page_trigger(st, "onclosepage", vec![])?;
        if events {
            self.forced_close_event(st, "onclosepageevent", None)?;
        }
        Ok(true)
    }

    /// The page a subscriber kept open: the row it moved to is read again (OnAfterGetRecord, OnAfterGetCurrRecord), and with
    /// no row left it shows none.
    fn stay_after_vetoed_forced_close(&mut self, st: &St) -> Result<(), Signal> {
        let row_left = {
            let mut s = st.borrow_mut();
            s.forced_close_vetoed = true;
            s.forced_close_vetoed_in_action = true;
            s.refresh.cancel();
            std::mem::take(&mut s.gone_closed_on_row)
        };
        if row_left {
            st.borrow_mut().window.clear();
            return self.arrive(st);
        }
        let rec = self.page_rec(st);
        self.show_no_row(st, &rec);
        Ok(())
    }
}
