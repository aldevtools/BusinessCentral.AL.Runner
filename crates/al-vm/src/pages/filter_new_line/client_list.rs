//! The list the client of `filter_new_line.rs` moves in after `CurrPage.SaveRecord` alone stored the line: it does not read its
//! rows again (the p_, q_ and t_ cells of `list-header-filter-new-line`, BC 28.5). It holds the rows from before the store in
//! their order. At the place of the line stands the stored row when the view has it, else the line. With the stored row in
//! the list and the end of the view known, the line is behind the last row.
//!
//! A move lands on one place of the list (`list_move` has the table). A row there that a filter of the action took out of the
//! view is read once and dropped, then the row before it is tried, else the row after it (`land`). Entry points:
//! `client_list` (by `client_keeps_rows`), `list_serves` (by `filter_line_call_begins`) and `list_move` (by
//! `filter_line_move`).

use super::*;

/// One place of the list.
#[derive(Clone, Debug)]
enum Item {
    Row(Key),
    Line,
}

/// The list and the place the page stands on. Without a place no cell says where the line is, so every move is refused.
#[derive(Clone, Debug)]
pub(super) struct ClientList {
    items: Vec<Item>,
    at: usize,
    /// The stored row with the values the page shows for it, when the view had it.
    stored: Option<WindowRow>,
    /// A move dropped a row. No cell steps back from the first place after that.
    dropped: bool,
    /// A move of the list landed. On BC 29.0 the line behind a dropped row is measured for the first move and
    /// after a drop.
    moved: bool,
}

impl ClientList {
    /// `New()` started a line from the line of this list: no cell moves after that, so every move is refused.
    pub(super) fn forget_place(&mut self) {
        self.items.clear();
    }

    /// Whether the row at place `at` stands in the list a second time behind it: Last loaded the stored row again.
    fn loaded_again(&self, at: usize, key: &Key) -> bool {
        self.row_keys(at + 1).any(|other| Session::same_key(other, key))
    }

    /// The keys of the rows from place `from` on.
    fn row_keys(&self, from: usize) -> impl Iterator<Item = &Key> {
        self.items.iter().skip(from).filter_map(|item| match item {
            Item::Row(key) => Some(key),
            Item::Line => None,
        })
    }
}

/// Whether the view has, or may have, rows above the first row the page holds.
fn rows_above(st: &St, line: &FilterLine) -> bool {
    line.load_above || !st.borrow().window.from_start
}

impl Session {
    /// Whether the list serves the move `how` of the test. No cell has rows of the view above the first row held, so a
    /// First, and a Previous from the first place, are not served there. The writes after the store that a cell has are a
    /// Modify or Delete of a row of the list, or a `DeleteAll` of the stored row, so no move is served after another one.
    /// `filter_line_call_begins` refuses a move that is not served.
    pub(super) fn list_serves(&mut self, st: &St, line: &FilterLine, how: PageMethod) -> Result<bool, Signal> {
        let (Some(list), Some(stored_at)) = (&line.list, &line.stored_at) else {
            return Ok(false);
        };
        let rec = self.page_rec(st);
        let table = self.table(&rec)?.object;
        let at_top = how == PageMethod::First || how == PageMethod::Previous && list.at == 0;
        // A row a move dropped from the list is still one the page holds.
        let held = held_keys(st);
        let keys: Vec<&Key> = list.row_keys(0).chain(&held).chain([&stored_at.own]).collect();
        let stored_gone = self.row_by_key(&rec, &stored_at.own)?.is_none();
        let writes = self.only_measured_writes_since(stored_at.writes, table, Some((&keys, stored_gone)));
        Ok(!(at_top && rows_above(st, line)) && writes)
    }

