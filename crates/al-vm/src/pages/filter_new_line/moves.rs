//! Moves and `New()` on the page of `FilterLine` (`list-header-filter-new-line`; the E cells and the `_Last`, `_Previous` and
//! `_New` cells of corpus pull request 2914): Last, Previous and `New()` from the new-row line, and the moves between the rows
//! held of a page that does not know both ends of its view. A page with a list (`client_list.rs`) moves in that list.
//! Every other move goes on in `page_move_inner`. Entry
//! points: `filter_line_move_rule` (by `filter_line_call_begins`), `filter_line_move` (by `page_move_inner`) and
//! `filter_line_new` (by `test_page_op`).

use super::*;

/// How the client answers a move, as `Session::filter_line_move_rule` found it before anything ran.
pub(super) enum ClientMove {
    /// To this row, after the line showed that many times.
    ToRow(Rec, usize),
    /// Last without a known end: the rows after the last one held, this one, are loaded first; then the line shows once.
    LoadThenLast(Rec),
    /// Next from the last row onto the line.
    OntoLine,
}

impl Session {
    /// The rule for `how` where the page stands; `None`: `page_move_inner` answers.
    pub(super) fn filter_line_move_rule(
        &mut self,
        st: &St,
        line: &FilterLine,
        how: PageMethod,
    ) -> Result<Option<ClientMove>, Signal> {
        use PageMethod::{First, Last, Next, Previous};
        let rec = self.page_rec(st);
        let Some(last) = st.borrow().window.last().map(|w| w.key.clone()) else {
            return Ok(None);
        };
        let eof = st.borrow().window.eof;
        let whole = eof && st.borrow().window.from_start;
        if line.cursor.is_none() {
            let shows = if how == Last { 2 } else { 0 };
            return Ok(match how {
                Last | Previous if eof && line.below_rows() => {
                    let rows = self.view_from_held(&rec, &last, 1)?;
                    rows.map(|row| ClientMove::ToRow(row, shows))
                }
                _ => None,
            });
        }
        let key = self.row_key(&rec)?;
        let (at, rows) = (st.borrow().window.at(&key), st.borrow().window.len());
        let Some(at) = at else {
            return Ok(None);
        };
        let to = match how {
            // `land_on_new_line` takes the state off every other page, which goes on as from any new-row line.
            Next if eof && at + 1 == rows && line.main_refuses => {
                let end = self.view_from_held(&rec, &last, 1)?;
                return Ok(end.map(|_| ClientMove::OntoLine));
            }
            Last if !eof && line.bookmark.as_ref().is_some_and(|b| Self::same_key(b, &key)) => {
                let row = self.view_from_held(&rec, &last, load_size())?;
                return Ok(row.map(ClientMove::LoadThenLast));
            }
            Next if !whole && at + 1 < rows => at + 1,
            Previous if !whole && at > 0 => at - 1,
            First if !eof && at > 0 && st.borrow().window.from_start => 0,
            _ => return Ok(None),
        };
        let key = st.borrow().window[to].key.clone();
        Ok(self.row_in_view(&rec, &key)?.map(|row| ClientMove::ToRow(row, 0)))
    }

    /// The row with key `key` when at most `rows` rows of the view, it included, begin with it.
    fn view_from_held(&mut self, rec: &Rec, key: &Key, rows: usize) -> Result<Option<Rec>, Signal> {
        let Some(row) = self.row_in_view(rec, key)? else {
            return Ok(None);
        };
        Ok((self.rows_from(&row, 1, rows + 1)?.len() <= rows).then_some(row))
    }

    /// The answer of the move, where these rules have one. `None`: nothing ran.
    pub(in crate::pages) fn filter_line_move(&mut self, st: &St, how: PageMethod) -> Result<Option<bool>, Signal> {
        let line = st.borrow().filter_line.clone();
        if let Some(mut line) = line {
            if let Some(mut list) = line.list.take() {
                assume(Assumption::ListHeaderFilterNewLine);
                st.borrow_mut().filter_line = None;
                let moved = self.list_move(st, &mut line, &mut list, how);
                let answer = self.torn_down_on_error(st, moved)?;
                line.list = Some(list);
                st.borrow_mut().filter_line = Some(line);
                return Ok(Some(answer));
            }
        }
        if how == PageMethod::First && self.first_on_filled_row(st)? {
            return Ok(Some(true));
        }
        let Some(mut line) = st.borrow().filter_line.clone() else {
            return Ok(None);
        };
        let Some(rule) = self.filter_line_move_rule(st, &line, how)? else {
            return Ok(None);
        };
        // Where no code can see the step, main reaches the same row too, except by Previous from the line.
        if (how == PageMethod::Previous && line.cursor.is_none()) || !self.line_unseen(st, &line) {
            assume(Assumption::ListHeaderFilterNewLine);
        }
        st.borrow_mut().filter_line = None;
        let moved = self.client_move(st, &mut line, rule);
        self.torn_down_on_error(st, moved)?;
        st.borrow_mut().filter_line = Some(line);
        Ok(Some(true))
    }

