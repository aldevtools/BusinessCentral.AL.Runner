//! The moves of a page that walks the rows it lists (`SplitLines`) and not the rows of its view: `First`, `Last`, `Next`,
//! `Previous`, the steps of the three `Find...Field` searches, and a `GoToKey` behind a blank line. Measured on BC 28.5, a List
//! and a part alike (corpus branch probe-autosplitkey-numbering, "ASN Listed Moves"): a line typed with the key 35 below 10 leaves
//! the list 10, 35, 20, 30, every move steps along it and none reads the rows again.
//!
//! The list is walked where it is not the view (`SplitLines::is_not_the_view`), on a page whose reads no trigger sees. Every
//! other page keeps the moves of `rows.rs`. A step that lands where those land is no assumption, any other one is.
//!
//! Entry points: `walks_split_list`, `split_list_move` (by `page_move`), `split_line_now`, `split_land_on` (by
//! `page_find_field`), `split_key_behind_blank_line` (by `page_go_to_key`).

use super::*;

/// Where a move leads in the list.
enum Step {
    Line(usize),
    /// The blank line below the last listed row, which the list does not hold yet.
    NewBlank,
    Stay,
}

impl SplitLines {
    /// The list shows a blank line between two rows, or a saved line at another place than its key has in the view.
    fn is_not_the_view(&self) -> bool {
        let mut below_first_row = self.rows.iter().skip_while(|r| r.is_none()).skip_while(|r| r.is_some());
        self.out_of_order || below_first_row.any(Option::is_some)
    }

    /// The current line stands between the keys of the rows listed right above and below it.
    pub(super) fn in_key_order(&self) -> bool {
        let (above, below) = self.rows.split_at(self.cur.min(self.rows.len()));
        let Some(Some(key)) = below.first() else { return true };
        let less = |a: &RowKey, b: &RowKey| {
            let order = a.iter().zip(b).map(|(a, b)| ops::compare(a, b).ok());
            order.flatten().find(|o| o.is_ne()).is_none_or(|o| o.is_lt())
        };
        above.iter().rev().flatten().next().is_none_or(|a| less(a, key))
            && below.iter().skip(1).flatten().next().is_none_or(|b| less(key, b))
    }

    /// The line `how` goes to from line `from`. `None`: past the rows a list of a full load holds.
    fn step(&self, how: PageMethod, from: usize) -> Option<Step> {
        let last_row = self.rows.iter().rposition(Option::is_some)?;
        let step = match how {
            PageMethod::First => Step::Line(self.rows.iter().position(Option::is_some)?),
            PageMethod::Last => Step::Line(last_row),
            PageMethod::Previous => from.checked_sub(1).map_or(Step::Stay, Step::Line),
            _ if self.rows.get(from)?.is_none() => Step::Stay,
            _ if from + 1 < self.rows.len() => Step::Line(from + 1),
            _ => Step::NewBlank,
        };
        let known = match step {
            _ if self.rows.len() < load_size() => true,
            Step::Line(to) => !matches!(how, PageMethod::First | PageMethod::Last) && to > 0 && to < last_row,
            Step::NewBlank => false,
            Step::Stay => from > 0,
        };
        known.then_some(step)
    }
}

impl Session {
    /// The moves of page `st` walk its list (see the module comment).
    pub(in crate::pages) fn walks_split_list(&self, st: &St) -> bool {
        let own = {
            let split = &st.borrow().split;
            !split.read_again && split.is_not_the_view()
        };
        own && self.split_reads_unseen(st)
    }

    /// The place of the page's current line in the list; `None`: it is not listed.
    pub(in crate::pages) fn split_line_now(&mut self, st: &St) -> Result<Option<usize>, Signal> {
        if st.borrow().split.rows.is_empty() {
            return Ok(None);
        }
        if !Self::on_listed_row(st) {
            return Ok(Some(st.borrow().split.cur));
        }
        let key = self.row_key(&self.page_rec(st))?;
        Ok(st.borrow().split.position(&key))
    }

