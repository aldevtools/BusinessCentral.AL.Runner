//! The list the client of `filter_new_line.rs` moves in after `CurrPage.SaveRecord` alone stored the line: it does not read its
//! rows again (the p_, q_ and t_ cells of `list-header-filter-new-line`, BC 28.5). It holds the rows from before the store in
//! their order. At the place of the line stands the stored row when the view has it, else the line. With the stored row in
//! the list and the end of the view known, the line is behind the last row.
//!
//! No later write, Commit or rollback changes the list: a move lands on one place of it (`list_move` has the table) and reads
//! the row there then. A row outside the view is read once and dropped. For a row that is gone the page reads the row it
//! stands on again and drops the place. Then the row before it is tried, else the row after it (`land`). Entry points:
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

    pub(super) fn stored_row(&self) -> Option<&WindowRow> {
        self.stored.as_ref()
    }

    /// The place the move `how` goes to.
    fn target(&self, how: PageMethod) -> usize {
        let last_row = || self.items.iter().rposition(|item| matches!(item, Item::Row(_)));
        match how {
            PageMethod::Next => self.at + 1,
            PageMethod::Previous => self.at.saturating_sub(1),
            PageMethod::Last => last_row().unwrap_or(0),
            _ => 0,
        }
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
    /// First, and a Previous from the first place, are not served there, and no move of a list without a place.
    /// `filter_line_call_begins` refuses a move that is not served. What was written after the store does not matter: the page
    /// does not read its list again (the K3_I*, K3_R* and KO3_* cells).
    ///
    /// Nor is a Previous served from the first place when a filter of the action took a held row out of the view: no cell
    /// has that.
    pub(super) fn list_serves(st: &St, line: &FilterLine, how: PageMethod) -> bool {
        let Some(list) = line.list.as_ref().filter(|list| !list.items.is_empty()) else {
            return false;
        };
        let from_top = how == PageMethod::Previous && list.at == 0;
        let at_top = how == PageMethod::First || from_top;
        !(at_top && rows_above(st, line) || from_top && line.filtered_a_row())
    }

    /// Whether the move goes, after a store of the line with its own key, onto a row that a write took out of the view and for
    /// which `land` has no rule: before these rules the page ran that move, so it takes the way of `step_after_store`.
    pub(super) fn list_leaves(&mut self, st: &St, line: &FilterLine, how: PageMethod) -> Result<bool, Signal> {
        let Some(list) = line.list.as_ref().filter(|_| line.stored_own_key()) else {
            return Ok(false);
        };
        let to = list.target(how);
        let Some(Item::Row(key)) = list.items.get(to).filter(|_| to != list.at) else {
            return Ok(false);
        };
        let rec = self.page_rec(st);
        if self.row_in_view(&rec, key)?.is_some() || self.row_by_key(&rec, key)?.is_none() {
            return Ok(false);
        }
        let own = list.stored.as_ref().is_some_and(|own| Self::same_key(&own.key, key));
        let shows_held = !self.runs_row_trigger(st, "onaftergetcurrrecord");
        Ok(own || !self.stays_on_left_row() || shows_held && self.runs_row_trigger(st, "onaftergetrecord"))
    }

    /// The list after the store: `stored` is the stored row as the page read it when the view has it. A line a filter landed on
    /// is behind the last row held; a line `New()` started from the first row held, while the end of the view is not
    /// known, is behind that row. No other place is measured. The list says where the stored row stands, so the row `New()` was
    /// called on (`PageState::after_new`) no longer orders the moves (the p_*_45_* cells with a Previous).
    pub(super) fn client_list(st: &St, line: &FilterLine, stored: Option<WindowRow>) -> ClientList {
        st.borrow_mut().take_after_new();
        let held = held_keys(st);
        let eof = st.borrow().window.eof;
        // A store on a line that has a list: the same row stored once more leaves the list as it is, and another row
        // forgets the list's place, because no cell has that shape.
        if let Some(list) = &line.list {
            let same = matches!((&list.stored, &stored), (Some(old), Some(new)) if Self::same_key(&old.key, &new.key));
            let mut list = list.clone();
            if !same {
                list.forget_place();
            }
            list.stored = stored;
            return list;
        }
        let place = match &line.stood {
            Stood::Started(Some(from)) if !eof => {
                let first = held.first().is_some_and(|key| Self::same_key(key, from));
                first.then_some(1)
            }
            Stood::Started(_) => None,
            _ => eof.then_some(held.len()),
        };
        let Some(at) = place else {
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
    /// | Previous | the first place | false, nothing runs, also after a drop (the K3_MO_PPPP and K3_D_PPPP cells) |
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
        let on_line = line.cursor.is_none();
        let shows = match how {
            Next if on_line => return Ok(false),
            Next => 1,
            Previous if list.at == 0 => return Ok(false),
            Previous => 2,
            First if list.at == 0 => return Ok(!on_line),
            First => 2,
            Last => {
                let end_known = st.borrow().window.eof;
                if !end_known {
                    self.list_load_to_end(st, line, list)?;
                }
                for _ in 0..1 + usize::from(end_known && on_line) {
                    self.client_line(st, line)?;
                }
                0
            }
            _ => return unsupported(UPDATE_ON_NO_ROW),
        };
        self.land(st, line, list, how, (list.target(how), shows))?;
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
                    let dropped = len - list.items.len();
                    let none_left = how == PageMethod::First && dropped > 0 && st.borrow().window.eof;
                    let none_left_shows = match none_left {
                        true => Some(self.shows_when_none_left(st, &rec, list, dropped)?),
                        false => None,
                    };
                    let unmeasured = how == PageMethod::Next && dropped_before && dropped == 0
                        || how == PageMethod::First && dropped > 0 && !none_left;
                    if unmeasured && !self.stays_on_left_row() {
                        return unsupported(UPDATE_ON_NO_ROW);
                    }
                    for _ in 0..none_left_shows.unwrap_or(shows) {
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
                // The line showed the key of this row, so the page reads the row once (the K3_0_LPP and K3_0_NP cells).
                if line.cursor.is_none() && Self::same_key(&self.row_key(&rec)?, &key) {
                    line.server = Some(key);
                }
                self.client_current(st, line, &row)?;
                list.at = to;
                return Ok(());
            }
            // The row before the first one held is not in the list (`list_serves`).
            if to == 0 && how == PageMethod::Previous && rows_above(st, line) {
                return unsupported(UPDATE_ON_NO_ROW);
            }
            if shows_held && self.runs_row_trigger(st, "onaftergetrecord") {
                return unsupported(UPDATE_ON_NO_ROW);
            }
            let Some(left) = self.row_by_key(&rec, &key)? else {
                // Where Next does not go back, a move onto a row that is gone reads other rows (the Z3_D, K3_RN and K3_D cells
                // of corpus-pr3016:"NLS Store Then Write Tests" and "NLS Store Then Step Tests"): no rule. Behind a dropped row
                // only a First from the line that drops every row is measured (the D3_D, D3_yM and D3_zM cells of
                // corpus-pr3016:"NLS Store Then Drop All Tests").
                let behind_a_drop = list.items.len() < len;
                let drops_all = how == PageMethod::First
                    && line.cursor.is_none()
                    && list.stored.is_none()
                    && self.only_row_of_the_view(st, list, to)?;
                if behind_a_drop && !drops_all || !self.stays_on_left_row() {
                    return unsupported(UPDATE_ON_NO_ROW);
                }
                self.read_current_again(st, line)?;
                list.items.remove(to);
                list.dropped = true;
                to = to.saturating_sub(1);
                continue;
            };
            // The view had the stored row, so a later write moved it out: no cell steps onto it.
            if list.stored.as_ref().is_some_and(|own| Self::same_key(&own.key, &key)) {
                return unsupported(UPDATE_ON_NO_ROW);
            }
            if self.stays_on_left_row() || how == PageMethod::First {
                // Where Next does not go back, a First reads only the first row it drops (the v_TM_3_3S cell); where it
                // drops one row and lands on another it reads that one row anyway.
                if self.stays_on_left_row() || list.items.len() == len {
                    let left = left.borrow().fields.to_vec();
                    self.client_read(st, line, &left)?;
                }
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

    /// How often the line shows after a First that dropped every row of the list, `dropped` rows. On BC 28.5 once more than it
    /// dropped rows, for any number of them, deleted ones too, and also when the view has a row that came into it after the
    /// store: the page does not read that row (corpus-pr3016:"NLS Store Then Drop All Tests", 1 to 45 rows). On the series where
    /// Next does not go back one cell is measured, three shows (corpus-pr2937:"NLA Leaving Rows Tests", v_TM_3_3S): three rows,
    /// the first move after the store, no row in the view. No cell has a page with OnNewRecord.
    fn shows_when_none_left(&mut self, st: &St, rec: &Rec, list: &ClientList, dropped: usize) -> Result<usize, Signal> {
        if self.runs_row_trigger(st, "onnewrecord") {
            return unsupported(UPDATE_ON_NO_ROW);
        }
        if self.stays_on_left_row() {
            return Ok(dropped + 1);
        }
        if dropped != 3 || list.moved || self.nearest_row(rec)?.is_some() {
            return unsupported(UPDATE_ON_NO_ROW);
        }
        Ok(3)
    }

    /// A move found the row of its place deleted or renamed: the page reads the row it stands on again (the K3_D*, K3_RN* and
    /// Z3_D* cells). On the line it reads nothing (the KS3_E_LPP and KS3_E_NP cells). No cell stands on a row that is gone too.
    fn read_current_again(&mut self, st: &St, line: &mut FilterLine) -> Result<(), Signal> {
        let Some(current) = line.cursor.clone() else {
            return Ok(());
        };
        let rec = self.page_rec(st);
        let Some(row) = self.row_in_view(&rec, &current)? else {
            return unsupported(UPDATE_ON_NO_ROW);
        };
        let row = row.borrow().fields.to_vec();
        self.client_current(st, line, &row)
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
