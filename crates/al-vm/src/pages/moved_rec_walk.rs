//! A move of a plain list whose open read held more rows than a window, on the row its OnOpenPage left Rec on
//! (`move_after_long_moved_rec_open`, called by `rows.rs`): First or Last with rows left unread behind the edge walk on
//! from it. The First and Last of a part opened on that row (probe PRs 2164, 2173, 2186 and 2201) read the row it
//! stands on first and walk on to the first or last row of the view, also with rows unread on both sides of the window
//! and a First after a Last or a Last after a First (probe PR 2239 pages/parts/PartOpenMovedRecEdges.al
//! `OpenEdit_ListPart_{First,Last,FirstThenLast,LastThenFirst}_ BothEdgesUnread`); a list's walk is main's.

use super::*;
use crate::pages::state::UnreadEdges;
use crate::pages::state::row_block::is_a_load;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

impl Session {
    /// A move on a plain list whose open read on the row its OnOpenPage left Rec on held more rows than a window
    /// (`PageState::moved_rec_open_partial`: the edges with rows left unread behind them). Next and Previous inside the
    /// rows it holds read the row twice, then OnAfterGetCurrRecord; First and Last onto a held row the same; First with
    /// rows above left unread reads the top row it holds, steps up reading each row to the first of the view, reads
    /// that one again and runs OnAfterGetCurrRecord, and Last below the bottom row likewise
    /// (pages/long-list-open/corpus:"LT Y37 Long List Tests"/LT_C312_List_30Rows_GetRow25 `next log` `R:26;R:26;C:26;`,
    /// `first log` `R:5;R:4;R:3;R:2;R:1;R:1;C:1;`, LT_C312_List_30Rows_GetRow5 `last log`
    /// `R:24;R:25;...;R:30;R:30;C:30;`). Moves past an edge with a second block of 20 unread rows, and Next or Previous
    /// off the rows held, are not pinned, except on a temporary list's own open (below).
    pub(super) fn move_after_long_moved_rec_open(
        &mut self,
        st: &St,
        how: PageMethod,
        edges: UnreadEdges,
    ) -> Result<bool, Signal> {
        let UnreadEdges {
            above: top_unread,
            below: bottom_unread,
            stood_first,
            above_read,
            ..
        } = edges;
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        // A GoToKey or GoToRecord may have read on to the end of the view (the probe's `Call_*Unread` cells: the Next after
        // it reads nothing).
        let bottom_unread = bottom_unread && {
            let last = st.borrow().window.last().map(|w| w.stored.clone());
            match last {
                Some(last) if edges.row_one => self.rows_past(&rec, last, 1)?,
                _ => true,
            }
        };
        let len = st.borrow().window.len();
        let Some(at) = st.borrow().window.iter().position(|w| Self::same_key(&w.key, &key)) else {
            return unsupported("a move on a list that opened on a moved Rec, off the rows it holds (not pinned)");
        };
        // The First and Last of a part opened on the row its OnOpenPage left Rec on, in a state whose moves were
        // measured (`moved_rec_part_moves_measured`), read the row it stands on first when it read another row last,
        // and not the row they land on again (probe PR 2164 pages/parts/PartOpenOnMovedRecCloses.al
        // `OpenEdit_ListPart_NoAsk_PartLastThenNext_ThenClose` `last` `Yes|30|P2;P21;...;P30;`; probe PR 2173
        // `OpenEdit_NoAsk_Row25_PartFirst_ThenClose` `first` `Yes|1|P25;P5;P4;P3;P2;P1;`), in the primary key
        // ascending. Any other part or order walks as a list's (review of runner PR 10543, rounds 5 and 6).
        let part = matches!(how, PageMethod::First | PageMethod::Last)
            && Self::in_primary_key_ascending(&self.page_rec(st).borrow())
            && self.moved_rec_part_moves_measured(st);
        // That part walks every row left unread past its window, up to the first or the last of the view, one at a time
        // (probe PR 2186 pages/parts/PartOpenMovedRecMoveCounts.al, 0 to 21 unread rows:
        // `OpenEdit_ListPart_Last_Unread21Below` `last` `Yes|43|P2;P21;...;P43;`,
        // `OpenEdit_ListPart_First_Unread21Above` `first` `Yes|1|P42;P22;...;P1;`, `close` empty; probe PR 2201
        // pages/parts/PartOpenMovedRecWalksUpdate.al, the same on each supported major, 22, 40 and 100 unread rows:
        // `ListPart_Last_MovedRecUnread100Below_ReadsEveryRowToEnd` `last` `Yes|122|P2;P21;...;P122;`,
        // `ListPart_First_MovedRecUnread100Above_ReadsEveryRowToStart` `first` `Yes|1|P121;P101;...;P1;`, `close`
        // empty). The walk is linear in the rows, so no count is a shape. A list's walk stops at 20 (main).
        let walk = |s: &mut Self, up: bool| -> Result<bool, Signal> {
            if part {
                assume(Assumption::PlainPartGetLaterRow);
            }
            let before = s.xrec_before_move(st);
            // A temporary list's First and Last do the same (the probe's `*Open_30Rows_RecOnRow25` `first-log`, the
            // `*ThenFirst` cells, assumption `temp-list-opens-from-rec`).
            let stood_first = part || stood_first;
            if stood_first && st.borrow().agr_row.as_ref().is_some_and(|k| !Self::same_key(k, &key)) {
                s.populate_current(st)?;
            }
            let edge = if up { 0 } else { len - 1 };
            let stored = st.borrow().window[edge].stored.clone();
            rec.borrow_mut().fields = stored.into();
            s.populate_current(st)?;
            let mut new_rows = Vec::new();
            while s.nav_next(st, if up { -1 } else { 1 })? {
                // A temporary list's own open reads on past a second block (the probe's `LT TE Temp List Edge Tests`,
                // up to 40 rows).
                if !stood_first && is_a_load(new_rows.len()) {
                    return unsupported(
                        "First or Last on a list that opened on a moved Rec, past a second block of 20 rows (not pinned)",
                    );
                }
                let key = s.row_key(&rec)?;
                let stored = rec.borrow().fields.to_vec();
                s.populate_current(st)?;
                new_rows.push(crate::pages::WindowRow {
                    key,
                    stored,
                    shown: rec.borrow().fields.to_vec(),
                });
            }
            if !stood_first {
                s.populate_current(st)?;
            }
            let shown = rec.borrow().fields.clone();
            {
                let mut b = st.borrow_mut();
                if let Some(last) = new_rows.last_mut() {
                    last.shown = shown.into_vec();
                }
                if up {
                    new_rows.reverse();
                    new_rows.append(&mut b.window.take());
                    b.window.set_rows(new_rows);
                } else {
                    b.window.append(&mut new_rows);
                }
                if let Some(e) = b.moved_rec_open_partial.as_mut() {
                    if up {
                        e.above = false;
                    } else {
                        e.below = false;
                    }
                }
            }
            s.current_record_trigger(st, before)?;
            Ok(true)
        };
        // A temporary list's own open (assumption `temp-list-opens-from-rec`): past the edge of the rows held the client
        // reads a block at a time (the probe's `*PastTheTopRow`, `*PastTheBottomRow`, `*Above_*` and `*Below_*`, 1 to 40
        // rows unread). Previous on the top row held reads the block above (`*_10Above_*` and `*_19Above_*` stay); it moves only when that block is the first one
        // read upward and is full. The Next that lands on the bottom row held reads the two rows it stands between and the
        // block below. A second block on the same side is read by `*_21Above_*` and `*_40Above_*` upward (4up: one of the 20
        // presses does not move) and by `*_20Below_*`, `*_21Below_*` and `*_40Below_*` downward (4down).
        if stood_first && !part {
            if how == PageMethod::Previous && at == 0 && top_unread {
                let read = self.read_a_block(st, true, at)?;
                if !above_read && is_a_load(read) {
                    self.read_client_row(st, read - 1)?;
                    return Ok(true);
                }
                return Ok(false);
            }
            if how == PageMethod::Next && at + 2 == len && bottom_unread {
                self.read_a_block(st, false, at)?;
                return Ok(true);
            }
        }
        let target = match how {
            PageMethod::First if top_unread => return walk(self, true),
            PageMethod::Last if bottom_unread => return walk(self, false),
            PageMethod::First => 0,
            PageMethod::Last => len - 1,
            PageMethod::Next if at + 1 < len => at + 1,
            PageMethod::Previous if at > 0 => at - 1,
            PageMethod::Next if !bottom_unread => return Ok(false),
            PageMethod::Previous if !top_unread => return Ok(false),
            _ => {
                return unsupported(format!(
                    "{how}() past the rows a list that opened on a moved Rec holds (not pinned)"
                ));
            }
        };
        self.read_client_row(st, target)?;
        Ok(true)
    }

