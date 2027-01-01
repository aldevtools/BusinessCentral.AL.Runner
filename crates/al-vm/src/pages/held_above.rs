//! The moves on the rows a list holds after its open read stepped back from a full first window over the rows above it
//! (`PageState::window_held_above`, set by `read_rows_before_the_first`; al-runner issues 5887, 9957 and 10338), and the read
//! Close then makes. Entry points: `move_from_rows_held_above` (by `move_in_client_rows`), `rows_held_above_read_at_close` (by
//! `close_with`). The read TestPage.Close() makes when the page read no row since the open is `held_above_quiet_close.rs`.
//!
//! Next and Previous over the rows held read nothing, but Next onto the last row held reads on below it, each time, until a
//! read-on reaches the last row of the view (assumption list-next-onto-last-held-row-reads-on, corpus PRs 1899, 1911, 1916). First
//! after a step back that stopped at a window of rows above reads the cursor row and the top row held (only the top row, and only
//! after a read-on, when the cursor stands on it), then steps up to the first row of the view (assumption
//! list-first-above-held-rows, corpus PRs 1823, 1899 and 1911). Previous on the top row held steps up the same way, answers false
//! and leaves the cursor there; Close then reads the cursor row unless it stands on the first row of the view, before any code
//! the close runs (`held_above_close.rs`, al-runner issue 10469). After a step back that reached the first row of the view,
//! Previous there answers false and reads nothing, and after a read-on Close then reads that row
//! (corpus:"LT PnF Find List Moves"/WD_DayList_TwentyPrevious_ThenPreviousFromTheTopRowHeld,
//! testpage/PnF06FindListMoves.al:2904, al-runner issue 10338;
//! `PreviousOnTopRow`).
//! Every other move from that state is refused: Last, GoToKey and GoToRecord belong to al-runner issue 9500. A First that finds
//! no row above the rows held is refused, and so is every move after First: BC then reads the cursor row when the page closes
//! (corpus PR 1899 WD_DayList_OpensOnDayTwentyOne_First_NoRowAboveTheTopRowHeld `close` = `R1;`; corpus PR 1823
//! WD_DayList_AfterFirst_Next_CloseReadsTheRow `close` = `R2;`), and that read is not modeled. Every move after the page's own
//! CurrPage.Update asked for a refresh that still waits is refused too (`note_update_asked_on_rows_held`): BC reads the page
//! again first.