    /// The move `how` along the list, after the line the page left was saved; `anchor` is the row that line was started below.
    /// `None`: the page does not walk its list, and the move reads the rows again.
    pub(in crate::pages) fn split_list_move(
        &mut self,
        st: &St,
        how: PageMethod,
        anchor: Option<&[Value]>,
    ) -> Result<Option<bool>, Signal> {
        let from = match self.walks_split_list(st) {
            true => self.split_line_now(st)?,
            false => None,
        };
        let step = from.and_then(|from| st.borrow().split.step(how, from));
        let Some(step) = step else {
            SplitLines::rows_read_again(st);
            return Ok(None);
        };
        let offers_line = st.borrow().new_line && !self.part_control_read_only(st);
        let to = match step {
            Step::Line(to) => Some(to),
            Step::NewBlank if offers_line => {
                let rows = &mut st.borrow_mut().split.rows;
                rows.push(None);
                Some(rows.len() - 1)
            }
            _ => None,
        };
        let key = to.and_then(|to| st.borrow().split.rows[to].clone());
        let as_main = match (self.split_view_target(st, how, anchor)?, &key) {
            (Some(Some(view)), Some(key)) => Self::same_key(&view, key),
            (Some(None), None) => true,
            _ => false,
        };
        if let Some(to) = to
            && !self.split_land_on(st, to)?
        {
            return Ok(None);
        }
        if !as_main {
            assume(Assumption::AutoSplitKeyListedLines);
        } else if to.is_some_and(|to| to + 1 == st.borrow().split.rows.len()) {
            // The blank line below the last row, reached as in "Test Page New Row Line Tests".
            let split = &mut st.borrow_mut().split;
            split.pinned = split.place() == (1, 1);
        }
        Ok(Some(to.is_some()))
    }

    /// The page goes to line `to` of its list, and keeps the list. `false`: the row is not stored any more, and the page
    /// reads its rows again.
    pub(in crate::pages) fn split_land_on(&mut self, st: &St, to: usize) -> Result<bool, Signal> {
        let mut lines = st.borrow().split.clone();
        lines.cur = to;
        match &lines.rows[to] {
            Some(key) => {
                let rec = self.page_rec(st);
                let Some(row) = self.split_stored_row(&rec, key)? else {
                    SplitLines::rows_read_again(st);
                    return Ok(false);
                };
                rec.borrow_mut().fields = row.into();
                st.borrow_mut().cursor = Cursor::Row;
                let arrived = self.arrive(st);
                self.torn_down_on_error(st, arrived)?;
            }
            None => {
                self.land_on_new_line(st)?;
                lines.pinned = false;
            }
        }
        st.borrow_mut().split = lines;
        Ok(true)
    }

    /// The key of the row `rows.rs` goes to with `how`, in the order of the view (`Some(None)`: no row, so the blank line or the
    /// line it stands on). `None`: it refuses the move.
    fn split_view_target(
        &mut self,
        st: &St,
        how: PageMethod,
        anchor: Option<&[Value]>,
    ) -> Result<Option<Option<RowKey>>, Signal> {
        let on_row = Self::on_listed_row(st);
        if let (PageMethod::First | PageMethod::Previous, Some(anchor), true) = (how, anchor, on_row)
            && self.saved_row_out_of_key_order(st, anchor.to_vec())?
        {
            return Ok(None);
        }
        let at = Rc::new(RefCell::new(self.page_rec(st).borrow().clone()));
        if let (PageMethod::Next, Some(anchor), true) = (how, anchor, on_row)
            && st.borrow().split.out_of_order
        {
            at.borrow_mut().fields = anchor.to_vec().into();
        }
        let (op, mut by) = match (how, on_row) {
            (PageMethod::First, _) => (RecordOp::FindFirst, vec![]),
            (PageMethod::Last, _) | (PageMethod::Previous, false) => (RecordOp::FindLast, vec![]),
            (PageMethod::Previous, true) => (RecordOp::Next, vec![Value::Integer(-1)]),
            (_, true) => (RecordOp::Next, vec![Value::Integer(1)]),
            (_, false) => return Ok(Some(None)),
        };
        self.ret_used = true;
        let found = match self.record_op(op, &at, &mut by)? {
            Value::Integer(n) => n != 0,
            found => matches!(found, Value::Boolean(true)),
        };
        Ok(Some(if found { Some(self.row_key(&at)?) } else { None }))
    }

    /// `GoToKey` looks for the key from the first line down and stops at a blank line: a row below one is not found.
    pub(in crate::pages) fn split_key_behind_blank_line(&mut self, st: &St, want: &[Value]) -> bool {
        let behind = self.walks_split_list(st) && {
            let split = &st.borrow().split;
            let blank = split.rows.iter().position(Option::is_none);
            blank.is_some() && split.position(want) > blank
        };
        if behind {
            assume(Assumption::AutoSplitKeyListedLines);
        }
        behind
    }
}