    /// Reads the block of rows past the edge of the held rows (`up`: above; below, after the held rows from `from` on are
    /// read again) and leaves the page on the row `from` above, `from + 1` below. A block that is not full ends the rows
    /// unread on that side. Returns the rows added.
    pub(super) fn read_a_block(&mut self, st: &St, up: bool, from: usize) -> Result<usize, Signal> {
        let rec = self.page_rec(st);
        let len = st.borrow().window.len();
        let held = |i: usize| st.borrow().window[i].stored.clone();
        if !up {
            for i in from..len {
                rec.borrow_mut().fields = held(i).into();
                self.populate_current(st)?;
            }
        }
        rec.borrow_mut().fields = held(if up { 0 } else { len - 1 }).into();
        let mut new_rows = Vec::new();
        while !is_a_load(new_rows.len()) && self.nav_next(st, if up { -1 } else { 1 })? {
            let key = self.row_key(&rec)?;
            let stored = rec.borrow().fields.to_vec();
            self.populate_current(st)?;
            new_rows.push(crate::pages::WindowRow {
                key,
                stored,
                shown: rec.borrow().fields.to_vec(),
            });
        }
        let read = new_rows.len();
        let row = if up { from + read } else { from + 1 };
        {
            let mut b = st.borrow_mut();
            if up {
                new_rows.reverse();
                new_rows.append(&mut b.window.take());
                b.window.set_rows(new_rows);
            } else {
                b.window.append(&mut new_rows);
            }
            if let Some(e) = b.moved_rec_open_partial.as_mut() {
                if up {
                    e.above = is_a_load(read);
                    e.above_read = true;
                } else {
                    e.below = is_a_load(read);
                }
            }
        }
        let (stored, shown) = {
            let b = st.borrow();
            (b.window[row].stored.clone(), b.window[row].shown.clone())
        };
        rec.borrow_mut().fields = shown.into();
        self.set_xrec_fields(st, stored);
        Ok(read)
    }
}
