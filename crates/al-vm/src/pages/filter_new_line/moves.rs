//! Moves and `New()` on the page of `FilterLine` (`list-header-filter-new-line`; the E cells and the `_Last`, `_Previous` and
//! `_New` cells of corpus pull request 2914): Last, Previous and `New()` from the new-row line, and the moves between the rows
//! held of a page that does not know both ends of its view. Every other move goes on in `page_move_inner`. Entry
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

    /// The move, where these rules answer it: `true`. `false`: nothing ran.
    pub(in crate::pages) fn filter_line_move(&mut self, st: &St, how: PageMethod) -> Result<bool, Signal> {
        if how == PageMethod::First && self.first_on_filled_row(st)? {
            return Ok(true);
        }
        let Some(mut line) = st.borrow().filter_line.clone() else {
            return Ok(false);
        };
        if line.kept {
            st.borrow_mut().filter_line = None;
            let moved = self.move_over_kept_rows(st, &mut line, how);
            let moved = self.torn_down_on_error(st, moved)?;
            st.borrow_mut().filter_line = Some(line.clone());
            if moved {
                assume(Assumption::ListHeaderFilterNewLine);
                return Ok(true);
            }
        }
        let Some(rule) = self.filter_line_move_rule(st, &line, how)? else {
            return Ok(false);
        };
        // Where no code can see the step, main reaches the same row too, except by Previous from the line.
        if (how == PageMethod::Previous && line.cursor.is_none()) || !self.line_unseen(st, &line) {
            assume(Assumption::ListHeaderFilterNewLine);
        }
        st.borrow_mut().filter_line = None;
        let moved = self.client_move(st, &mut line, rule);
        self.torn_down_on_error(st, moved)?;
        st.borrow_mut().filter_line = Some(line);
        Ok(true)
    }

    /// A move over the rows the page held when `CurrPage.SaveRecord` stored the line, which it has not read again. First reads
    /// them from the first one on until one is in the view, else it goes to the first row of the view (the a_*S, b_SSetRank and
    /// b_NSSetRank0 cells); from the line of a page without OnAfterGetCurrRecord it reads nothing (the a_TR_*S cells). Next from
    /// the last but one of them, when the last one left the view, reads that row and stays on BC 28 and goes to the new line on 27
    /// and 29 (the b_SSetRank cells, `al_version::list_new_line_next_stays_on_left_row`); every other
    /// step onto a row that left the view is not measured and refused. `false`, before anything ran: the moves of any other page
    /// answer.
    fn move_over_kept_rows(&mut self, st: &St, line: &mut FilterLine, how: PageMethod) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let held = super::held_keys(st);
        let reads = line.cursor.is_some() || self.runs_row_trigger(st, "onaftergetcurrrecord");
        if how == PageMethod::First && reads && st.borrow().window.from_start {
            let Some(first) = self.view_rows(&rec, 1)?.pop() else {
                return Ok(false);
            };
            let mut to = first;
            for key in held {
                let probe = Rc::new(RefCell::new(rec.borrow().clone()));
                self.ret_used = true;
                let get = al_builtins::record_op::RecordOp::Get;
                if !matches!(self.record_op(get, &probe, &mut key.clone())?, Value::Boolean(true)) {
                    continue;
                }
                let row = probe.borrow().fields.to_vec();
                self.client_read(st, line, &row)?;
                if self.row_in_view(&rec, &key)?.is_some() {
                    to = row;
                    break;
                }
            }
            Self::leaves_line(st);
            return self.client_current(st, line, &to).map(|()| true);
        }
        let Some(cursor) = line.cursor.clone() else {
            return Ok(false);
        };
        let at = held.iter().position(|k| Self::same_key(k, &cursor));
        if at.is_none() && matches!(how, PageMethod::Next | PageMethod::Previous) {
            return self.move_off_stored_row(st, line, how);
        }
        let to = match how {
            PageMethod::Next => at.map(|i| i + 1),
            PageMethod::Previous => at.and_then(|i| i.checked_sub(1)),
            _ => None,
        };
        let Some(to) = to.filter(|&i| i < held.len()) else {
            return Ok(false);
        };
        if self.row_in_view(&rec, &held[to])?.is_some() {
            return Ok(false);
        }
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        let here = rec.borrow().fields.to_vec();
        self.ret_used = true;
        let get = al_builtins::record_op::RecordOp::Get;
        let stored = self.record_op(get, &probe, &mut held[to].clone())?;
        if how != PageMethod::Next || to + 1 != held.len() || !matches!(stored, Value::Boolean(true)) {
            return unsupported(UPDATE_ON_NO_ROW);
        }
        let target = self.engine.target.as_ref();
        let stays = al_version::list_new_line_next_stays_on_left_row(target);
        al_builtins::assumptions::inherited_in(target, stays);
        if !stays.value {
            return self.client_line(st, line).map(|()| true);
        }
        let left = probe.borrow().fields.to_vec();
        self.client_read(st, line, &left)?;
        self.client_read(st, line, &here)?;
        self.client_current(st, line, &here).map(|()| true)
    }

    /// Next and Previous from the row the action stored, which the list shows where the line was: after the last row held (the
    /// x_NSet_*_Next cells for a blank key, v_NSM_3_3S for a key; v_NTM_3_1SPrev and v_NTD_3_2SPrev for Previous: the same on every
    /// version). On a line of `New()` it stands elsewhere, and the versions differ there (v_NTM_45_1SPrev).
    fn move_off_stored_row(&mut self, st: &St, line: &mut FilterLine, how: PageMethod) -> Result<bool, Signal> {
        let last = st.borrow().window.last().map(|w| w.key.clone());
        let (Some(last), true, false) = (last, st.borrow().window.eof, matches!(line.stood, Stood::Started)) else {
            return unsupported(UPDATE_ON_NO_ROW);
        };
        if how == PageMethod::Next {
            return self.client_line(st, line).map(|()| true);
        }
        let rec = self.page_rec(st);
        let Some(row) = self.row_in_view(&rec, &last)? else {
            return unsupported(UPDATE_ON_NO_ROW);
        };
        self.client_move(st, line, ClientMove::ToRow(row, 0)).map(|()| true)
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

    /// The server stands on the row of the page, then loads the rows after the last one held, `last`. Gives the last row.
    fn client_load_to_end(&mut self, st: &St, line: &mut FilterLine, last: &Rec) -> Result<Vec<Value>, Signal> {
        let rec = self.page_rec(st);
        if !line.server_on_cursor() {
            let row = rec.borrow().fields.to_vec();
            self.client_read(st, line, &row)?;
        }
        let mut view = self.client_view(last)?;
        let from = view.at;
        let end = self.client_load(st, line, &mut view, from, 1)?;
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

    /// `New()`. From a line below rows the page starts its new row from the last row of the view, whose values are the xRec of
    /// OnNewRecord, and the line stays the one of these rules (the `_New_First_Next`, `_New_Next` and `_New_Nothing` cells;
    /// BC 28.5, some of these cells are in corpus pull request 2937: the e_ cells). From a row, on a page of `FilterLine::main_refuses`, it starts it from
    /// that row (the `_New` cells of groups b and c).
    pub(in crate::pages) fn filter_line_new(&mut self, st: &St) -> Result<Value, Signal> {
        let Some(mut line) = st.borrow_mut().filter_line.take() else {
            return self.new_action(st);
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
            line.stood = Stood::Started;
            (line.cursor, line.server, line.owes_id) = (None, None, owes);
            s.filter_line = Some(line);
        }
        Ok(answer)
    }
}
