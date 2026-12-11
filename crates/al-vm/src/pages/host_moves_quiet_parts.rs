//! Host and part moves on the cells' hosts (al-runner issue 10448; probe testpage/parts/FirstStayParts.al, corpus pull
//! request 2005, merged, not pinned yet; through the assumption `host-move-unlinked-parts-keep`). Each rule serves only its
//! cells' pages, line for line, and their rows (`first_stay_cells.rs`), on the calls and rows the cells measure:
//! - the host's GoToKey and Filter.SetFilter on the List or Card host opened with OpenView: a part without a link keeps its
//!   row and runs nothing, a part linked by field terms reads as after a Next or a Previous, and a GoToKey that stays reads no
//!   part (cells 10-13);
//! - a part's own GoToKey onto its second row reads it as its Last does (cells 84, 89);
//! - the Worksheet host opened with OpenView gets its new line for the first-call Last on its three rows (`lend_view_line`;
//!   cell 32).
//!
//! Every other shape runs as main did. Entry points: `quiet_parts` (from `test_page_op`), `quiet_parts_key_before_filter`
//! and `quiet_parts_after_set_filter` (from `filter.rs`), `quiet_moves_still_measured` (from `first_last_stays.rs`),
//! `part_go_to_key_held` (from `rows.rs`), and `lend_view_line` and `end_view_line_step` (from `dirty_step.rs`).

use super::first_stay_cells::{CellsHost, CellsPart, key_is};
use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FilterExpr;
use al_builtins::page_op::PageMethod;

/// How the parts of a measured host read after its GoToKey or SetFilter.
#[derive(Clone, Copy, PartialEq, Debug)]
pub(super) enum QuietParts {
    /// No part reads: a GoToKey onto the row the host stands on (FSP_List_GoToKeyFirst `gotokey1 log` empty; on the Card host
    /// only the host reads, FSP_Card_GoToKeyFirst `gotokey1 log` `H.AGR1;H.AGCR1;`).
    None,
    /// Only the parts linked by field terms read, from their first row (`backward` false) or their last (`backward` true).
    Linked { backward: bool },
}

impl Session {
    /// After the host's GoToKey from the row `before` (`waiting`: the parts whose refresh waited before it): in a measured shape
    /// the parts read as measured and this returns true; otherwise it reads nothing and returns false (main's way).
    pub(super) fn quiet_parts(
        &mut self,
        st: &St,
        before: Option<&super::first_last_stays::RowBefore>,
        waiting: &[(usize, St)],
    ) -> Result<bool, Signal> {
        let Some(before) = before else {
            return Ok(false);
        };
        if !waiting.is_empty() {
            return Ok(false);
        }
        let name = PageMethod::GoToKey;
        match self.quiet_parts_after_go_to_key(st, &before.key)? {
            None => Ok(false),
            Some(QuietParts::None) => Ok(true),
            Some(QuietParts::Linked { backward }) => {
                self.during_host_move(HostMove::moved(name), |s| s.sync_parts_after_move(st, backward))?;
                Ok(true)
            }
        }
    }

    /// The host's key before a `Filter.SetFilter` that `quiet_parts_after_set_filter` may serve, or `None`.
    pub(super) fn quiet_parts_key_before_filter(&mut self, st: &St) -> Result<Option<Vec<Value>>, Signal> {
        let candidate = {
            let s = st.borrow();
            s.host.is_none() && !s.parts.is_empty() && s.open && s.cursor == Cursor::Row && !s.draft
        };
        if !candidate || !self.has_source(st) {
            return Ok(None);
        }
        Ok(Some(self.row_key(&self.page_rec(st))?))
    }

    /// The parts' reads after the host's GoToKey from the row `before` (its key) when the shape is measured, else `None` (main's
    /// way): the host's first call, on row 1, onto row 1 (FSP_*_GoToKeyFirst `gotokey1 log`), or after that GoToKey and a
    /// First, from row 1 onto row 2 (`gotokey2 log` `L.AGR21;L.AGR22;L.AGR21;L.AGR21;L.AGCR21;`, the order of a Next).
    pub(super) fn quiet_parts_after_go_to_key(
        &mut self,
        st: &St,
        before: &[Value],
    ) -> Result<Option<QuietParts>, Signal> {
        let calls = Self::calls_before(st, PageMethod::GoToKey);
        let first_call = matches!(&calls, Some(c) if c.is_empty());
        let after_go_to_key_first = matches!(
            &calls,
            Some(c) if c[..] == [TestCall::Page(PageMethod::GoToKey), TestCall::Page(PageMethod::First)]
        ) && st.borrow().cells_calls_served == 1;
        if !(first_call || after_go_to_key_first)
            || !key_is(before, 1)
            || !self.host_filters_are(st, None)
            || !self.quiet_parts_shape(st)?
        {
            return Ok(None);
        }
        let now = self.row_key(&self.page_rec(st))?;
        let answer = match (first_call, key_is(&now, 1), key_is(&now, 2)) {
            (true, true, _) => Some(QuietParts::None),
            (false, _, true) => Some(QuietParts::Linked { backward: false }),
            _ => None,
        };
        if answer.is_some() {
            cells_call_served(st);
        }
        Ok(answer)
    }