use super::pinned_shape::TestCall;
use super::*;
use crate::pages::part_refill_from_host::{HostRefill, RefillFrom};
use crate::pages::state::PreviousOnTopRow;
use al_builtins::assumptions::{Assumption, assume};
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
    /// (`first_over_rows_held_above`), from any row held. Previous on the top row held steps up and answers false after such a
    /// step back (`previous_on_top_row_held`), and answers false after a step back that reached the first row of the view
    /// (`previous_on_the_first_row`); the moves after that are `move_after_previous_on_top_row`. The other moves, and First after a
    /// step back that reached the first row of the view, are not pinned and are refused, and so is every move after First (see
    /// the module header).
    pub(super) fn move_from_rows_held_above(
        &mut self,
        st: &St,
        how: PageMethod,
        held: HeldAbove,
    ) -> Result<Option<bool>, Signal> {
        if held.update_asked && st.borrow().refresh.asked() {
            return unsupported(format!(
                "{how}() on the rows a list holds after its open read stepped back, whose CurrPage.Update asked for a refresh that still waits (not pinned)"
            ));
        }
        if held.stepped_up {
            return unsupported(format!(
                "{how}() after First stepped up over the rows a list's open read held (what Close then reads is not modeled)"
            ));
        }
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let at = st.borrow().window.iter().position(|w| Self::same_key(&w.key, &key));
        if held.block_read {
            return match (how, at) {
                (PageMethod::Next, Some(at)) if at + 2 < held.rows => Ok(None),
                (PageMethod::Previous, Some(at)) if at > 0 => Ok(None),
                _ => unsupported(format!(
                    "{how}() after Previous on the top row a refilled part held read one window above it (not pinned)"
                )),
            };
        }
        if let Some(previous) = held.previous_on_top_row {
            return self.move_after_previous_on_top_row(st, how, held, at, previous);
        }
        match (how, at) {
            (PageMethod::Next, Some(at)) if at + 2 < held.rows || (at + 2 == held.rows && held.at_end) => Ok(None),
            (PageMethod::Next, Some(at)) if at + 2 == held.rows => self.next_onto_last_row_held(st, at + 1).map(Some),
            (PageMethod::Next, Some(at)) if at + 1 == held.rows && held.at_end => Ok(Some(false)),
            (PageMethod::Previous, Some(at)) if at > 0 => Ok(None),
            (PageMethod::Previous, Some(0)) if held.stopped => self.previous_on_top_row_held(st, held).map(Some),
            (PageMethod::Previous, Some(0)) => self.previous_on_the_first_row(st, held).map(Some),
            (PageMethod::First, Some(at)) if held.stopped => self.first_over_rows_held_above(st, at, held).map(Some),
            _ => unsupported(format!(
                "{how}() on a list whose open read stepped back from a full first window over the rows above it (not pinned)"
            )),
        }
    }

    /// Previous on the top row held, after an open read whose step back stopped at a window of rows above: the client steps up
    /// as First does from that row (`step_up_from_the_rows_held`), holds the rows it read above the rows it held, but answers
    /// false and leaves the cursor on the row it stood on (corpus PR 1969 corpus:"LT PnF Find List Moves"
    /// WD_DayList_TwentyPrevious_ThenPreviousFromTheTopRowHeld_Close `PNo:10[N(-1)=-1:9;R9;...;N(-1)=-1:1;R1;N(-1)=0:1;]`; one
    /// row above, WD_DayList_OpensOnDayTwentyTwo_TwentyPrevious_ThenPrevious_OneRowAbove `PNo:2[N(-1)=-1:1;R1;N(-1)=0:1;]`; no
    /// row above, WD_DayList_OpensOnDayTwentyOne_TwentyPrevious_ThenPrevious_NoRowAbove `PNo:1[N(-1)=0:1;]`; after a read-on,
    /// WD_DayList_NineteenNext_ThirtyNinePrevious_ThenPreviousFromTheTopRowHeld `PNo:10[R10;N(-1)=-1:9;...]`). The same on the
    /// list opened by OpenEdit, a descending view, the part of a ListPlus host behind TestPage.Trap and by Page.RunModal, and a
    /// list of a table's rows by Page.Run under a PageHandler and by SetRecord and Run behind TestPage.Trap
    /// (WD_DayList_OpenEdit_..., WD_DayListDesc_..., WD_DayHost_Trap_PartTwentyPrevious_..., WD_DayHost_RunModal_PartTwentyPrevious_...;
    /// corpus:"LT AI List Paging Order" PageRun_ and PageVarTrap_RecordOnThirtiethOfSixty_TwentyPrevious_...). Close then
    /// reads the cursor row (`rows_held_above_read_at_close`), before any code the close runs (`held_above_close.rs`).
    fn previous_on_top_row_held(&mut self, st: &St, held: HeldAbove) -> Result<bool, Signal> {
        self.close_code_around_previous_on_top_row(st)?;
        // A read-on since the refill (`top_read_last` false) is not in a walk cell.
        let one_window = held.top_read_last && self.measured_refilled_part(st, false);
        let mut new_rows = self.step_up_from_the_rows_held(st, 0, held, one_window)?;
        if one_window && is_a_load(new_rows.len()) {
            return self.move_into_the_window_above(st, new_rows, held).map(|()| true);
        }
        let left_on = new_rows.len();
        let (shown, stored) = {
            let mut s = st.borrow_mut();
            new_rows.append(&mut s.window.take());
            s.window.set_rows(new_rows);
            let triggers_run = s.triggers_run;
            s.window_held_above = Some(HeldAbove {
                rows: s.window.len(),
                stopped: false,
                top_read_last: true,
                previous_on_top_row: Some(PreviousOnTopRow::SteppedUp { left_on, triggers_run }),
                ..held
            });
            (s.window[left_on].shown.clone(), s.window[left_on].stored.clone())
        };
        let rec = self.page_rec(st);
        rec.borrow_mut().fields = shown.into();
        self.set_xrec_fields(st, stored);
        Ok(false)
    }

    /// Whether `st` is a ListPart without page extension that its host's control refilled, on a host the test opened by a
    /// route of the cells: `Page.RunModal(Id, Rec)`, or `OpenEdit` when `open_edit_too`. There Previous on the top row held
    /// reads one window above it (`move_into_the_window_above`; RunModal only, the walk cells of corpus PR 2926), and Previous
    /// on the first row the refill reached reads nothing (`previous_on_the_first_refilled_row`; both routes,
    /// Plain_RunModal_RefillFewerRows_ThenPrevious and its OpenEdit cell).
    fn measured_refilled_part(&self, st: &St, open_edit_too: bool) -> bool {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let s = st.borrow();
        let host = s.host.as_ref().and_then(|(h, _)| h.upgrade());
        let route = host.is_some_and(|host| {
            let extended = !page_of(&engine, &host).extensions.is_empty();
            let h = host.borrow();
            let list_plus = engine.object_facts[h.object as usize].page_type == Some(al_ir::PageType::ListPlus);
            let opened = h.static_run_modal_with_record() || (open_edit_too && h.test_open_edit());
            // A host move or GoTo refills the part by another path than the control's OnValidate, which no cell walks after.
            opened
                && list_plus
                && !extended
                && super::pinned_shape::tree_calls_all_kept(&h)
                && !h.tree_calls.iter().any(|c| {
                    c.part.is_none()
                        && matches!(
                            c.call,
                            TestCall::Page(
                                PageMethod::First
                                    | PageMethod::Last
                                    | PageMethod::Next
                                    | PageMethod::Previous
                                    | PageMethod::GoToRecord
                                    | PageMethod::GoToKey
                            )
                        )
                })
        });
        route
            && page.extensions.is_empty()
            && page.ext_triggers.is_empty()
            && matches!(s.host_refill, HostRefill::Done(RefillFrom::Validate, _))
    }

    /// Previous on the top row a refilled part holds, with a window of rows above it: the part reads that window
    /// (OnNextRecord(-1) and each row), holds it above the rows it held, answers true and stands on the row just above the one
    /// it stood on; the rows of the window read after that row are held, so the moves back over them read nothing
    /// (assumption part-refill-walk-and-first-row, corpus PR 2926: corpus-pr2926:"PAG RFW Moves Tests"
    /// /Plain_RunModal_UpdateOnly_WalkPastTopRow `P1:81 P1:80 P1:79 ... P1:61` over `N(-1)=-1:79;R79;...;N(-1)=-1:60;R60;`, then
    /// Next `Yes|62` reads nothing; Plain_RunModal_Refill_WalkPastTopRow the same over every second day). A window that reaches
    /// the first row of the view is the step-up of `previous_on_top_row_held`, as on a list (measured for 9 rows above, corpus
    /// PR 2038 WD_DayReadHost_RunModal_Refill_ThenTwentyOnePrevious_Ok). A second window, and every move but Next and Previous
    /// inside the rows held, are not measured: refused.
    fn move_into_the_window_above(
        &mut self,
        st: &St,
        mut new_rows: Vec<WindowRow>,
        held: HeldAbove,
    ) -> Result<(), Signal> {
        assume(Assumption::PartRefillWalkAndFirstRow);
        let at = new_rows.len() - 1;
        let (shown, stored) = {
            let mut s = st.borrow_mut();
            new_rows.append(&mut s.window.take());
            s.window.set_rows(new_rows);
            s.window_held_above = Some(HeldAbove {
                rows: s.window.len(),
                top_read_last: true,
                block_read: true,
                ..held
            });
            (s.window[at].shown.clone(), s.window[at].stored.clone())
        };
        self.page_rec(st).borrow_mut().fields = shown.into();
        self.set_xrec_fields(st, stored);
        Ok(())
    }

    /// Previous on the first row a part holds after a host control's refill that filled no window and stepped back to the first
    /// row of the view: it answers false and asks the part nothing (assumption part-refill-walk-and-first-row, corpus PR 2926:
    /// corpus-pr2926:"PAG RFW Moves Tests"/Plain_RunModal_RefillFewerRows_ThenPrevious `05_P = No|1|10|3|`, and its OpenEdit cell).
    pub(super) fn previous_on_the_first_refilled_row(&mut self, st: &St, how: PageMethod) -> Result<bool, Signal> {
        let top = {
            let s = st.borrow();
            let refilled = how == PageMethod::Previous
                && s.refill_read_back_to_first.as_ref().is_some_and(|(len, top)| {
                    *len == s.window.len() && s.window.first().is_some_and(|w| Self::same_key(&w.key, top))
                });
            refilled.then(|| s.window.first().map(|w| w.key.clone())).flatten()
        };
        let Some(top) = top else {
            return Ok(false);
        };
        if !self.measured_refilled_part(st, true) {
            return Ok(false);
        }
        let at_top = Self::same_key(&top, &self.row_key(&self.page_rec(st))?);
        if at_top {
            assume(Assumption::PartRefillWalkAndFirstRow);
        }
        Ok(at_top)
    }

    /// Previous on the first row of the view, the top row held after an open read whose step back reached it and saw
    /// OnNextRecord(-1) answer 0: it answers false and reads nothing (corpus PR 1969
    /// WD_DayList_OpensOnDayFifteen_FourteenPrevious_ThenPrevious_StepBackReachedDayOne `PNo:1[],PNo:1[],`, `close` empty). After a
    /// read-on, when the page read another row last, it answers the same, twice, but Close then reads that row
    /// (WD_DayList_OpensOnDayFifteen_NineteenNext_ThirtyThreePrevious_ThenPreviousTwice `PNo:1[],PNo:1[],`, `close` = `R1;`):
    /// `PreviousOnTopRow::FirstRowAfterReadOn`.
    fn previous_on_the_first_row(&mut self, st: &St, held: HeldAbove) -> Result<bool, Signal> {
        if !held.top_read_last {
            self.close_code_around_previous_on_top_row(st)?;
            let mut s = st.borrow_mut();
            let triggers_run = s.triggers_run;
            if let Some(h) = s.window_held_above.as_mut() {
                h.previous_on_top_row = Some(PreviousOnTopRow::FirstRowAfterReadOn { triggers_run });
            }
        }
        Ok(false)
    }

    /// A move after Previous on the top row held left `previous`. After the step-up, Next and Previous over the rows then held
    /// read nothing, Previous on the first row answers false and reads nothing, and First from the row Previous left the cursor
    /// on goes to the first row and reads nothing, also when that is the row it stands on (corpus PR 1969
    /// WD_DayList_TwentyPrevious_ThenPreviousFromTheTopRowHeld `PYes:9[],NYes:10[],PYes:9[],`,
    /// _ThenPreviousToDayOne `PYes:9[],...,PYes:1[],PNo:1[],`, _ThenPreviousAndFirst `FYes:1[],`; the step-up over no row,
    /// WD_DayList_OpensOnDayTwentyOne_TwentyPrevious_ThenPrevious_NoRowAbove `PNo:1[],`, _ThenPreviousAndFirst_NoRowAbove and
    /// _ThenPreviousTwiceAndFirst_NoRowAbove `FYes:1[],`; after a read-on,
    /// WD_DayList_NineteenNext_ThirtyNinePrevious_ThenPreviousFromTheTopRowHeld `NYes:11[]`). On the first row after a read-on,
    /// Previous again answers false and reads nothing (WD_DayList_OpensOnDayFifteen_NineteenNext_ThirtyThreePrevious_ThenPreviousTwice).
    /// Not measured, refused: Next onto the last row held (a read-on), Last, GoToKey, First from another row, any move but
    /// Previous on the first row after a read-on, and any move after the page read rows again (`read_rows_since`).
    fn move_after_previous_on_top_row(
        &mut self,
        st: &St,
        how: PageMethod,
        held: HeldAbove,
        at: Option<usize>,
        previous: PreviousOnTopRow,
    ) -> Result<Option<bool>, Signal> {
        if Self::read_rows_since(st, previous) {
            return unsupported(format!(
                "{how}() on a list after Previous on its top row held, which read rows again since (not pinned)"
            ));
        }
        let served = match (previous, how, at) {
            (PreviousOnTopRow::SteppedUp { .. }, PageMethod::Next, Some(at)) if at + 2 < held.rows => None,
            (PreviousOnTopRow::SteppedUp { .. }, PageMethod::Previous, Some(at)) if at > 0 => None,
            (_, PageMethod::Previous, Some(0)) => Some(false),
            (PreviousOnTopRow::SteppedUp { left_on, .. }, PageMethod::First, Some(at)) if at == left_on => {
                let (shown, stored) = {
                    let mut s = st.borrow_mut();
                    if let Some(h) = s.window_held_above.as_mut() {
                        h.stepped_up = true;
                    }
                    (s.window[0].shown.clone(), s.window[0].stored.clone())
                };
                self.page_rec(st).borrow_mut().fields = shown.into();
                self.set_xrec_fields(st, stored);
                Some(true)
            }
            _ => {
                return unsupported(format!(
                    "{how}() after Previous on the top row a list held (not pinned after the step-up over the rows above it or on the first row after a read-on)"
                ));
            }
        };
        Ok(served)
    }

    /// Close of `st` reads the row the cursor stands on in each page of it (`st` and its parts) that Previous on the top row held
    /// left in a `PreviousOnTopRow` state. After the step-up it reads nothing with the cursor on the first row of the view, which
    /// the step-up read last (corpus PR 1969 WD_DayList_TwentyPrevious_ThenPreviousFromTheTopRowHeld_Close `close` = `R10;`, after
    /// Previous, Next and Previous `R9;`, after Next from a read-on's step-up `R11;`; on day 1, after First, _ThenPreviousToDayOne
    /// and the step-up over one row or none, `close` empty; the part behind TestPage.Trap reads at the host's Close and by
    /// Page.RunModal at its OK, a list of a table's rows at TestPage.Close and when the PageHandler of Page.Run returns:
    /// `R:R1010`, `R:R1009`). On the first row after a read-on it reads that row
    /// (WD_DayList_OpensOnDayFifteen_NineteenNext_ThirtyThreePrevious_ThenPreviousTwice `close` = `R1;`). A page that read rows
    /// again since, or holds an unsaved row, is refused.
    pub(super) fn rows_held_above_read_at_close(&mut self, st: &St, action: &str, by_test: bool) -> Result<(), Signal> {
        for page in Self::page_and_parts(st) {
            let Some(previous) = page.borrow().window_held_above.and_then(|h| h.previous_on_top_row) else {
                continue;
            };
            if !page.borrow().open {
                continue;
            }
            self.refuse_close_action_after_previous_on_top_row(&page, action, by_test)?;
            if Self::read_rows_since(&page, previous) {
                return unsupported(
                    "closing a list after Previous on its top row held, which read rows again since (not pinned)",
                );
            }
            let unsaved = {
                let (s, p) = (st.borrow(), page.borrow());
                p.cursor != Cursor::Row || p.draft || p.dirty || s.draft || s.dirty
            };
            let rec = self.page_rec(&page);
            let key = self.row_key(&rec)?;
            let at = page.borrow().window.iter().position(|w| Self::same_key(&w.key, &key));
            match (previous, at) {
                (_, Some(_)) if unsaved => {}
                (PreviousOnTopRow::SteppedUp { .. }, Some(0)) => continue,
                (_, Some(at)) => {
                    self.close_code_around_previous_on_top_row(&page)?;
                    self.read_held_row(&page, at)?;
                    continue;
                }
                (_, None) => {}
            }
            return unsupported(
                "closing a list after Previous on its top row held, with an unsaved row or the cursor off the rows held (not pinned)",
            );
        }
        Ok(())
    }

    /// Whether `page` read rows again since Previous on its top row held left `previous`: it ran a page trigger since (the moves
    /// measured after it read no row), or the client's rows were replaced.
    fn read_rows_since(page: &St, previous: PreviousOnTopRow) -> bool {
        let p = page.borrow();
        p.triggers_run != previous.triggers_run()
            || p.stale
            || !p.window.from_start
            || p.window_held_above.is_none_or(|h| h.rows != p.window.len())
    }

    /// The page's own `CurrPage.Update` asked for a refresh (`ask_update_refresh`): marks the rows it holds after its open read
    /// stepped back. BC reads the page again from its cursor row before the next move, as a part's Update from its host control's
    /// OnValidate does (corpus PR 2007 pages/parts/PartRefillFromHostVariable.al, al-runner issue 10401). The refill
    /// (`part_refill_from_host.rs`) serves that read in the shapes it measures and cancels the refresh; elsewhere the refresh
    /// still waits, so a move on the rows held then is refused (`move_from_rows_held_above`). A refresh that landed (the end of
    /// the list's own action or control trigger) read the page again, or refused, before the move.
    pub(super) fn note_update_asked_on_rows_held(st: &St) {
        if let Some(held) = st.borrow_mut().window_held_above.as_mut() {
            held.update_asked = true;
        }
    }

    /// `page` and its parts, shown and hidden.
    pub(super) fn page_and_parts(page: &St) -> Vec<St> {
        let p = page.borrow();
        std::iter::once(page.clone())
            .chain(p.parts.iter().chain(p.hidden_parts.iter()).map(|(_, c)| c.clone()))
            .collect()
    }

    /// First on a list whose open read stopped its step back at a window of rows above, the cursor on row `at` of the rows it
    /// holds: the client reads the row the cursor stands on, reads the top row it holds, then steps up with OnNextRecord(-1),
    /// reading each row, until that answers 0, and stands on the first row; it asks nothing else. With the cursor on the top row
    /// held it reads neither and steps up at once (after a read-on it reads that row first: `step_up_from_the_rows_held`), on a
    /// list and on a part (corpus PR 1899 corpus:"LT PnF Find List Moves"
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
    /// a table's rows by two routes, corpus:"LT AI List Paging Order" PageRun_RecordOnThirtiethOfSixty_First_StepsUpToTheFirstRow
    /// and PageVarTrap_RecordOnThirtiethOfSixty_First_StepsUpToTheFirstRow; assumption list-first-above-held-rows). The rows it then
    /// holds start at the first row of the view; Close reads nothing then (`close` empty in each of those tests). From a row a
    /// read-on read it reads the same (corpus PR 1911 WD_DayList_TwentyNextThenFirst_FromARowTheReadOnRead `FYes:1[R50;R10;...]`,
    /// _TwentyFiveNextThenFirst_ `R55;R10;...`). A descending view on a list whose triggers serve the rows reads the same
    /// (WD_DayListDesc_OpensOnDayThirty_First).
    fn first_over_rows_held_above(&mut self, st: &St, at: usize, held: HeldAbove) -> Result<bool, Signal> {
        assume(Assumption::ListFirstAboveHeldRows);
        let mut new_rows = self.step_up_from_the_rows_held(st, at, held, false)?;
        if new_rows.is_empty() {
            return unsupported(
                "First() on a list whose open read stepped back from a full first window, with no row above the rows it holds (what Close then reads is not modeled)",
            );
        }
        let (shown, stored) = {
            let mut s = st.borrow_mut();
            new_rows.append(&mut s.window.take());
            s.window.set_rows(new_rows);
            s.window_held_above = Some(HeldAbove {
                rows: s.window.len(),
                stopped: false,
                stepped_up: true,
                top_read_last: true,
                ..held
            });
            (s.window[0].shown.clone(), s.window[0].stored.clone())
        };
        self.page_rec(st).borrow_mut().fields = shown.into();
        self.set_xrec_fields(st, stored);
        Ok(true)
    }

    /// The step-up of First and of Previous on the top row held from row `at` of the rows held: the client reads the cursor row and
    /// the top row held, or with the cursor on the top row held only that row, and only when the page read another row last (after
    /// a read-on: corpus PR 1969 WD_DayList_NineteenNext_ThirtyNinePrevious_ThenFirstFromTheTopRowHeld `FYes:1[R10;...]`,
    /// _ThenPreviousFromTheTopRowHeld `PNo:10[R10;...]`; after the open nothing, WD_DayList_TwentyPreviousThenFirst_FromTheTopRowHeld).
    /// Then OnNextRecord(-1) and the read of each row until it answers 0. Returns the rows read, the first row of the view first.
    fn step_up_from_the_rows_held(
        &mut self,
        st: &St,
        at: usize,
        held: HeldAbove,
        one_window: bool,
    ) -> Result<Vec<WindowRow>, Signal> {
        let rec = self.page_rec(st);
        if at > 0 {
            self.read_held_row(st, at)?;
        }
        if at > 0 || !held.top_read_last {
            self.read_held_row(st, 0)?;
        }
        let mut new_rows = Vec::new();
        while !(one_window && is_a_load(new_rows.len())) && self.nav_next(st, -1)? {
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
        Ok(new_rows)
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
    /// Page.Run behind TestPage.Trap and by Page.RunModal) and on a list of a table's rows (corpus:"LT AI List Paging Order"
    /// PageRun_ and PageVarTrap_RecordOnThirtiethOfSixty_NextStepByStep): WD_DayList_OpenEdit_NextStepByStep,
    /// WD_DayListDesc_NextStepByStep, WD_DayHost_Trap_PartOfHundred_NextOntoTheLastRowHeldTwice,
    /// WD_DayHost_RunModal_PartNextStepByStep. Close then reads the cursor row on BC (`close` = `R51;`), which is not modeled
    /// (al-runner issue 9957 PR review).
    fn next_onto_last_row_held(&mut self, st: &St, last: usize) -> Result<bool, Signal> {
        assume(Assumption::ListNextOntoLastHeldRowReadsOn);
        let rec = self.page_rec(st);
        self.read_held_row(st, last - 1)?;
        self.read_held_row(st, last)?;
        let mut new_rows = Vec::new();
        while !fills_a_load(new_rows.len()) && self.nav_next(st, 1)? {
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
                held.at_end = !fills_a_load(new_rows_read);
                held.top_read_last = false;
            }
            (s.window[last].shown.clone(), s.window[last].stored.clone())
        };
        rec.borrow_mut().fields = shown.into();
        self.set_xrec_fields(st, stored);
        Ok(true)
    }

    /// Reads row `at` of the rows the client holds: the row as stored, then the row's population; what it shows is kept.
    pub(super) fn read_held_row(&mut self, st: &St, at: usize) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let stored = st.borrow().window[at].stored.clone();
        rec.borrow_mut().fields = stored.into();
        self.populate_current(st)?;
        let shown = rec.borrow().fields.to_vec();
        st.borrow_mut().window[at].shown = shown;
        Ok(())
    }
}
