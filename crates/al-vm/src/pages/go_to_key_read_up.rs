//! GoToKey on a list that opened on the last row of its descending view in a key other than the primary key, the rows above it
//! read up (`read_rows_up_from_the_landed_last_row`; al-runner issues 6363 and 8172). The rule is in the doc of
//! `go_to_key_from_the_last_row_read_up`; seven cells of it are pinned (`PINNED_CELLS`), the rest runs under the assumption
//! `go-to-key-read-up-rule`. Entry point: `go_to_key_from_the_last_row_read_up` (from `page_go_to_key`).

use super::*;
use al_builtins::record_op::RecordOp;

/// Where the target of a GoToKey stands in the rows read up (the cells of [`PINNED_CELLS`]).
#[derive(Clone, Copy, PartialEq, Eq)]
enum Target {
    /// The first row of the view (the top of the rows above, or of the rows held when none is above).
    First,
    /// Another row above the rows held.
    Above,
    /// A row of those held.
    Inside,
}

/// The cells (rows held by the open read, rows above the top row held, where the target stands) that corpus
/// corpus:"LT WD Modal GoToKey Desc" pins (WdModalGoToKeyDescSecondary.al): 30 rows hold 21 with 9 above, the target D30 (first) and D01
/// (inside: corpus:"LT WD Modal GoToKey Desc"/WD_ModalGoToKey_Descending_First, _Last); 5 rows hold all 5 with none above, target D02 (corpus:"LT WD Modal GoToKey Desc"/WD_ModalGoToKey_Descending_FiveRows);
/// 45 rows hold 21 with 24 above, the targets D45 (first, _45Rows_First), D30 (above the rows held, _45Rows_AboveTheRowsHeld) and D03
/// (inside them, _45Rows_InsideTheRowsHeld); 60 rows hold 21 with 39 above, the target D60 (first, _60Rows_First). A run in one of them
/// reads no assumption; it does not decide whether the rule runs.
const PINNED_CELLS: [(usize, usize, Target); 7] = [
    (21, 9, Target::First),
    (21, 9, Target::Inside),
    (5, 0, Target::Inside),
    (21, 24, Target::First),
    (21, 24, Target::Above),
    (21, 24, Target::Inside),
    (21, 39, Target::First),
];

/// Where row `target` of the rows read up (`above` of them above the rows held) stands.
fn target_at(target: usize, above: usize) -> Target {
    match target {
        0 => Target::First,
        t if t < above => Target::Above,
        _ => Target::Inside,
    }
}