    fn client_move(&mut self, st: &St, line: &mut FilterLine, rule: ClientMove) -> Result<(), Signal> {
        let row = match rule {
            ClientMove::OntoLine => return self.client_line(st, line),
            ClientMove::ToRow(row, shows) => {
                for _ in 0..shows {
                    self.client_line(st, line)?;
                }
                row.borrow().fields.to_vec()
            }
            ClientMove::LoadThenLast(last) => {
                let row = self.client_load_to_end(st, line, &last)?;
                self.client_line(st, line)?;
                row
            }
        };
        Self::leaves_line(st);
        self.client_current(st, line, &row)
    }

    /// The server stands on the row of the page, when it is on one, then loads the rows after the last one held, `last`. Gives the last row.
    pub(super) fn client_load_to_end(
        &mut self,
        st: &St,
        line: &mut FilterLine,
        last: &Rec,
    ) -> Result<Vec<Value>, Signal> {
        let rec = self.page_rec(st);
        if line.on_row() && !line.server_on_cursor() {
            let row = rec.borrow().fields.to_vec();
            self.client_read(st, line, &row)?;
        }
        let mut view = self.client_view(last)?;
        let from = view.at;
        let end = self.client_load(st, line, &mut view, (from, 1), load_size())?;
        let read: Vec<WindowRow> = view.held[from..=end].iter().flatten().cloned().collect();
        let mut s = st.borrow_mut();
        let mut rows = s.window.to_vec();
        if view.held[from].is_some() {
            rows.pop();
        }
        rows.extend(read);
        s.window.set_rows(rows);
        s.window.eof = true;
        s.window.whole = s.window.from_start;
        Ok(view.rows.swap_remove(end))
    }

    /// Whether code that a value typed on the line of `New()` runs, or the save and the steps after it, can see the row the new
    /// one was started from. That row is Rec's xRec and nothing else of the new row, so without such code the step answers as
    /// before these rules and takes no id.
    pub(super) fn typed_value_sees_start(&mut self, st: &St, i: usize) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        for event in ["onbeforevalidateevent", "onaftervalidateevent"] {
            // A field without validate events is left out: asking about it would flag a test that never validates it.
            // A Validate of it asks `listened` itself.
            for field in table
                .fields
                .iter()
                .filter(|f| !Session::raises_no_validate_events(&f.name))
            {
                if self.listened(&table, event, Some(&field.name))? {
                    return Ok(true);
                }
            }
        }
        Ok(self.validate_reads_row(st, i)
            || self.row_triggers_read_xrec(st)
            || self.others_run_row_triggers(st)
            || self.close_reads_row(st)
            || self.table_code_names_xrec(table.object as usize)
            || self.key_can_be_filled_on_insert(st, &rec)?)
    }

    /// `New()`. From a line below rows the page starts its new row from the last row of the view, whose values are the xRec of
    /// OnNewRecord, and the line stays the one of these rules (the `_New_First_Next`, `_New_Next` and `_New_Nothing` cells;
    /// BC 28.5, some of these cells are in corpus pull request 2937: the e_ cells). From a row, on a page of `FilterLine::main_refuses`, it starts it from
    /// that row (the `_New` cells of groups b and c).
    pub(in crate::pages) fn filter_line_new(&mut self, st: &St) -> Result<Value, Signal> {
        let Some(mut line) = st.borrow_mut().filter_line.take() else {
            return self.new_action(st);
        };
        // The row a page with rows after the ones it holds starts from: the place of the line behind it (`client_list`).
        let started_on = match &line.cursor {
            Some(key) if line.main_refuses && line.list.is_none() => Some(key.clone()),
            _ => None,
        };
        let from = match &line.stood {
            _ if line.cursor.is_some() && line.main_refuses => None,
            Stood::Row(row) if line.cursor.is_none() => Some(row.clone()),
            _ => return self.new_action(st),
        };
        // OnNewRecord sees another xRec than before these rules. Else the line owes the id to the next step of
        // the test, a typed value too: the new row starts from another row than before these rules.
        let seen = line.main_refused() || self.new_record_reads_row(st);
        if seen {
            assume(Assumption::ListHeaderFilterNewLine);
        }
        let owes = !seen && !self.line_unseen(st, &line);
        let last = match self.filter_line_last_row(st)? {
            Some((key, _)) => self.stand_on(st, &key, false)?.map(Rc::new),
            None => None,
        };
        if let Some(row) = last.or(from) {
            self.put_back(st, &row, None)?;
        }
        let answer = self.new_action(st)?;
        let mut s = st.borrow_mut();
        if s.open && s.cursor == Cursor::NewLine {
            s.placeholder_line = true;
            line.stood = Stood::Started(started_on);
            (line.cursor, line.server, line.owes_id) = (None, None, owes);
            if let Some(list) = &mut line.list {
                list.forget_place();
            }
            s.filter_line = Some(line);
        }
        Ok(answer)
    }
}
