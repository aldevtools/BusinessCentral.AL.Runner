//! The read `TestPage.Close()` makes of the row the cursor stands on, on a list whose open read stepped back from a full first
//! window over the rows above it (`PageState::window_held_above`, `held_above.rs`) and that read no row since the open: no
//! move, or only Next and Previous over the rows it holds, which read nothing (al-runner issue 10494). Entry point:
//! `cursor_row_read_at_test_close` (by `close_with`). The read Close makes after Previous on the top row held is
//! `rows_held_above_read_at_close` in `held_above.rs`.
//!
//! Measured (corpus PR 2046, merged as 29a28cb5 and not yet pinned, the cells of corpus-pr2046:"LT CR Close Read After Open",
//! by its CI on BC 27.5, 28.5 and 29.0; assumption list-close-reads-cursor-row-after-open): a list served by
//! OnFindRecord, OnNextRecord and OnAfterGetRecord over days 1 to 60, opened by OpenView on day 30 (the step back stops at a
//! window of 20 rows above), day 21 (it stops at day 1) or day 15 (it reaches day 1 first), reads the row the cursor stands on
//! at Close: `R30;`, `R21;`, `R15;` with no move, `R31;` after Next, `R29;` after Previous, `R30;` after Next and Previous.
//! More moves over the rows held are hops of those moves: each reads nothing. On the first row of the view Close reads nothing
//! (corpus-pr1969:"LT PnF Find List Moves"/WD_DayList_OpensOnDayFifteen_FourteenPrevious_ThenPrevious_StepBackReachedDayOne
//! `close` empty), and so does a list opened on its first row, which holds no rows above
//! (corpus-pr2046:"LT CR Close Read After Open"/CR_DayList_OpensOnDayOne_NoMove_Close, _NextAndPrevious_Close).
//!
//! Refused: Close on the top row held after a step back that stopped at a window of rows above (what it reads is not measured).
//! Every other shape keeps reading nothing at Close, as before: another route (OpenEdit, a part, Page.Run), another close
//! action, a page with close code, parts, a page extension or an event subscriber, a source that is not temporary, a descending
//! view, and a page that read rows since the open (a read-on, First, a trigger).

use super::*;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// `TestPage.Close()` (`test_close`) of `st`: reads the row the cursor stands on when the page is in the measured shape (the
    /// module header): `R30;`, `R21;`, `R15;`, `R31;`, `R29;`, `R30;` (corpus-pr2046:"LT CR Close Read After Open"
    /// CR_DayList_OpensOnDayThirty_NoMove_Close to _NextAndPrevious_Close). On the first row of the view it reads nothing (on a
    /// list with no rows above, CR_DayList_OpensOnDayOne_NoMove_Close; after a step back that reached it, corpus PR 1969); on the
    /// top row held after a step back that stopped above it, it refuses.
    pub(in crate::pages) fn cursor_row_read_at_test_close(&mut self, st: &St, test_close: bool) -> Result<(), Signal> {
        let Some(held) = st.borrow().window_held_above else {
            return Ok(());
        };
        if !test_close || !self.read_nothing_since_open(st, held) || !self.quiet_close_page(st) {
            return Ok(());
        }
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let at = st.borrow().window.iter().position(|w| Self::same_key(&w.key, &key));
        match at {
            Some(0) if !held.stopped => Ok(()),
            Some(at) if at > 0 => {
                assume(Assumption::ListCloseReadsCursorRowAfterOpen);
                self.read_held_row(st, at)
            }
            _ => unsupported(
                "TestPage.Close() on the top row a list holds after its open read stepped back and stopped above the first row (what Close reads is not pinned)",
            ),
        }
    }

    /// `st` read no row since its open read stepped back over the rows above it, and holds no unsaved row: no page trigger ran
    /// since (the moves over the rows held read nothing; a read-on, First and Previous on the top row held read rows), and the
    /// rows the client holds are the ones that read took (no CurrPage.Update since).
    fn read_nothing_since_open(&self, st: &St, held: HeldAbove) -> bool {
        let s = st.borrow();
        s.triggers_run == held.triggers_at_open
            && !held.update_asked
            && held.previous_on_top_row.is_none()
            && !held.stepped_up
            && held.top_read_last
            && held.rows == s.window.len()
            && !s.stale
            && s.window_from_start
            && s.cursor == Cursor::Row
            && !s.draft
            && !s.dirty
    }

    /// The page of the probe's cells: a List of its own, opened by the test's OpenView and still as it opened, with no parts,
    /// over a temporary source in an ascending view; it declares OnFindRecord, OnNextRecord and OnAfterGetRecord, no
    /// OnAfterGetCurrRecord and no close trigger, and has no page extension and no event subscriber
    /// (corpus-pr2046:page:"LT CR Day List").
    fn quiet_close_page(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        let rec = self.page_rec(st);
        let shape = {
            let s = st.borrow();
            s.test_open_view() && s.still_as_opened() && s.parts.is_empty() && s.hidden_parts.is_empty()
        };
        shape
            && self.engine.object_facts[object].page_type == Some(al_ir::PageType::List)
            && rec.borrow().temporary
            && rec.borrow().ascending
            && ["onfindrecord", "onnextrecord", "onaftergetrecord"]
                .iter()
                .all(|t| self.declares(st, t))
            && !self.declares(st, "onaftergetcurrrecord")
            && !self.runs_close_code(st)
            && self.unextended_unsubscribed(st)
    }
}