    /// The list after the store: `stored` is the stored row as the page read it when the view has it. A line a filter landed on
    /// is behind the last row held; a line `New()` started from the first row held, while the end of the view is not
    /// known, is behind that row. No other place is measured. The list says where the stored row stands, so the row `New()` was
    /// called on (`PageState::after_new`) no longer orders the moves (the p_*_45_* cells with a Previous).
    pub(super) fn client_list(st: &St, line: &FilterLine, stored: Option<WindowRow>) -> ClientList {
        st.borrow_mut().take_after_new();
        let held = held_keys(st);
        let eof = st.borrow().window.eof;
        let place = match &line.stood {
            Stood::Started(Some(from)) if !eof => {
                let first = held.first().is_some_and(|key| Self::same_key(key, from));
                first.then_some(1)
            }
            Stood::Started(_) => None,
            _ => eof.then_some(held.len()),
        };
        // A line that has a list already: a second store there has no cell.
        let Some(at) = place.filter(|_| line.list.is_none()) else {
            return ClientList {
                items: Vec::new(),
                at: 0,
                stored,
                dropped: false,
                moved: false,
            };
        };
        let mut items: Vec<Item> = held.into_iter().map(Item::Row).collect();
        items.insert(at, stored.as_ref().map_or(Item::Line, |row| Item::Row(row.key.clone())));
        if stored.is_some() && eof {
            items.push(Item::Line);
        }
        ClientList {
            items,
            at,
            stored,
            dropped: false,
            moved: false,
        }
    }

    /// A move in the list; gives its answer.
    ///
    /// | move | from | answer |
    /// |---|---|---|
    /// | Next | the line | false, nothing runs |
    /// | Next | a row | lands on the next place; the line shows once |
    /// | Previous | the first place | false, nothing runs; refused after a move dropped a row |
    /// | Previous | another place | lands on the one before; the line shows twice |
    /// | First | the first place | nothing runs; true on a row |
    /// | First | another place | lands on the first; the line shows twice, then the answer is false; a drop may refuse it (`land`) |
    /// | Last | the end is known | the line shows once from a row, twice from the line, then lands on the last row |
    /// | Last | the end is not known | loads the rows after the last one held, the line shows once, then lands on the last row |
    pub(super) fn list_move(
        &mut self,
        st: &St,
        line: &mut FilterLine,
        list: &mut ClientList,
        how: PageMethod,
    ) -> Result<bool, Signal> {
        use PageMethod::{First, Last, Next, Previous};
        if list.items.is_empty() {
            return unsupported(UPDATE_ON_NO_ROW);
        }
        let on_line = line.cursor.is_none();
        let (to, shows) = match how {
            Next if on_line => return Ok(false),
            Next => (list.at + 1, 1),
            Previous if list.at == 0 && !list.dropped => return Ok(false),
            Previous if list.at == 0 => return unsupported(UPDATE_ON_NO_ROW),
            Previous => (list.at - 1, 2),
            First if list.at == 0 => return Ok(!on_line),
            First => (0, 2),
            Last => {
                let end_known = st.borrow().window.eof;
                if !end_known {
                    self.list_load_to_end(st, line, list)?;
                }
                for _ in 0..1 + usize::from(end_known && on_line) {
                    self.client_line(st, line)?;
                }
                let last = list.items.iter().rposition(|item| matches!(item, Item::Row(_)));
                (last.unwrap_or(0), 0)
            }
            _ => return unsupported(UPDATE_ON_NO_ROW),
        };
        self.land(st, line, list, how, (to, shows))?;
        list.moved = true;
        Ok(how != First || line.cursor.is_some())
    }