    /// The parts' reads after the host's `Filter.SetFilter` from the row `before` when the shape is measured, else `None`: the
    /// host's first call, on row 1, sets the filter `'2'` on its Entry No. and lands on row 2 (FSP_*_FilterFirst `filter log`:
    /// the order of a Next), or after that SetFilter and a First clears it and lands back on row 1 (`clear log`: the order of a
    /// Previous).
    pub(super) fn quiet_parts_after_set_filter(
        &mut self,
        st: &St,
        before: &[Value],
    ) -> Result<Option<QuietParts>, Signal> {
        let set_filter = TestCall::Other(PageMethod::SetFilter);
        let backward = match Self::calls_before(st, PageMethod::SetFilter) {
            Some(c) if c.is_empty() => false,
            Some(c)
                if c[..] == [set_filter, TestCall::Page(PageMethod::First)] && st.borrow().cells_calls_served == 1 =>
            {
                true
            }
            _ => return Ok(None),
        };
        let now = self.row_key(&self.page_rec(st))?;
        let (from, to, filter) = match backward {
            false => (1, 2, Some(2)),
            true => (2, 1, None),
        };
        if !key_is(before, from)
            || !key_is(&now, to)
            || !self.host_filters_are(st, filter)
            || !self.quiet_parts_shape(st)?
        {
            return Ok(None);
        }
        cells_call_served(st);
        Ok(Some(QuietParts::Linked { backward }))
    }

    /// Before the First after the host's GoToKey or SetFilter that this module served (`first_last_stays.rs`): the host and its
    /// rows are still the cells' (FSP_*_GoToKeyFirst `first log`, `first2 log`; FSP_*_FilterFirst `first log` with the filter
    /// `'2'`, `first2 log` without it).
    pub(super) fn quiet_moves_still_measured(&mut self, st: &St) -> Result<bool, Signal> {
        let filtered = matches!(
            super::pinned_shape::test_moves(&st.borrow()).as_deref(),
            Some([
                TestCall::Other(PageMethod::SetFilter),
                TestCall::Page(PageMethod::First)
            ])
        );
        Ok(matches!(self.cells_host(st), Some(CellsHost::List | CellsHost::Card))
            && self.host_filters_are(st, filtered.then_some(2))
            && self.cells_rows(st, false)?)
    }

    /// The host's record has no filter but, with `entry`, the one `Filter.SetFilter("Entry No.", '<entry>')` sets on its
    /// primary key, and is not marked only.
    fn host_filters_are(&self, st: &St, entry: Option<i32>) -> bool {
        let rec = self.page_rec(st);
        let r = rec.borrow();
        let engine = self.engine();
        let key = engine.program.objects[r.table as usize]
            .table
            .as_ref()
            .and_then(|t| t.keys.first().cloned())
            .unwrap_or_default();
        let filters_ok = match (entry, r.filters.as_slice()) {
            (None, []) => true,
            (Some(n), [f]) => {
                key[..] == [f.field] && f.group == 0 && matches!(&f.expr, FilterExpr::Eq(Value::Integer(k)) if *k == n)
            }
            _ => false,
        };
        filters_ok && !r.marked_only && sorted_by_primary_key(&r)
    }

