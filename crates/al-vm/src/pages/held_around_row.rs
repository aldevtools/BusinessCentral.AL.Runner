//! Which rows the client holds after an action, and which it reads when it moves among them. One rule for the three pages
//! measured: a list with OnAfterGetRecord and OnAfterGetCurrRecord, one with OnAfterGetRecord alone, and one with
//! OnFindRecord and OnNextRecord too (assumption `last-long-list-code`).
//!
//! After an action on row r the client reads r, then one load from r on, r again when rows followed, and one load of rows
//! before r, nearest first. It holds exactly those rows, whatever it held before. Neither end of the view needs to be among
//! them (`AroundRow`): a move onto the last row held reads the next load, `Last` reads on to the end, Previous on the first
//! row held reads one load up, `First` reads up to the first row.
//!
//! Entry points: `reads_around_row` (the shape), `read_ahead_of_row_not_held`, `hold_rows_around` (the block after the
//! action's reads) and `move_around_row` (the four moves).

use super::*;
use crate::pages::state::{AroundRow, NotHeldRow};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;
use al_builtins::record_op::RecordOp;

impl Session {
    /// What an action that left Rec on a row the list did not hold (`held`) leaves for the calls that follow: `stood_on` is
    /// the key the page stood on before it.
    pub(super) fn row_left_outside_held_rows(
        &mut self,
        st: &St,
        held: &[Vec<Value>],
        stood_on: Option<&[Value]>,
    ) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        if st.borrow().cursor == Cursor::Row && !st.borrow().draft && self.stored_row(&rec)?.is_some() {
            let key = self.row_key(&rec)?;
            let tree_shows =
                self.tree_indentation(st).is_some() && st.borrow().tree_shown.iter().any(|k| Self::same_key(k, &key));
            if !held.iter().any(|k| Self::same_key(k, &key)) && tree_shows {
                // A tree whose action left Rec on a row it did not show shows that row with its parent expanded
                // (`apply_tree_cut`; corpus:"LT Y28 Collapsed Tree Tests"/Y28_ActionGetChildAndUpdate: current 2, walk 1,2,3,4).
                // A page with row triggers reads the rows again from that row in the refresh that follows
                // (`read_list_again_from_row_as`, `agr2;agr2;agr3;agr4;agr5;agr2;agr1;agr2;agr2;agcr2`); without a
                // refresh the page reads them again the same way (R7168_ActionGetChildWithoutRefresh, corpus:"LT Y28 Collapsed Tree Tests"/R7168_ActionGetChildWithoutRefresh:
                // the trigger log, current row and shown rows equal those of R7168_ActionGetChildAndRefresh, corpus:"LT Y28 Collapsed Tree Tests"/R7168_ActionGetChildAndRefresh).
                if self.declares(st, "onaftergetrecord") || self.declares(st, "onaftergetcurrrecord") {
                    st.borrow_mut().refresh.ask();
                } else {
                    st.borrow_mut().window.clear();
                    self.arrive(st)?;
                }
            } else if !held.iter().any(|k| Self::same_key(k, &key)) {
                st.borrow_mut().action_landed_on_new_row = match stood_on {
                    Some(before) if Self::same_key(before, &key) => NotHeldRow::StoodOn,
                    _ => NotHeldRow::PutByAction,
                };
            }
        }
        Ok(())
    }

    /// Whether the client reads this list again around the row an action left: the page of `page_moves_by_loads`, on a stored
    /// row with nothing typed, a load of rows or more held, its view as before the action. A row that is not held and stood on
    /// before the action is one the test made with New: its way back goes on to the first row
    /// (corpus:"LT ListRows ActionNew"/NewRowThenAction_Ping30Rows_ReadsLogged).
    pub(super) fn reads_around_row(&mut self, st: &St, key: &[Value]) -> bool {
        let stands = {
            let s = st.borrow();
            s.cursor == Cursor::Row && !s.draft && !s.dirty && s.parts.is_empty() && s.window.holds_a_load()
        };
        stands
            && (Self::held_row_at(st, key).is_some() || st.borrow().action_landed_on_new_row == NotHeldRow::PutByAction)
            && !self.view_changed_by_action(st)
            && self.page_moves_by_loads(st)
    }

    /// `reads_around_row` for the row Rec stands on.
    pub(super) fn list_page_reads_around(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.has_source(st) || !self.is_list(st) || st.borrow().cursor != Cursor::Row {
            return Ok(false);
        }
        let key = self.row_key(&self.page_rec(st))?;
        Ok(self.reads_around_row(st, &key))
    }

    /// An action left a row the client does not hold: it first reads the list from that row, then as after any action.
    /// `row` was just read once.
    pub(super) fn read_ahead_of_row_not_held(&mut self, st: &St, key: &[Value]) -> Result<(), Signal> {
        if std::mem::take(&mut st.borrow_mut().action_landed_on_new_row) != NotHeldRow::PutByAction {
            return Ok(());
        }
        assume(Assumption::LastLongListCode);
        let rec = self.page_rec(st);
        let row = rec.borrow().fields.clone();
        let mut at = key.to_vec();
        self.ret_used = true;
        self.record_op(RecordOp::Get, &rec, &mut at)?;
        self.populate_current(st)?;
        let mut followed = false;
        for _ in 1..load_size() {
            if !self.nav_next(st, 1)? {
                break;
            }
            self.populate_current(st)?;
            followed = true;
        }
        let mut at = key.to_vec();
        self.ret_used = true;
        self.record_op(RecordOp::Get, &rec, &mut at)?;
        if followed {
            self.populate_current(st)?;
        }
        if self.current_record_heard(st) {
            let before = self.xrec_before_move(st);
            self.populate_current(st)?;
            self.current_record_trigger(st, before)?;
        }
        rec.borrow_mut().fields = row;
        Ok(())
    }

    /// The rows the reads after an action brought: `back` before the row, nearest first, and `rows` from the row on. The
    /// table is asked whether the view goes on at either end; a list with OnFindRecord knows an end only when less than a load
    /// came on that side.
    pub(super) fn hold_rows_around(
        &mut self,
        st: &St,
        mut back: Vec<WindowRow>,
        rows: Vec<WindowRow>,
    ) -> Result<(), Signal> {
        let finds = self.declares(st, "onfindrecord");
        let (top, end) = if finds {
            (!fills_a_load(back.len()), !fills_a_load(rows.len()))
        } else {
            let first = back.last().or(rows.first()).map(|w| w.stored.clone());
            let last = rows.last().map(|w| w.stored.clone());
            (!self.view_goes_on(st, first, -1)?, !self.view_goes_on(st, last, 1)?)
        };
        // The reads back to the first row of the view, and one load back from a later row, are pinned for the page's own
        // triggers (corpus:"LT PnG Refresh"/BW_GetRow2_FromRow25_BeyondFirstWindow, BW_GetRow24_FromRow25_RowAboveInWindow).
        if finds || !self.own_listener_or_none(st) || !(top || self.current_record_heard(st)) {
            assume(Assumption::LastLongListCode);
        }
        let read_last = match back.last() {
            Some(row) if !self.current_record_heard(st) => row.key.clone(),
            _ => rows[0].key.clone(),
        };
        back.reverse();
        back.extend(rows);
        let mut s = st.borrow_mut();
        s.window.set_rows(back);
        s.window.from_start = top;
        s.window.eof = end;
        s.window.whole = top && end;
        s.window.read_to_end = false;
        s.window.around_row = Some(AroundRow {
            read_last: Some(read_last),
        });
        Ok(())
    }

    /// Whether the view has a row `step` rows from `row`; no trigger runs and Rec is left as it was.
    fn view_goes_on(&mut self, st: &St, row: Option<Vec<Value>>, step: i32) -> Result<bool, Signal> {
        let Some(row) = row else {
            return Ok(false);
        };
        let probe = Rc::new(RefCell::new(self.page_rec(st).borrow().clone()));
        probe.borrow_mut().fields = row.into();
        self.ret_used = true;
        let moved = self.record_op(RecordOp::Next, &probe, &mut [Value::Integer(step)])?;
        Ok(matches!(moved, Value::Integer(n) if n != 0))
    }

    /// First, Last, Next or Previous among the rows held around an action's row. `None`: the block was read another way, or a
    /// row of it is gone, and the list's other moves answer.
    pub(super) fn move_around_row(&mut self, st: &St, how: PageMethod) -> Result<Option<bool>, Signal> {
        let stands = {
            let s = st.borrow();
            s.window.around_row.is_some() && s.cursor == Cursor::Row && !s.draft && !s.dirty && !s.stale
        };
        if !stands || !self.page_moves_by_loads(st) || !self.held_rows_alive(st) {
            return Ok(None);
        }
        let key = self.row_key(&self.page_rec(st))?;
        let Some(at) = Self::held_row_at(st, &key) else {
            return Ok(None);
        };
        let (last, top, end, blank_line) = {
            let s = st.borrow();
            (s.window.len() - 1, s.window.from_start, s.window.eof, s.new_line)
        };
        let loads = match how {
            PageMethod::Next => at + 1 >= last && !end,
            PageMethod::Last => !end,
            PageMethod::Previous => at == 0 && !top,
            _ => !top,
        };
        // The blank line of a list that offers it is not measured with these loads, nor the moves onto it.
        if blank_line && (loads || how == PageMethod::Last || (how == PageMethod::Next && at == last)) {
            return match top {
                true => Ok(None),
                false => unsupported("a move past the rows an action read on a list with the blank line (not pinned)"),
            };
        }
        // Next and Previous among the rows held are pinned (the same two tests, `log-next` and `log-previous`), and what the list
        // answers from a block read from the first row on.
        let among_held = matches!(how, PageMethod::Next | PageMethod::Previous) && self.current_record_heard(st);
        if loads || self.declares(st, "onfindrecord") || !self.own_listener_or_none(st) || !(top || among_held) {
            assume(Assumption::LastLongListCode);
        }
        let left = self.xrec_before_move(st);
        let (target, reads) = match how {
            PageMethod::Next if at == last => return Ok(Some(false)),
            PageMethod::Next => {
                let target = at + 1;
                if loads {
                    self.load_down(st, at, LoadRows::ALoad)?;
                }
                (target, 2 - usize::from(self.is_read_last(st, target)))
            }
            PageMethod::Previous if at == 0 && !top => match self.load_up(st, at, LoadRows::ALoad)? {
                // Less than a load came: the rows are held now, the cursor stays.
                brought if !fills_a_load(brought) => return Ok(Some(false)),
                brought => (brought - 1, 2),
            },
            PageMethod::Previous if at == 0 => return Ok(Some(false)),
            PageMethod::Previous => (at - 1, 2 - usize::from(self.is_read_last(st, at - 1))),
            PageMethod::Last if !loads && at == last => return Ok(Some(true)),
            PageMethod::Last => {
                if loads {
                    self.load_down(st, at, LoadRows::ToEnd)?;
                }
                (st.borrow().window.len() - 1, 2 - usize::from(loads))
            }
            _ if !loads && at == 0 => return Ok(Some(true)),
            _ => {
                if loads {
                    self.load_up(st, at, LoadRows::ToEnd)?;
                }
                (0, 2 - usize::from(loads))
            }
        };
        self.land_on_held(st, target, reads, left)?;
        Ok(Some(true))
    }

    /// Puts the cursor on the row held at `idx`. Where the current row is heard the row is read `reads` times first.
    fn land_on_held(&mut self, st: &St, idx: usize, reads: usize, left: Option<Vec<Value>>) -> Result<(), Signal> {
        if !self.current_record_heard(st) {
            let shown = st.borrow().window[idx].shown.clone();
            self.page_rec(st).borrow_mut().fields = shown.into();
            self.set_xrec(st);
            return Ok(());
        }
        if reads == 2 {
            self.read_client_row_from(st, idx, false, left)?;
        } else {
            self.assume_subscriber_heard(st);
            self.read_held(st, idx)?;
            self.current_record_trigger(st, left)?;
        }
        self.note_read_last(st, Some(idx));
        Ok(())
    }

    /// A load past the last row held; the last row held is read again before it.
    fn load_down(&mut self, st: &St, at: usize, rows: LoadRows) -> Result<(), Signal> {
        self.read_row_left(st, at)?;
        let brought = self.load_after_last_held(st, rows)?;
        let last = st.borrow().window.len() - 1;
        self.note_read_last(st, (brought > 0).then_some(last));
        Ok(())
    }

    /// The rows before the first one held, nearest first: up to one load, or all of them (`ToEnd`), where the first row
    /// held is read again before them. Rec stands on the row `at` again after it. Answers how many rows came.
    fn load_up(&mut self, st: &St, at: usize, rows: LoadRows) -> Result<usize, Signal> {
        self.read_row_left(st, at)?;
        if rows == LoadRows::ToEnd {
            self.read_held(st, 0)?;
        }
        let rec = self.page_rec(st);
        let first = st.borrow().window[0].stored.clone();
        rec.borrow_mut().fields = first.into();
        let mut brought = Vec::new();
        while rows.reads_on(brought.len()) && self.nav_next(st, -1)? {
            brought.push(self.read_row_into_window(st, None)?);
        }
        let first = brought.last().map(|w| w.stored.clone());
        let top = rows == LoadRows::ToEnd || !self.view_goes_on(st, first, -1)?;
        let new_rows = brought.len();
        {
            let mut s = st.borrow_mut();
            s.window.hold_before(brought);
            s.window.from_start = top;
            s.window.whole = top && s.window.eof;
            let shown = s.window[at + new_rows].shown.clone();
            drop(s);
            rec.borrow_mut().fields = shown.into();
        }
        self.note_read_last(st, (new_rows > 0).then_some(0));
        Ok(new_rows)
    }

    /// Where nobody hears the current row, moving onto a held row reads nothing: a load then reads the row the cursor stands
    /// on first, unless it is the row read last.
    fn read_row_left(&mut self, st: &St, at: usize) -> Result<(), Signal> {
        if self.current_record_heard(st) || self.is_read_last(st, at) {
            return Ok(());
        }
        self.read_held(st, at)
    }

    fn read_held(&mut self, st: &St, idx: usize) -> Result<(), Signal> {
        self.hold_row(st, idx)?;
        self.populate_current(st)
    }

    fn is_read_last(&self, st: &St, idx: usize) -> bool {
        let s = st.borrow();
        let read_last = s.window.around_row.as_ref().and_then(|a| a.read_last.as_ref());
        read_last.is_some_and(|k| Self::same_key(k, &s.window[idx].key))
    }

    fn note_read_last(&self, st: &St, idx: Option<usize>) {
        let mut s = st.borrow_mut();
        let read_last = idx.map(|i| s.window[i].key.clone());
        if let Some(around) = &mut s.window.around_row {
            around.read_last = read_last;
        }
    }
}
