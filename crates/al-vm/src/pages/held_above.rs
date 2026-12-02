//! The moves on the rows a list holds after its open read stepped back from a full first window over the rows above it
//! (`PageState::window_held_above`, set by `read_rows_before_the_first`; al-runner issues 5887 and 9957). Entry point:
//! `move_from_rows_held_above` (by `move_in_client_rows`).
//!
//! Next and Previous over the rows held read nothing. First after a step back that stopped at a window of rows above reads
//! the cursor row and the top row held, then steps up to the first row of the view (assumption list-first-above-held-rows,
//! corpus PR 1823). Every other move from that state is refused: Last, GoToKey and GoToRecord belong to al-runner issue 9500.
//! Every move after First is refused too: Next and Previous read nothing there as well, but BC then reads the cursor row when
//! the page closes, if it read another row last (corpus PR 1823 WD_DayList_AfterFirst_Next_CloseReadsTheRow `close` = `R2;`),
//! and that read is not modeled.

use super::*;
use al_builtins::page_op::PageMethod;

impl Session {
    /// The longest walk of `first_over_rows_held_above` the probe measures: 579 rows above the top row held (corpus PR 1823,
    /// testpage/PnF06FindListMoves.al WD_DayList_OpensOnDay600OfThousand_First_StepsUp579Rows).
    const FIRST_WALK_MEASURED: usize = 579;

    /// A move on a list whose open read stepped back from a full first window over the rows above it, with the client holding
    /// `held` rows. `None`: Next and Previous inside the rows held go on as a move between rows the client holds, which reads
    /// nothing (pages/list-order/AiListOrderTests.al:1090, :1127 `next_log` empty; testpage/PnF06FindListMoves.al:1947
    /// SF_DayList_OpensOnDayTen_Next_Previous `previous` `10|`). First after a step back that stopped at a window of rows above
    /// steps up (`first_over_rows_held_above`), from a row below the top row held: the probe moves the cursor at most one row
    /// before First, so First with the cursor on the top row held is not measured. That, the other moves, and First after a step
    /// back that reached the first row of the view are not pinned and are refused, and so is every move after First (see the
    /// module header).
    pub(super) fn move_from_rows_held_above(
        &mut self,
        st: &St,
        how: PageMethod,
        held: HeldAbove,
    ) -> Result<Option<bool>, Signal> {
        if held.stepped_up {
            return unsupported(format!(
                "{how}() after First stepped up over the rows a list's open read held (what Close then reads is not modeled)"
            ));
        }
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let at = st.borrow().window.iter().position(|w| Self::same_key(&w.key, &key));
        match (how, at) {
            (PageMethod::Next, Some(at)) if at + 1 < held.rows => Ok(None),
            (PageMethod::Previous, Some(at)) if at > 0 => Ok(None),
            (PageMethod::First, Some(at)) if held.stopped && at > 0 => {
                self.first_over_rows_held_above(st, at).map(Some)
            }
            _ => unsupported(format!(
                "{how}() on a list whose open read stepped back from a full first window over the rows above it (not pinned)"
            )),
        }
    }

    /// First on a list whose open read stopped its step back at a window of rows above, the cursor on row `at` of the rows it
    /// holds: the client reads the row the cursor stands on, reads the top row it holds, then steps up with OnNextRecord(-1),
    /// reading each row, until that answers 0, and stands on the first row; it asks nothing else (corpus PR 1823,
    /// testpage/PnF06FindListMoves.al WD_DayList_OpensOnDayThirty_First_StepsUpToDayOne `first` =
    /// `Yes|1|R30;R10;N(-1)=-1:9;R9;...;N(-1)=-1:1;R1;N(-1)=0:1;`, after Next and after Previous `R31;R10;...` and `R29;R10;...`;
    /// the part of a ListPlus host, WD_DayHost_RunModal_PartFirst_StepsUpToDayOne and WD_DayHost_Trap_PartFirst_StepsUpToDayOne;
    /// a table's rows by two routes, pages/list-order/AiListOrderTests.al PageRun_RecordOnThirtiethOfSixty_First_StepsUpToTheFirstRow
    /// and PageVarTrap_RecordOnThirtiethOfSixty_First_StepsUpToTheFirstRow; assumption list-first-above-held-rows). The rows it then
    /// holds start at the first row of the view; Close reads nothing then (`close` empty in each of those tests). The walk is served
    /// up to the longest the probe measures; a longer one is refused.
    fn first_over_rows_held_above(&mut self, st: &St, at: usize) -> Result<bool, Signal> {
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ListFirstAboveHeldRows);
        let rec = self.page_rec(st);
        self.read_held_row(st, at)?;
        self.read_held_row(st, 0)?;
        let mut new_rows = Vec::new();
        while self.nav_next(st, -1)? {
            if new_rows.len() == Self::FIRST_WALK_MEASURED {
                return unsupported(
                    "First() on a list whose open read stepped back from a full first window, with more rows above the rows it holds than the probe measures (not pinned)",
                );
            }
            let key = self.row_key(&rec)?;
            let stored = rec.borrow().fields.to_vec();
            self.populate_current(st)?;
            new_rows.push(WindowRow {
                key,
                stored,
                shown: rec.borrow().fields.to_vec(),
            });
        }
        new_rows.reverse();
        let (shown, stored) = {
            let mut s = st.borrow_mut();
            new_rows.append(&mut s.window);
            s.window = new_rows;
            s.window_held_above = Some(HeldAbove {
                rows: s.window.len(),
                stopped: false,
                stepped_up: true,
            });
            (s.window[0].shown.clone(), s.window[0].stored.clone())
        };
        rec.borrow_mut().fields = shown.into();
        self.set_xrec_fields(st, stored);
        Ok(true)
    }

    /// Reads row `at` of the rows the client holds: the row as stored, then the row's population; what it shows is kept.
    fn read_held_row(&mut self, st: &St, at: usize) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let stored = st.borrow().window[at].stored.clone();
        rec.borrow_mut().fields = stored.into();
        self.populate_current(st)?;
        let shown = rec.borrow().fields.to_vec();
        st.borrow_mut().window[at].shown = shown;
        Ok(())
    }
}
