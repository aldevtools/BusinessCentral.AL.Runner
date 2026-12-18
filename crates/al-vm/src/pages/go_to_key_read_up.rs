//! GoToKey on a list that opened on the last row of its descending view in a key other than the primary key, the rows above it
//! read up (`read_rows_up_from_the_landed_last_row`; al-runner issues 6363 and 8172).
//!
//! GoToKey on a list that opened on the last row of its descending view in a secondary key, the rows
//! above it read up (al-runner issues 6363, 8172): runs only in the cells of rows held and rows above
//! that corpus:"LT WD Modal GoToKey Desc" measures (`MEASURED_CELLS`). Entry points:
//! `go_to_key_from_the_last_row_read_up` (from `page_go_to_key`).

use super::*;
use al_builtins::record_op::RecordOp;

/// Where the target of a GoToKey stands in the rows read up (the cells of [`MEASURED_CELLS`]).
#[derive(Clone, Copy, PartialEq, Eq)]
enum Target {
    /// The first row of the view (the top of the rows above, or of the rows held when none is above).
    First,
    /// Another row above the rows held.
    Above,
    /// A row of those held.
    Inside,
}

/// The measured cells (rows held by the open read, rows above the top row held, where the target stands) of corpus
/// corpus:"LT WD Modal GoToKey Desc" (WdModalGoToKeyDescSecondary.al, BC 28.4): 30 rows hold 21 with 9 above, the target D30 (first) and D01
/// (last row held: corpus:"LT WD Modal GoToKey Desc"/WD_ModalGoToKey_Descending_First, _Last); 5 rows hold all 5 with none above, target D02 (corpus:"LT WD Modal GoToKey Desc"/WD_ModalGoToKey_Descending_FiveRows);
/// 45 rows hold 21 with 24 above, the targets D45 (first, _45Rows_First), D30 (above the rows held, _45Rows_AboveTheRowsHeld) and D03
/// (inside them, _45Rows_InsideTheRowsHeld); 60 rows hold 21 with 39 above, the target D60 (first, _60Rows_First) only. Any other count or
/// target keeps main's refusal.
const MEASURED_CELLS: [(usize, usize, Target); 7] = [
    (21, 9, Target::First),
    (21, 9, Target::Inside),
    (5, 0, Target::Inside),
    (21, 24, Target::First),
    (21, 24, Target::Above),
    (21, 24, Target::Inside),
    (21, 39, Target::First),
];

/// The most rows above the rows held any measured cell has; a view with more is refused before it is read further.
const MAX_MEASURED_ABOVE: usize = 39;

/// Where row `target` of the rows read up (`above` of them above the rows held) stands.
fn target_at(target: usize, above: usize) -> Target {
    match target {
        0 => Target::First,
        t if t < above => Target::Above,
        _ => Target::Inside,
    }
}

impl Session {
    /// GoToKey on a list that opened as `read_rows_up_from_the_landed_last_row` models, the cursor still on the last row: the client
    /// reads from the top row it holds up to the row before the first of the view, then moves from the first row down one row at a
    /// time, each move reading the row three times and running OnAfterGetCurrRecord, until the key (corpus:"LT WD Modal GoToKey Desc"/WD_ModalGoToKey_Descending_Last
    /// `GoToKey log` `R:D21,...,R:D29,R:D30,R:D30,R:D30,C:D30,R:D29,R:D29,R:D29,C:D29,...,C:D01` for D01 of 30 rows, corpus:"LT WD Modal GoToKey Desc"/WD_ModalGoToKey_Descending_First _First
    /// for D30, corpus:"LT WD Modal GoToKey Desc"/WD_ModalGoToKey_Descending_FiveRows _FiveRows for D02 of 5 rows `R:D05,R:D05,R:D05,C:D05,...,C:D02`). Pinned for a key the view has, in the cells
    /// of `MEASURED_CELLS`; other counts of rows held and above, a target elsewhere in them than a cell measures, a key the view does not have, and a second GoToKey or a move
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
        if !MEASURED_CELLS.iter().any(|&(h, a, _)| (h, a) == (held, above)) {
            return unsupported(
                "GoToKey on a list that opened on the last row of its descending view, with a number of rows held and rows above them that no case measured (not pinned)",
            );
        }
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
        let Some(target) = rows.iter().position(|w| Self::same_key(&w.key, want)) else {
            return unsupported(
                "GoToKey for a key the view does not have, on a list that opened on the last row of its descending view (not pinned)",
            );
        };
        if !MEASURED_CELLS.contains(&(held, above, target_at(target, above))) {
            return unsupported(
                "GoToKey on a list that opened on the last row of its descending view, for a key at a place among the rows that no case measured (not pinned)",
            );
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
        Ok(Value::Boolean(true))
    }

    /// The fields of the top row held and of each row above it up to the first of the view, read on a copy of the record; no
    /// trigger runs. More rows above than the largest measured cell are refused.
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
            if up.len() > MAX_MEASURED_ABOVE {
                return unsupported(
                    "GoToKey on a list that opened on the last row of its descending view, with more rows above the rows it holds than a case measured (not pinned)",
                );
            }
            up.push(probe.borrow().fields.to_vec());
        }
    }
}
