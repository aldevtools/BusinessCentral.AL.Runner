//! The moves on the rows a list holds after its open read stepped back from a full first window over the rows above it
//! (`PageState::window_held_above`, set by `read_rows_before_the_first`; al-runner issues 5887 and 9957). Entry point:
//! `move_from_rows_held_above` (by `move_in_client_rows`).
//!
//! Next and Previous over the rows held read nothing, but Next onto the last row held reads on below it, each time, until a
//! read-on reaches the last row of the view (assumption list-next-onto-last-held-row-reads-on, corpus PRs 1899, 1911, 1916). First
//! after a step back that stopped at a window of rows above reads the cursor row and the top row held, unless the cursor stands on
//! the top row, then steps up to the first row of the view (assumption list-first-above-held-rows, corpus PRs 1823, 1899 and
//! 1911). Every other move from that state is refused: Last, GoToKey and GoToRecord belong to al-runner issue 9500. A First that
//! finds no row above the rows held is refused, and so is every move after First: BC then reads the cursor row when the page
//! closes (corpus PR 1899 WD_DayList_OpensOnDayTwentyOne_First_NoRowAboveTheTopRowHeld `close` = `R1;`; corpus PR 1823
//! WD_DayList_AfterFirst_Next_CloseReadsTheRow `close` = `R2;`), and that read is not modeled.

use super::*;
use al_builtins::page_op::PageMethod;