    /// The page lands on place `to`, which shows the line `shows` times when it is the line. The versions differ in what a Next
    /// onto a row outside the view does (`al_version::list_new_line_next_stays_on_left_row`): where it does not go back, only the
    /// line behind that row is measured, and no other move onto such a row. Nor is one on a page that runs OnAfterGetRecord without
    /// OnAfterGetCurrRecord, or a step onto a row that Last loaded again further down.
    fn land(
        &mut self,
        st: &St,
        line: &mut FilterLine,
        list: &mut ClientList,
        how: PageMethod,
        (mut to, shows): (usize, usize),
    ) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let shows_held = !self.runs_row_trigger(st, "onaftergetcurrrecord");
        let (dropped_before, len) = (list.dropped, list.items.len());
        loop {
            let key = match list.items.get(to) {
                Some(Item::Row(key)) if !list.loaded_again(to, key) => key.clone(),
                Some(Item::Line) if shows > 0 => {
                    // Also on BC 29.0: a Next after an older drop, and a First that dropped its way to the line (the
                    // q_NRC_45_R9*_FNN cells).
                    let drops_here = list.items.len() < len;
                    let unmeasured = how == PageMethod::Next && dropped_before && !drops_here
                        || how == PageMethod::First && drops_here;
                    if unmeasured && !self.stays_on_left_row() {
                        return unsupported(UPDATE_ON_NO_ROW);
                    }
                    for _ in 0..shows {
                        self.client_line(st, line)?;
                    }
                    list.at = to;
                    return Ok(());
                }
                _ => return unsupported(UPDATE_ON_NO_ROW),
            };
            if let Some(row) = self.row_in_view(&rec, &key)? {
                // On BC 29.0 a Next after a drop that lands on a row reads other rows (the q_*_FNN cells).
                if how == PageMethod::Next && dropped_before && !self.stays_on_left_row() {
                    return unsupported(UPDATE_ON_NO_ROW);
                }
                let first_drops = how == PageMethod::First && list.items.len() < len;
                let one_held_drop = len == list.items.len() + 1 && list.stored.is_none();
                if first_drops
                    && !self.stays_on_left_row()
                    && !(one_held_drop && self.only_row_of_the_view(st, list, to)?)
                {
                    return unsupported(UPDATE_ON_NO_ROW);
                }
                Self::leaves_line(st);
                let held = list
                    .stored
                    .as_ref()
                    .filter(|own| shows_held && Self::same_key(&own.key, &key));
                let row = held.map_or_else(|| row.borrow().fields.to_vec(), |own| own.shown.clone());
                self.client_current(st, line, &row)?;
                list.at = to;
                return Ok(());
            }
            // The view had the stored row, so a later write took it out: not a row a filter of the action took out.
            let own = list.stored.as_ref().is_some_and(|own| Self::same_key(&own.key, &key));
            let Some(left) = self.row_by_key(&rec, &key)?.filter(|_| !own) else {
                return unsupported(UPDATE_ON_NO_ROW);
            };
            // The row before the first one held is not in the list (`list_serves`).
            if to == 0 && how == PageMethod::Previous && rows_above(st, line) {
                return unsupported(UPDATE_ON_NO_ROW);
            }
            if shows_held && self.runs_row_trigger(st, "onaftergetrecord") {
                return unsupported(UPDATE_ON_NO_ROW);
            }
            if self.stays_on_left_row() || how == PageMethod::First {
                let left = left.borrow().fields.to_vec();
                self.client_read(st, line, &left)?;
                list.items.remove(to);
                list.dropped = true;
                to = to.saturating_sub(1);
            } else if how == PageMethod::Next
                && (dropped_before || !list.moved)
                && matches!(list.items.get(to + 1), Some(Item::Line))
            {
                list.items.remove(to);
                list.dropped = true;
            } else {
                return unsupported(UPDATE_ON_NO_ROW);
            }
        }
    }

    /// Whether the row of place `at` is the only row of the list that the view has, with the end of the view known. A First
    /// that drops its way to a row reads the same on every measured version only when it drops one row and lands on such a
    /// row, a held one (the q_*R2*_FNN cells). With a second row of the view the 29 series reads more rows or lands on
    /// another one (the q_*R23*_FNN and q_NRC_3_R0B_FNN cells). With three rows dropped before the stored row the 28 series
    /// reads all three and the 29 series none of them (the q_NRC_3_R0N_FNN, R0S and R0D cells).
    fn only_row_of_the_view(&mut self, st: &St, list: &ClientList, at: usize) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        for (place, item) in list.items.iter().enumerate() {
            match item {
                Item::Row(key) if place != at && self.row_in_view(&rec, key)?.is_some() => return Ok(false),
                _ => {}
            }
        }
        Ok(st.borrow().window.eof)
    }

    fn stays_on_left_row(&self) -> bool {
        let target = self.engine.target.as_ref();
        let stays = al_version::list_new_line_next_stays_on_left_row(target);
        al_builtins::assumptions::inherited_in(target, stays);
        stays.value
    }

    /// Last while the client does not know the end of the view: it reads the last row held again and every row of the view after
    /// it, the stored row too, up to one load.
    fn list_load_to_end(&mut self, st: &St, line: &mut FilterLine, list: &mut ClientList) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let last = held_keys(st).pop().unwrap_or_default();
        let row = self.row_by_key(&rec, &last)?;
        let more = match &row {
            Some(row) => self.rows_from(row, 1, load_size() + 1)?.len(),
            None => usize::MAX,
        };
        let Some(row) = row.filter(|_| more <= load_size()) else {
            return unsupported(UPDATE_ON_NO_ROW);
        };
        let held = st.borrow().window.len();
        self.client_load_to_end(st, line, &row)?;
        list.items.extend(held_keys(st).into_iter().skip(held).map(Item::Row));
        Ok(())
    }
}
