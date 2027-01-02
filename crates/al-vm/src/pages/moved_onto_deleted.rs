//! A move of a plain list onto a row that a deletion by code took from the table after the list read it. The pinned values are
//! the Y80_Moved_All_* and Y80_Moved_NoNew_* tests of corpus:"LT Y80 Gone Row Tests" (corpus:"LT Y80 Gone Row Tests"/Y80_Moved_All_NextOntoDeleted Next, corpus:"LT Y80 Gone Row Tests"/Y80_Moved_All_PreviousOntoDeleted Previous, corpus:"LT Y80 Gone Row Tests"/Y80_Moved_All_FirstOntoDeleted
//! First, corpus:"LT Y80 Gone Row Tests"/Y80_Moved_All_LastOntoDeleted Last, corpus:"LT Y80 Gone Row Tests"/Y80_Moved_All_GoToKeyDeleted GoToKey on the deleted key, and the same five for the list without the new-row line from corpus:"LT Y80 Gone Row Tests"/Y80_Moved_NoNew_NextOntoDeleted).
//! The list stands on row `c` and one other row of the rows it holds is gone; `c` is the row the cursor stays on or moves from.
//!
//! BC 27 and BC 29: the move logs `R:c;C:c` (not for Last on a list with the new-row line, which logged `N:0;C:0` first), then the
//! page reads its rows again around `c`: `c` and the live rows after it (when there are any), `c` and the live rows before it up
//! (when there are any), then `c` twice and OnAfterGetCurrRecord. The move answers true, the cursor stays on `c`, and the client
//! holds the live rows (a later Next, Previous, First, Last or GoToKey is the plain move over them).
//! BC 28: the move logs `R:c;C:c`; Next logs it once more and stays on `c`; Previous, First and Last go on to the next live row
//! in their direction (the plain move: `R:t;R:t;C:t`). Either way the gone row is no longer held afterwards.
//! Pinned only for the shape of those pages: a plain editable list on a database table in its primary key, no host, no
//! OnFindRecord or OnNextRecord, a whole view of fewer rows than a window, exactly one row gone, `c` alive. Anything else
//! keeps the old refusal (`reread_held_row`). A block of a load or more has its own measured shape (`block_onto_gone`).

use super::state::row_block::LoadRows;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;
use al_builtins::record_op::RecordOp;