impl Session {
    /// A move on a list whose open read stepped back from a full first window over the rows above it, with the client holding
    /// `held` rows. `None`: Next and Previous inside the rows held go on as a move between rows the client holds, which reads
    /// nothing (corpus:"LT AI List Paging Order"/PageRun_RecordOnTenthOfForty_Nav, corpus:"LT AI List Paging Order"/OpenOnRow_TenthOfForty_Pos `next_log` empty; corpus:"LT PnF Find List Moves"/SF_DayList_OpensOnDayTen_Next_Previous
    /// SF_DayList_OpensOnDayTen_Next_Previous `previous` `10|`), also over the rows a read-on read and Previous after it (corpus
    /// PR 1911 WD_DayList_NineteenNext_ThenPreviousStepByStep_ReadsNothing `PYes:48[],PYes:47[],PYes:46[],`,
    /// WD_DayHost_Trap_PartNineteenNext_ThenPreviousStepByStep). Next onto the last row held reads on
    /// (`next_onto_last_row_held`) unless a read-on reached the last row of the view: then it reads nothing, and Next on that row
    /// answers false and reads nothing (WD_DayList_OfSixty_NineteenNext_ThenNextToTheLastDay_ReadsNothing `NYes:60[],NNo:60[],`,
    /// WD_DayHost_Trap_PartNextToTheLastDay). First after a step back that stopped at a window of rows above steps up
    /// (`first_over_rows_held_above`), from any row held. The other moves, and First after a step back that reached the first row
    /// of the view, are not pinned and are refused, and so is every move after First (see the module header).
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
            (PageMethod::Next, Some(at)) if at + 2 < held.rows || (at + 2 == held.rows && held.at_end) => Ok(None),
            (PageMethod::Next, Some(at)) if at + 2 == held.rows => self.next_onto_last_row_held(st, at + 1).map(Some),
            (PageMethod::Next, Some(at)) if at + 1 == held.rows && held.at_end => Ok(Some(false)),
            (PageMethod::Previous, Some(at)) if at > 0 => Ok(None),
            (PageMethod::First, Some(at)) if held.stopped => self.first_over_rows_held_above(st, at, held).map(Some),
            _ => unsupported(format!(
                "{how}() on a list whose open read stepped back from a full first window over the rows above it (not pinned)"
            )),
        }
    }

    /// First on a list whose open read stopped its step back at a window of rows above, the cursor on row `at` of the rows it
    /// holds: the client reads the row the cursor stands on, reads the top row it holds, then steps up with OnNextRecord(-1),
    /// reading each row, until that answers 0, and stands on the first row; it asks nothing else. With the cursor on the top row
    /// held it reads neither and steps up at once, on a list and on a part (corpus PR 1899 corpus:"LT PnF Find List Moves"
    /// WD_DayList_TwentyPreviousThenFirst_FromTheTopRowHeld, WD_DayHost_Trap_PartTwentyPreviousThenFirst_FromTheTopRowHeld `first` =
    /// `Yes|1|N(-1)=-1:9;R9;...`; from the row below it, WD_DayList_NineteenPreviousThenFirst_FromTheRowBelowTheTopRowHeld
    /// `R11;R10;...`). The walk has no length of its own: 1, 2, 9, 39 and 579 rows above the top row held read the same way (corpus
    /// PR 1899 WD_DayList_OpensOnDayTwentyTwo_First_OneRowAboveTheTopRowHeld, _TwentyThree_First_TwoRowsAboveTheTopRowHeld; corpus
    /// PR 1823 below; a local run walked 9,979 rows the same way). With no row above, First reads the same, but Close then reads the
    /// cursor row (WD_DayList_OpensOnDayTwentyOne_First_NoRowAboveTheTopRowHeld `close` = `R1;`), which is not modeled: refused
    /// (corpus PR 1823,
    /// corpus:"LT PnF Find List Moves" WD_DayList_OpensOnDayThirty_First_StepsUpToDayOne `first` =
    /// `Yes|1|R30;R10;N(-1)=-1:9;R9;...;N(-1)=-1:1;R1;N(-1)=0:1;`, after Next and after Previous `R31;R10;...` and `R29;R10;...`;
    /// the part of a ListPlus host, WD_DayHost_RunModal_PartFirst_StepsUpToDayOne and WD_DayHost_Trap_PartFirst_StepsUpToDayOne;
    /// a table's rows by two routes, corpus:"LT AI List Update Order", corpus:"LT AI List Navigation Order", corpus:"LT AI List Paging Order" PageRun_RecordOnThirtiethOfSixty_First_StepsUpToTheFirstRow
    /// and PageVarTrap_RecordOnThirtiethOfSixty_First_StepsUpToTheFirstRow; assumption list-first-above-held-rows). The rows it then
    /// holds start at the first row of the view; Close reads nothing then (`close` empty in each of those tests). From a row a
    /// read-on read it reads the same (corpus PR 1911 WD_DayList_TwentyNextThenFirst_FromARowTheReadOnRead `FYes:1[R50;R10;...]`,
    /// _TwentyFiveNextThenFirst_ `R55;R10;...`). A descending view on a list whose triggers serve the rows reads the same
    /// (WD_DayListDesc_OpensOnDayThirty_First).
    fn first_over_rows_held_above(&mut self, st: &St, at: usize, held: HeldAbove) -> Result<bool, Signal> {
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ListFirstAboveHeldRows);
        let rec = self.page_rec(st);
        if at > 0 {
            self.read_held_row(st, at)?;
            self.read_held_row(st, 0)?;
        }
        let mut new_rows = Vec::new();
        while self.nav_next(st, -1)? {
            let key = self.row_key(&rec)?;
            let stored = rec.borrow().fields.to_vec();
            self.populate_current(st)?;
            new_rows.push(WindowRow {
                key,
                stored,
                shown: rec.borrow().fields.to_vec(),
            });
        }
        if new_rows.is_empty() {
            return unsupported(
                "First() on a list whose open read stepped back from a full first window, with no row above the rows it holds (what Close then reads is not modeled)",
            );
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
                ..held
            });
            (s.window[0].shown.clone(), s.window[0].stored.clone())
        };
        rec.borrow_mut().fields = shown.into();
        self.set_xrec_fields(st, stored);
        Ok(true)
    }

    /// Next onto `last`, the last row a list holds after its open read stepped back over the rows above it: the client reads the
    /// row above it and that row again, then reads on with OnNextRecord(1), reading each row, until that answers 0 or it has read
    /// a window of new rows; the cursor stands on `last`, and the Next steps before and after read nothing (corpus PR 1899
    /// corpus:"LT PnF Find List Moves" WD_DayList_OpensOnDayThirtyOfSixty_NextStepByStep `49[R48;R49;N(1)=1:50;R50;...;R60;
    /// N(1)=0:60;]`, WD_DayList_OpensOnDayThirtyOfHundred_NextStepByStep `49[R48;R49;N(1)=1:50;...;R69;]`; First from there,
    /// WD_DayList_NineteenNextThenFirst_FromTheLastRowHeld; assumption list-next-onto-last-held-row-reads-on). After a full window
    /// the Next onto the new last row held reads on again (corpus PR 1911
    /// WD_DayList_OfHundred_NineteenNext_ThenNextOntoTheLastRowHeldAgain_ReadsOnAgain `NYes:69[R68;R69;N(1)=1:70;...;R89;]`), also
    /// when that window ended on the last row of the view: OnNextRecord(1) did not answer 0, so `at_end` stays false and the read-on
    /// reads no row (corpus PR 1916 WD_DayList_OfSixtyNine_ReadOnOfExactlyTwentyRowsToTheLastDay `NYes:69[R68;R69;N(1)=0:69;],NNo:69[],`;
    /// after an open whose first window ends there, WD_DayList_OfFortyNine_NextOntoTheLastDayHeld; the part reads the same). The
    /// same on the list opened by OpenEdit, on a descending view whose triggers serve the rows, on the part of a ListPlus host (by
    /// Page.Run behind TestPage.Trap and by Page.RunModal) and on a list of a table's rows (corpus:"LT AI List Update Order", corpus:"LT AI List Navigation Order", corpus:"LT AI List Paging Order"
    /// PageRun_ and PageVarTrap_RecordOnThirtiethOfSixty_NextStepByStep): WD_DayList_OpenEdit_NextStepByStep,
    /// WD_DayListDesc_NextStepByStep, WD_DayHost_Trap_PartOfHundred_NextOntoTheLastRowHeldTwice,
    /// WD_DayHost_RunModal_PartNextStepByStep. Close then reads the cursor row on BC (`close` = `R51;`), which is not modeled
    /// (al-runner issue 9957 PR review).
    fn next_onto_last_row_held(&mut self, st: &St, last: usize) -> Result<bool, Signal> {
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ListNextOntoLastHeldRowReadsOn);
        let rec = self.page_rec(st);
        self.read_held_row(st, last - 1)?;
        self.read_held_row(st, last)?;
        let mut new_rows = Vec::new();
        while new_rows.len() < Self::WINDOW && self.nav_next(st, 1)? {
            let key = self.row_key(&rec)?;
            let stored = rec.borrow().fields.to_vec();
            self.populate_current(st)?;
            new_rows.push(WindowRow {
                key,
                stored,
                shown: rec.borrow().fields.to_vec(),
            });
        }
        let new_rows_read = new_rows.len();
        let (shown, stored) = {
            let mut s = st.borrow_mut();
            s.window.append(&mut new_rows);
            let rows = s.window.len();
            if let Some(held) = s.window_held_above.as_mut() {
                held.rows = rows;
                held.at_end = new_rows_read < Self::WINDOW;
            }
            (s.window[last].shown.clone(), s.window[last].stored.clone())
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