    /// A GoToKey of part `st` of a measured host (`quiet_parts_shape_but`, the host on row 1 of the cells' rows) from the first
    /// of its two rows onto the second: it reads that row as its Last does, OnAfterGetRecord twice and OnAfterGetCurrRecord
    /// there (FSP_List_PartGoToKeyFirst, FSP_Card_PartGoToKeyFirst `move log` `L.AGR12;L.AGR12;L.AGCR12;U.AGR2;U.AGR2;U.AGCR2;`,
    /// as FSP_List_PartLastFirst), and answers Yes. The two rows the part holds are still the two rows its view shows now.
    /// `None` for any other shape (main's scan).
    pub(super) fn part_go_to_key_held(&mut self, st: &St, want: &[Value]) -> Result<Option<bool>, Signal> {
        let Some(host) = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade()) else {
            return Ok(None);
        };
        let part_shape = {
            let s = st.borrow();
            s.cursor == Cursor::Row && !s.draft && !s.stale && s.window_from_start && s.window.len() == 2
        };
        // Each cell moves with the test's first call on the part, a GoToKey.
        let first_call = matches!(
            super::pinned_shape::test_calls_but_reads(&st.borrow()).as_deref(),
            Some([TestCall::Page(PageMethod::GoToKey)])
        );
        if !part_shape || !first_call || self.cells_part(&host, st).is_none() {
            return Ok(None);
        }
        let now = self.row_key(&self.page_rec(st))?;
        let held: Vec<Vec<Value>> = st.borrow().window.iter().map(|r| r.key.clone()).collect();
        if !Self::same_key(&held[0], &now) || !Self::same_key(&held[1], want) {
            return Ok(None);
        }
        let host_on_first = key_is(&self.row_key(&self.page_rec(&host))?, 1) && self.host_filters_are(&host, None);
        if !host_on_first || !self.quiet_parts_shape_but(&host, st)? || !self.view_keys_are(st, &held)? {
            return Ok(None);
        }
        self.read_client_row(st, 1)?;
        st.borrow_mut().cursor = Cursor::Row;
        cells_call_served(st);
        Ok(Some(true))
    }

    /// The rows the view of `st` shows now are exactly the rows of `keys`, in order.
    fn view_keys_are(&mut self, st: &St, keys: &[Vec<Value>]) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let positions = self.table(&rec)?.keys[0].clone();
        let rows = self.gate_read(|s| s.view_rows(&rec, keys.len() + 1))?;
        Ok(rows.len() == keys.len()
            && rows.iter().zip(keys).all(|(r, k)| {
                let key: Vec<Value> = positions.iter().map(|&p| r[p].clone()).collect();
                Self::same_key(&key, k)
            }))
    }

    /// Before the test's call `call` on `st`: the Worksheet host of the cells (`first_stay_cells.rs`) opened with OpenView, on
    /// row 1 of the cells' three rows, gets its new line for the Last that is the test's first call on it, as BC offers it
    /// there: the Last passes through it (FSP_Wks_LastStays `last log` `H.AGCR0;H.AGR3;...`, cell 32). Every other call runs as
    /// on main, without the line. Returns whether the line was lent (`end_view_line_step`).
    pub(super) fn lend_view_line(&mut self, st: &St, call: Option<TestCall>) -> Result<bool, Signal> {
        let opened = {
            let s = st.borrow();
            s.test_open_view()
                && s.still_as_opened()
                && !s.new_line
                && !s.editable_off
                && s.editable_set_later.is_none()
                && s.hidden_parts.is_empty()
                && s.cursor == Cursor::Row
                && !s.draft
        };
        let first_last = call.is_some()
            && matches!(
                super::pinned_shape::test_moves(&st.borrow()).as_deref(),
                Some([TestCall::Page(PageMethod::Last)])
            );
        if !opened || !first_last || self.cells_host(st) != Some(CellsHost::Worksheet) {
            return Ok(false);
        }
        // The line main would offer the page in edit mode: a repeater that may show it, not a tree (`offers_new_line`).
        if !self.has_repeater(st)
            || self.tree_indentation(st).is_some()
            || self.repeater_line(st)? != super::open::RepeaterLine::Free
        {
            return Ok(false);
        }
        let on_first = key_is(&self.row_key(&self.page_rec(st))?, 1) && self.host_filters_are(st, None);
        if !on_first || !self.parts_untouched(st, None) || !self.cells_rows(st, false)? {
            return Ok(false);
        }
        assume(Assumption::HostMoveUnlinkedPartsKeep);
        st.borrow_mut().new_line = true;
        Ok(true)
    }

    /// After a call `lend_view_line` lent the line to: the page gives it back. The lent Last lands on row 3 of the cells'
    /// three rows (FSP_Wks_LastStays `last2 row` 3), never on the line.
    pub(super) fn end_view_line_step(st: &St, lent: bool) {
        if lent {
            st.borrow_mut().new_line = false;
        }
    }

    /// The test's calls on `st` before the running one, reads left out, when the running one is `running` (a SetFilter is noted
    /// as another method of the filter, `TestCall::Other`); `None` when they were too many to keep.
    fn calls_before(st: &St, running: PageMethod) -> Option<Vec<TestCall>> {
        let mut calls = super::pinned_shape::test_moves(&st.borrow())?;
        match calls.pop()? {
            TestCall::Page(m) | TestCall::Other(m) if m == running => Some(calls),
            _ => None,
        }
    }

    /// The host `st` is the cells' List or Card host (`first_stay_cells.rs`) over the cells' rows, opened by the test with
    /// OpenView and still as it opened, not made read-only, with no part hidden or waiting for a refresh, and its parts
    /// untouched by the test but for reads (`parts_untouched`).
    fn quiet_parts_shape(&mut self, st: &St) -> Result<bool, Signal> {
        self.quiet_parts_shape_except(st, None)
    }

    /// `quiet_parts_shape` of `host` while its part `moving` makes the test's call: the host made no call since it opened, and
    /// the parts moved as in the cells, the linked part first and the free part after it (`parts_untouched`).
    fn quiet_parts_shape_but(&mut self, host: &St, moving: &St) -> Result<bool, Signal> {
        if !matches!(super::pinned_shape::test_moves(&host.borrow()).as_deref(), Some([])) {
            return Ok(false);
        }
        self.quiet_parts_shape_except(host, Some(moving))
    }

    fn quiet_parts_shape_except(&mut self, st: &St, moving: Option<&St>) -> Result<bool, Signal> {
        let opened = {
            let s = st.borrow();
            s.test_open_view()
                && s.still_as_opened()
                && !s.editable_off
                && s.editable_set_later.is_none()
                && s.hidden_parts.is_empty()
        };
        if !opened
            || !matches!(self.cells_host(st), Some(CellsHost::List | CellsHost::Card))
            || !self.parts_waiting_refresh(st).is_empty()
            || !self.parts_untouched(st, moving)
        {
            return Ok(false);
        }
        self.cells_rows(st, false)
    }

    /// Each part of `st` is open, not changed, holding no part and no kept view of its own, and untouched by the test but for
    /// reads. With `moving`, the part making the test's GoToKey: the cells move the linked part first, then the free part
    /// (FSP_*_PartGoToKeyFirst), so the free part moves only after the linked part's GoToKey was served, and no other part
    /// moved.
    fn parts_untouched(&self, st: &St, moving: Option<&St>) -> bool {
        let moving = moving.map(|m| (m, self.cells_part(st, m)));
        let parts = st.borrow().parts.clone();
        parts.iter().all(|(_, child)| {
            let moved_before = match moving {
                Some((m, Some(CellsPart::Free))) if !Rc::ptr_eq(m, child) => {
                    self.cells_part(st, child) == Some(CellsPart::Linked)
                }
                _ => false,
            };
            let c = child.borrow();
            let calls = super::pinned_shape::test_calls_but_reads(&c);
            let calls_ok = match moving {
                Some((m, _)) if Rc::ptr_eq(m, child) => true,
                _ if moved_before => {
                    matches!(calls.as_deref(), Some([TestCall::Page(PageMethod::GoToKey)])) && c.cells_calls_served == 1
                }
                _ => matches!(calls.as_deref(), Some([])),
            };
            c.open && !c.dirty && c.parts.is_empty() && c.part_kept_view.kept().is_none() && calls_ok
        })
    }

    /// Runs `f`, a read one of the gates makes (a count or a Get), and gives `ret_used` back as the call being served had it,
    /// so the gate does not change whether that call's result is used (as `new_host_on_part_access` does).
    pub(super) fn gate_read<T>(&mut self, f: impl FnOnce(&mut Self) -> Result<T, Signal>) -> Result<T, Signal> {
        let used = self.ret_used;
        let r = f(self);
        self.ret_used = used;
        r
    }
}

/// A call of the test on `st` was served as its cell measures it (`PageState::cells_calls_served`).
pub(super) fn cells_call_served(st: &St) {
    assume(Assumption::HostMoveUnlinkedPartsKeep);
    let mut s = st.borrow_mut();
    s.cells_calls_served = s.cells_calls_served.saturating_add(1);
}

/// The record's view is sorted by its primary key, ascending, with no ad hoc sort (as the cells' hosts are).
fn sorted_by_primary_key(r: &al_builtins::value::RecordState) -> bool {
    r.key == 0 && r.ascending && r.adhoc.is_none() && r.field_descending == 0
}