impl Session {
    /// Whether the row held at `idx` is still in the table (the page's Rec is left as it was).
    pub(super) fn held_row_alive(&mut self, st: &St, idx: usize) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let saved = rec.borrow().fields.clone();
        let mut key = st.borrow().window[idx].key.clone();
        self.ret_used = true;
        let found = self.record_op(RecordOp::Get, &rec, &mut key);
        rec.borrow_mut().fields = saved;
        Ok(matches!(found?, Value::Boolean(true)))
    }

    /// Whether this version stays after a move onto a gone row instead of reading its rows again.
    pub(super) fn stays_after_gone_move(&self) -> bool {
        self.has(al_version::Gate::MovedOntoDeletedStaysFrom28)
            && !self.has(al_version::Gate::MovedOntoDeletedRefreshesAgainFrom29)
    }

    /// Puts the row held at `idx` into Rec and reads it again.
    pub(super) fn hold_row(&mut self, st: &St, idx: usize) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let stored = st.borrow().window[idx].stored.clone();
        rec.borrow_mut().fields = stored.into();
        self.reread_held_row(st, idx)
    }

    /// `Next`, `Previous` or `First` of a block (`grows_one_block`) onto a held row the table no longer has (corpus PR 2470,
    /// assumption `list-moves-grow-one-block`). With the cursor row alive the cursor row is read again; `Next` drops the
    /// gone row and stays, `Previous` and `First` walk on over every gone row in their direction, staying once more for
    /// each, and land on the first row the table still has with the last gone row as xRec of OnAfterGetCurrRecord (they stay
    /// when that is no row or the cursor row). With the cursor row gone too see `block_leaves_gone`.
    fn block_onto_gone(&mut self, st: &St, how: PageMethod, at: usize, target: usize) -> Result<Option<bool>, Signal> {
        let len = st.borrow().window.len();
        let walks = matches!(how, PageMethod::Previous | PageMethod::First);
        if !(walks || how == PageMethod::Next)
            || self.still_reads_once_more(st)
            || at >= len
            || target >= len
            || self.held_row_alive(st, target)?
        {
            return Ok(None);
        }
        if !self.held_row_alive(st, at)? {
            return self.block_leaves_gone(st, how, at, target);
        }
        assume(Assumption::ListMovesGrowOneBlock);
        // The gone rows the move meets, and the first row behind them that the table still has.
        let mut gone = vec![target];
        let mut lands = None;
        if walks {
            let order: Vec<usize> = match how {
                PageMethod::Previous => (0..target).rev().collect(),
                _ => (target + 1..len).collect(),
            };
            for i in order {
                if self.held_row_alive(st, i)? {
                    lands = Some(i).filter(|i| *i != at);
                    break;
                }
                gone.push(i);
            }
        }
        let before = self.xrec_before_move(st);
        // `Next` onto the last row held, gone, with the end of the view not known: the client loads the rows after it first.
        if how == PageMethod::Next
            && target + 1 == len
            && !st.borrow().window.eof
            && self.load_past_last_held(st, LoadRows::ALoad)? > 0
        {
            return self.stay_after_load_past_gone(st, at, target, before);
        }
        self.hold_row(st, at)?;
        self.populate_current(st)?;
        self.current_record_trigger(st, before.clone())?;
        // Rows drop one at a time, so the indexes above a dropped row move down.
        let (mut at, mut dropped) = (at, Vec::new());
        for (n, g) in gone.iter().enumerate() {
            let shift = |i: usize, d: &[usize]| i - d.iter().filter(|d| **d < i).count();
            let idx = shift(*g, &dropped);
            let stored = st.borrow().window[idx].stored.clone();
            st.borrow_mut().window.drop_gone(idx);
            dropped.push(*g);
            at -= usize::from(idx < at);
            st.borrow_mut().agcr_xrec = Some(stored);
            match lands {
                Some(to) if n + 1 == gone.len() => self.read_client_row(st, shift(to, &dropped))?,
                _ => {
                    self.hold_row(st, at)?;
                    self.populate_current(st)?;
                    self.current_record_trigger(st, before.clone())?;
                }
            }
        }
        Ok(Some(true))
    }

    /// The end of `Next` onto a gone last row held after the load past it brought rows: the last of them is populated and
    /// runs OnAfterGetCurrRecord (xRec the cursor row), then the gone row drops and the cursor row is read again, with the
    /// gone row as xRec (assumption `list-moves-grow-one-block`).
    fn stay_after_load_past_gone(
        &mut self,
        st: &St,
        at: usize,
        target: usize,
        before: Option<Vec<Value>>,
    ) -> Result<Option<bool>, Signal> {
        let Some(last) = st.borrow().window.last().map(|w| w.stored.clone()) else {
            return Ok(None);
        };
        self.page_rec(st).borrow_mut().fields = last.into();
        self.populate_current(st)?;
        self.current_record_trigger(st, before)?;
        let gone = st.borrow().window[target].stored.clone();
        st.borrow_mut().window.drop_gone(target);
        st.borrow_mut().agcr_xrec = Some(gone);
        self.read_client_row(st, at)?;
        Ok(Some(true))
    }

    /// `Next` or `Previous` of a block from a cursor row the table lost, onto a row it lost too: nothing is read again.
    /// `Next` goes to the row before the cursor row, `Previous` to the row before the target, each to the row on the other
    /// side when there is none. OnAfterGetCurrRecord sees as xRec the gone row the move passed last: the target for a
    /// `Previous` that goes back, else the cursor row. Measured with the landing row next to the two gone ones; else the
    /// earlier path.
    fn block_leaves_gone(
        &mut self,
        st: &St,
        how: PageMethod,
        at: usize,
        target: usize,
    ) -> Result<Option<bool>, Signal> {
        let len = st.borrow().window.len();
        let (low, high) = (at.min(target), at.max(target));
        let next = how == PageMethod::Next;
        if !(next || how == PageMethod::Previous) || high - low != 1 {
            return Ok(None);
        }
        // The row `Next` goes to lies before the cursor row, the one of `Previous` before the target: both before `low`
        // for `Previous`, and for `Next` before the cursor row, which is `low`.
        let back = low > 0;
        let to = if back { low - 1 } else { high + 1 };
        if to >= len || !self.held_row_alive(st, to)? {
            return Ok(None);
        }
        assume(Assumption::ListMovesGrowOneBlock);
        let passed = if back && !next { target } else { at };
        let stored = st.borrow().window[passed].stored.clone();
        // A `Previous` that goes back keeps the cursor row held.
        let drops: &[usize] = if back && !next { &[target] } else { &[high, low] };
        let mut to = to;
        for idx in drops {
            st.borrow_mut().window.drop_gone(*idx);
            to -= usize::from(*idx < to);
        }
        st.borrow_mut().agcr_xrec = Some(stored);
        self.read_client_row(st, to)?;
        Ok(Some(true))
    }

    /// The shape the corpus pins (see the module comment).
    fn moved_onto_deleted_shape(&self, st: &St) -> bool {
        let rec = self.page_rec(st);
        let r = rec.borrow();
        let s = st.borrow();
        self.is_list(st)
            && s.host.is_none()
            && s.parts.is_empty()
            && s.cursor == Cursor::Row
            && !s.draft
            && !s.stale
            && !s.action_ran
            && s.open
            && s.window.short_from_start()
            && !s.modal
            && s.window.len() >= 2
            && s.moved_rec_open_partial.is_none()
            && r.key == 0
            && !r.temporary
            && self.has_source(st)
            && self.declares(st, "onaftergetrecord")
            && self.declares(st, "onaftergetcurrrecord")
            && !self.declares(st, "onfindrecord")
            && !self.declares(st, "onnextrecord")
            && self.page_editable(st)
            && self.tree_indentation(st).is_none()
    }

    /// The move `how` of a list standing on the held row `at`, aimed at the held row `target`: `Ok(None)` when the page or the
    /// state is not the pinned shape or the target is still there (the plain move goes on); `Ok(Some(answer))` when the move
    /// was done here. `line_ran`: Last on a list with the new-row line has landed on the line already (`N:0;C:0`).
    pub(super) fn moved_onto_deleted(
        &mut self,
        st: &St,
        how: PageMethod,
        at: usize,
        target: usize,
        line_ran: bool,
    ) -> Result<Option<bool>, Signal> {
        // A block of a load or more has its own measured moves.
        if self.grows_one_block(st)? {
            return self.block_onto_gone(st, how, at, target);
        }
        if !self.moved_onto_deleted_shape(st) || self.still_reads_once_more(st) {
            return Ok(None);
        }
        let len = st.borrow().window.len();
        if at >= len || target >= len || self.held_row_alive(st, target)? {
            return Ok(None);
        }
        let mut alive = Vec::with_capacity(len);
        for i in 0..len {
            alive.push(i != target && self.held_row_alive(st, i)?);
        }
        if !alive[at] || alive.iter().filter(|a| !**a).count() != 1 {
            return Ok(None);
        }
        let kept: Vec<usize> = (0..len).filter(|i| alive[*i]).collect();
        let c_in_kept = kept.iter().position(|i| *i == at).unwrap_or(0);
        let rec = self.page_rec(st);
        let before = self.xrec_before_move(st);
        // The client re-reads the row the cursor stands on.
        self.hold_row(st, at)?;
        if !line_ran {
            self.populate_current(st)?;
            self.current_record_trigger(st, before.clone())?;
        }
        let stays = self.stays_after_gone_move();
        if stays {
            st.borrow_mut().window.remove(target);
            if how == PageMethod::Next {
                self.hold_row(st, at)?;
                self.populate_current(st)?;
                self.current_record_trigger(st, before)?;
                return Ok(Some(true));
            }
            let now = kept.len();
            let next_target = match how {
                PageMethod::First => 0,
                PageMethod::Last => now - 1,
                PageMethod::Previous if c_in_kept > 0 => c_in_kept - 1,
                _ => {
                    return unsupported(
                        "a move onto a deleted row with no live row on that side of the cursor (not pinned)",
                    );
                }
            };
            if next_target == c_in_kept {
                return unsupported("a move onto a deleted row that ends on the row the cursor stands on (not pinned)");
            }
            self.read_client_row(st, next_target)?;
            // Previous from the blank line afterwards reads the row (Y80_Moved_All_LastOntoDeleted BC 28 `previous log`).
            st.borrow_mut().refreshed_after_gone_move = true;
            return Ok(Some(true));
        }
        // BC 27 and BC 29: read the rows again around the cursor row.
        let read_from_c = |s: &mut Self, up: bool, expect: usize| -> Result<Vec<crate::pages::WindowRow>, Signal> {
            let mut rows = Vec::new();
            if expect == 0 {
                return Ok(rows);
            }
            s.hold_row(st, at)?;
            s.populate_current(st)?;
            while s.nav_next(st, if up { -1 } else { 1 })? {
                let key = s.row_key(&rec)?;
                let stored = rec.borrow().fields.to_vec();
                s.populate_current(st)?;
                let shown = rec.borrow().fields.to_vec();
                rows.push(crate::pages::WindowRow { key, stored, shown });
                if rows.len() > expect {
                    break;
                }
            }
            if rows.len() != expect {
                return unsupported(
                    "a move onto a deleted row where the rows read again differ from the rows held (not pinned)",
                );
            }
            Ok(rows)
        };
        let after = read_from_c(self, false, kept.len() - 1 - c_in_kept)?;
        let above = read_from_c(self, true, c_in_kept)?;
        self.hold_row(st, at)?;
        self.populate_current(st)?;
        self.populate_current(st)?;
        let shown = rec.borrow().fields.to_vec();
        let stored = st.borrow().window[at].stored.clone();
        let key = st.borrow().window[at].key.clone();
        self.current_record_trigger(st, before)?;
        let mut window: Vec<crate::pages::WindowRow> = above.into_iter().rev().collect();
        window.push(crate::pages::WindowRow { key, stored, shown });
        window.extend(after);
        {
            let mut s = st.borrow_mut();
            s.window.set_rows(window);
            s.refreshed_after_gone_move = true;
        }
        Ok(Some(true))
    }
}
