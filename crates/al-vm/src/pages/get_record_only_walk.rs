//! The walk over the rows the client holds on the modal list with OnAfterGetRecord only (al-runner issue 6924). Entry point:
//! `get_record_only_move`, the one owner of what Next, Previous, First and Last read there once the client holds a full load.
//! The late read of the row the page shows is `get_record_only_list.rs`; the load size is `RowBlock`.

use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

impl Session {
    /// A move among rows the client holds, or past them, on the page of `get_record_only_walks` that holds a full load. `None`:
    /// not that page, or a move the cells do not measure; the caller goes on as for every other list.
    ///
    /// - Next onto the last row held, the end of the view not shown yet: a load, from the row before that one on
    ///   (`load_from_the_row_before_the_last`);
    /// - Last with the end not shown: the last row held once more, then every row to the end in one go (corpus pull request 2703,
    ///   "LT WR3 H2 Walk Tests": H2_45_last_ok `last=A20 A21..B22 ok=`, H2_40_last_ok `last=A20 B1..B20 ok=`);
    /// - Next, Previous and First inside the rows held: nothing (H2_45_next_44_first_next_44_ok `first=| ok=`).
    pub(super) fn get_record_only_move(&mut self, st: &St, how: PageMethod) -> Result<Option<bool>, Signal> {
        if !st.borrow().window.holds_a_load() {
            return Ok(None);
        }
        let Some(id) = self.get_record_only_walks(st)? else {
            return Ok(None);
        };
        let key = self.row_key(&self.page_rec(st))?;
        let (at, rows, end_shown) = {
            let s = st.borrow();
            (s.window.at(&key), s.window.len(), s.window.eof)
        };
        let Some(at) = at else {
            return Ok(None);
        };
        // A view of exactly one load: the open showed its end (H2_20_end `n19` reads nothing), and Last keeps the answer of
        // every other list.
        let loads = how == PageMethod::Last || how == PageMethod::Next && at + 2 >= rows;
        if loads && st.borrow().window.holds_one_load() && self.view_row_count(st)? as usize == rows {
            return Ok(None);
        }
        let target = match how {
            PageMethod::First => 0,
            PageMethod::Previous if at > 0 => at - 1,
            PageMethod::Next if at + 1 < rows => at + 1,
            PageMethod::Next if end_shown => return Ok(Some(false)),
            PageMethod::Last if !end_shown => {
                self.load_after_last_held(st, LoadRows::ToEnd)?;
                st.borrow().window.len() - 1
            }
            _ => return Ok(None),
        };
        if how == PageMethod::Next && st.borrow().window.loads_on_at(target) {
            self.load_from_the_row_before_the_last(st)?;
        }
        self.read_client_row(st, target)?;
        assume(id);
        Ok(Some(true))
    }

    /// One load that starts at the row before the last one held, as a GoToKey past the rows held reads (`read_window_block`):
    /// H2_45_end `n19=A19 A20 A21..B17 n39=B16 B17 B18..B22`. A view that ends on the last row held brings no new row: the two
    /// rows are read, and the client counts no row as read last, so that its next call reads the row it shows (H2_40_end
    /// `n39=B19 B20 ok=B20`, H2_60_end, H2_80_next_79_ok, H2_100_next_99_ok; H2_40_next_39_val_ok `val=B20 ..`,
    /// H2_40_next_39_act_ok `act=B20 ..`; a load with new rows leaves OK without a read: H2_41_end, H2_45_end, H2_61_end).
    fn load_from_the_row_before_the_last(&mut self, st: &St) -> Result<(), Signal> {
        let Some(last) = st.borrow().window.last().map(|w| w.stored.clone()) else {
            return Ok(());
        };
        self.page_rec(st).borrow_mut().fields = last.into();
        if !self.nav_next(st, 1)? {
            self.reread_last_rows(st)?;
            st.borrow_mut().window.mark_end_known();
            st.borrow_mut().agr_row = None;
        } else if !self.read_window_block(st)?.0 {
            st.borrow_mut().window.mark_end_known();
        }
        Ok(())
    }

    /// Whether the refresh after an action or a header OnValidate, from the last row of the view, ends its way back after one
    /// load of rows above that row, on the page of `get_record_only_walks`; every other list goes on to the first row (corpus pull
    /// request 2703, "LT WR3 H2 Walk Tests": H2_45_next_44_act_ok `act=B22 S(..) B22 B22..B2 ok=B22`, H2_45_next_44_val_ok,
    /// H2_40_next_39_act_ok `B20 B20..B1 A20 ok=B20`, H2_40_next_39_val_ok). A later row that is not the last is not measured
    /// with more than a load above it: the caller asks only on the last row.
    pub(super) fn get_record_only_one_load_above(&mut self, st: &St) -> Result<bool, Signal> {
        let id = self.get_record_only_walks(st)?;
        if let Some(id) = id {
            assume(id);
        }
        Ok(id.is_some())
    }

    /// Whether page `st` is the page of the H2 cells (corpus pull request 2703, "LT WR3 H2 Walk Tests" on a Worksheet, "LT WR3 H2
    /// List Tests" on a List): the page of `get_record_only_cell`, without the new line, on a stored row of the
    /// rows read from the start of the view, and no GoToKey, GoToRecord or Find...Field since the open. A page that offers the new
    /// line and a list a GoToKey moved keep the answer of every other list. The page of `refilled_get_record_only` walks the same.
    /// Returns the assumption the walk runs under.
    fn get_record_only_walks(&mut self, st: &St) -> Result<Option<Assumption>, Signal> {
        let stands = {
            let s = st.borrow();
            s.cursor == Cursor::Row
                && !s.draft
                && !s.stale
                && !s.dirty
                && !s.new_line
                && s.window.from_start
                && !s.tree_call_set.page_any(|c| {
                    matches!(
                        c,
                        TestCall::Page(
                            PageMethod::GoToKey
                                | PageMethod::GoToRecord
                                | PageMethod::FindFirstField
                                | PageMethod::FindNextField
                                | PageMethod::FindPreviousField
                        )
                    )
                })
        };
        if !stands {
            return Ok(None);
        }
        if let Some(id) = self.refilled_get_record_only(st) {
            return Ok(Some(id));
        }
        Ok(self
            .get_record_only_cell(st)?
            .then_some(Assumption::ListValidateFilterGetRecordOnly))
    }
}