impl Session {
    /// GoToKey on a list that opened as `read_rows_up_from_the_landed_last_row` models, the cursor still on the last row (the rule;
    /// corpus:"LT WD Modal GoToKey Desc"/WD_ModalGoToKey_Descending_Last `GoToKey log`
    /// `R:D21,...,R:D29,R:D30,R:D30,R:D30,C:D30,R:D29,R:D29,R:D29,C:D29,...,C:D01` for D01 of 30 rows, _First for D30, _FiveRows for D02 of 5 rows
    /// `R:D05,R:D05,R:D05,C:D05,...,C:D02`; every other count of rows, target and missing key: assumption `go-to-key-read-up-rule`):
    /// 1. the client reads the rows above the top row it holds, from that row up to the row before the first one of the view, one
    ///    read each and no row twice;
    /// 2. from the first row it moves down one row at a time, each move reading the row three times and running OnAfterGetCurrRecord;
    /// 3. it stops on the row with the key and answers Yes; when the view has no row with the key it stops on the last row of
    ///    the view, after every row, and answers No.
    ///
    /// A key at any place, any count of rows above, and a key the view does not have all follow the steps. A second GoToKey or a move
    /// after it are refused.
    pub(super) fn go_to_key_from_the_last_row_read_up(&mut self, st: &St, want: &[Value]) -> Result<Value, Signal> {
        let rec = self.page_rec(st);
        let here = self.row_key(&rec)?;
        let on_last = {
            let s = st.borrow();
            s.read_up_from_last == ReadUpFromLast::Opened
                && s.cursor == Cursor::Row
                && !s.draft
                && !s.stale
                && s.window.last().is_some_and(|w| Self::same_key(&w.key, &here))
        };
        if !on_last {
            return unsupported(
                "GoToKey on a list that opened on the last row of its descending view in a key other than the primary key, after a move or a GoToKey (not pinned)",
            );
        }
        let up = self.rows_up_from_the_top_held(st, &rec)?;
        let held = st.borrow().window.len();
        let above = up.len() - 1;
        let table = self.table(&rec)?;
        let mut rows: Vec<crate::pages::WindowRow> = up
            .iter()
            .rev()
            .map(|f| crate::pages::WindowRow {
                key: table.primary_key(f),
                stored: f.clone(),
                shown: f.clone(),
            })
            .collect();
        rows.extend(st.borrow().window.iter().skip(1).cloned());
        let found = rows.iter().position(|w| Self::same_key(&w.key, want));
        let target = found.unwrap_or(rows.len() - 1);
        if found.is_none_or(|t| !PINNED_CELLS.contains(&(held, above, target_at(t, above)))) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::GoToKeyReadUpRule);
        }
        // The reads up to the row before the first one.
        for f in up.iter().take(up.len() - 1) {
            rec.borrow_mut().fields = f.clone().into();
            self.populate_current(st)?;
        }
        {
            let mut s = st.borrow_mut();
            s.window = rows;
            s.window_from_start = true;
            s.read_up_from_last = ReadUpFromLast::WalkedFromFirst;
        }
        for i in 0..=target {
            let r = self.read_client_row_in(st, i, true);
            self.torn_down_on_error(st, r)?;
        }
        Ok(Value::Boolean(found.is_some()))
    }

    /// The index in the window of the row the cursor stands on after the walk of `go_to_key_from_the_last_row_read_up`.
    fn walked_cursor_index(&mut self, st: &St) -> Result<usize, Signal> {
        let rec = self.page_rec(st);
        let here = self.row_key(&rec)?;
        let at = st.borrow().window.iter().position(|w| Self::same_key(&w.key, &here));
        at.ok_or_else(|| Signal::unsupported("a move on a list that left the rows its GoToKey walked (not pinned)"))
    }

    /// Next after that walk (corpus branch probe-gotokey-read-up-matrix, `*_Then_Next`, assumption `go-to-key-read-up-rule`): the next row
    /// of the view is read like a row of the walk, three reads and OnAfterGetCurrRecord, and the cursor moves onto it (Yes); on the
    /// last row of the view Next reads nothing and answers No.
    pub(super) fn next_after_the_walk(&mut self, st: &St) -> Result<Value, Signal> {
        let at = self.walked_cursor_index(st)?;
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::GoToKeyReadUpRule);
        if at + 1 == st.borrow().window.len() {
            return Ok(Value::Boolean(false));
        }
        let r = self.read_client_row_in(st, at + 1, true);
        self.torn_down_on_error(st, r)?;
        Ok(Value::Boolean(true))
    }

    /// A second GoToKey after that walk (`*_Then_First`, `*_Then_Last`): onto a row below the cursor it walks down like the first, onto
    /// the first row of the view from the last row it reads that row once (three reads and OnAfterGetCurrRecord). Another
    /// move, a key the view does not have and the row it stands on are refused.
    pub(super) fn go_to_key_after_the_walk(&mut self, st: &St, want: &[Value]) -> Result<Value, Signal> {
        let at = self.walked_cursor_index(st)?;
        let (target, last) = {
            let s = st.borrow();
            (
                s.window.iter().position(|w| Self::same_key(&w.key, want)),
                s.window.len() - 1,
            )
        };
        let reads: Vec<usize> = match target {
            Some(t) if t > at => (at + 1..=t).collect(),
            Some(0) if at == last => vec![0],
            _ => {
                return unsupported(
                    "a second GoToKey on a list that opened on the last row of its descending view, for a key the first one did not move over (not pinned)",
                );
            }
        };
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::GoToKeyReadUpRule);
        for i in reads {
            let r = self.read_client_row_in(st, i, true);
            self.torn_down_on_error(st, r)?;
        }
        Ok(Value::Boolean(true))
    }

    /// The fields of the top row held and of each row above it up to the first of the view, read on a copy of the record; no
    /// trigger runs.
    fn rows_up_from_the_top_held(
        &mut self,
        st: &St,
        rec: &Rc<RefCell<RecordState>>,
    ) -> Result<Vec<Vec<Value>>, Signal> {
        let top = st.borrow().window[0].key.clone();
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        self.ret_used = true;
        if !matches!(
            self.record_op(RecordOp::Get, &probe, &mut top.clone())?,
            Value::Boolean(true)
        ) {
            return unsupported("GoToKey on a list whose top row held is gone from the table (not pinned)");
        }
        let mut up = vec![probe.borrow().fields.to_vec()];
        loop {
            self.ret_used = true;
            if !matches!(self.record_op(RecordOp::Next, &probe, &mut [Value::Integer(-1)])?, Value::Integer(n) if n != 0)
            {
                return Ok(up);
            }
            up.push(probe.borrow().fields.to_vec());
        }
    }
}
