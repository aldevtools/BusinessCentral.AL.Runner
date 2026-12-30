//! The page of `filter_new_line.rs` on the row where a refresh left it because the view has more rows after that row than its
//! loads reach, 40 or more (`FilterLine::long_view`). `Visible()`, `Enabled()` and `Editable()` answer there without a trigger
//! or a move, and an action runs with Rec on that row; after it the page reads the view again and stays on the row. A second
//! SetValue may filter to a view without rows: the page goes to its line (`filter_line_refresh`), or to a view with rows
//! (`long_view_steps.rs`, which also has errors and RunObject) (assumption `list-filter-refresh-long-view-calls`). A move
//! ends the state, except Next and a Previous after it: a SetValue or an action may follow those. Entry points:
//! `on_long_view`, `long_view_call_ruled` and `long_view_server_to_row` (by `filter_line_call_begins`), `on_long_view_call`
//! (by `empty_page_shape` and `filter_line_refresh`), `long_view_before_action` and `long_view_after_action` (by `action.rs`).

use super::*;

/// Where a fill with rows above its row ends when its first load was full.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(super) enum EndsAbove {
    /// With the first load above.
    FirstLoad,
    /// With a second load above, of up to two loads of rows.
    SecondLoad,
}

impl FilterLine {
    /// The state at the start of a call: a SetValue, an action, Next, and Previous after Next keep it, any other move ends it
    /// (corpus PR 3080, the calls after Next).
    pub(super) fn long_view_at_call(&mut self, call: TestCall) {
        let moves = |how| call == TestCall::Page(how);
        let change = matches!(call, TestCall::Write(_) | TestCall::Other(PageMethod::Invoke));
        let next = self.long_view && moves(PageMethod::Next);
        let back = self.long_view && self.moved_next && moves(PageMethod::Previous);
        self.moved_next = next || back || (change && self.moved_next);
        self.long_view = next || back || (change && self.long_view);
        if next || back {
            self.next_held_at = None;
        }
    }
}

impl Session {
    /// Whether the page stands on that row, has the row triggers of the cells, and nothing wrote to its table since the last
    /// call ended.
    pub(super) fn on_long_view(&self, st: &St, line: &FilterLine) -> Result<bool, Signal> {
        let table = self.table(&self.page_rec(st))?.object;
        // The rollback of the `asserterror` around an action that failed is not a write of the test.
        let untouched = match &line.after_error {
            Some(watch) => Self::nothing_written(watch),
            None => self.other_table_writes_since(line.writes, table).is_some(),
        };
        Ok(line.long_view && line.on_row() && self.has_long_view_row_triggers(st) && untouched)
    }

    /// A move leaves `FilterLine::cursor` alone: before a SetValue or an action the rules take the row the page moved to.
    /// `false`: the page shows no stored row.
    pub(super) fn long_view_goes_to_moved_row(&self, st: &St, line: &mut FilterLine) -> Result<bool, Signal> {
        if st.borrow().cursor != Cursor::Row {
            return Ok(false);
        }
        line.cursor = Some(self.row_key(&self.page_rec(st))?);
        if let Some(l) = &mut st.borrow_mut().filter_line {
            l.cursor.clone_from(&line.cursor);
        }
        Ok(true)
    }

    /// The row to stand on when the page reads its view again from the row Rec holds, whose key is `key`: that row (`true`),
    /// else the next one of the view, else the one before it. `None`: the view has no row.
    pub(super) fn row_to_stand_on(&mut self, rec: &Rec, key: &Key) -> Result<Option<(Rec, bool)>, Signal> {
        if let Some(row) = self.row_in_view(rec, key)? {
            return Ok(Some((row, true)));
        }
        let near = match self.find_row(rec, ">")? {
            Some(row) => Some(row),
            None => self.find_row(rec, "<")?,
        };
        Ok(near.map(|row| (row, false)))
    }

    /// The row triggers of the pages in the cells: the page itself declares OnNewRecord and OnAfterGetRecord, with or without
    /// OnAfterGetCurrRecord, no page extension or subscriber adds one, and it has no OnFindRecord or OnNextRecord
    /// (corpus-pr3052:"HLV Action Tests", pages "HLV RecNew" and "HLV Both"). Every other set keeps the refusal.
    pub(super) fn has_long_view_row_triggers(&self, st: &St) -> bool {
        ["onnewrecord", "onaftergetrecord"].iter().all(|t| self.declares(st, t))
            && !["onfindrecord", "onnextrecord"]
                .iter()
                .any(|t| self.declares_or_ext_declares(st, t))
            && !self.others_run_row_triggers(st)
    }

    /// Whether an action (`invokes`) or a SetValue there has a rule. An action has one in every ascending view: the primary key,
    /// a secondary key, MarkedOnly, and with row triggers that read xRec. The cells of a SetValue read a view in the ascending
    /// primary key, without MarkedOnly, on a page whose row triggers do not read xRec. Either call may follow Next
    /// (`long_view_goes_to_moved_row`).
    pub(super) fn long_view_call_ruled(&self, st: &St, line: &FilterLine, invokes: bool) -> Result<bool, Signal> {
        let view = match invokes {
            true => line.long_view && self.in_ascending_view(st),
            false => self.in_plain_primary_key(st) && !self.row_triggers_read_xrec(st),
        };
        Ok(view && self.on_long_view(st, line)?)
    }

    fn in_ascending_view(&self, st: &St) -> bool {
        let rec = self.page_rec(st);
        let r = rec.borrow();
        r.ascending && r.field_descending == 0
    }

    pub(super) fn in_plain_primary_key(&self, st: &St) -> bool {
        let rec = self.page_rec(st);
        let r = rec.borrow();
        r.key == 0 && r.ascending && r.field_descending == 0 && !r.marked_only
    }

    /// An action or a SetValue with a rule there is running.
    pub(in crate::pages) fn on_long_view_call(st: &St) -> bool {
        st.borrow()
            .filter_line
            .as_ref()
            .is_some_and(|l| l.running && l.long_view && l.on_row())
    }

    /// Before the trigger of the action: the server goes to the row, which reads it when it stands on another one. The other
    /// read is the one before every action on a row (`read_row_before_action`) (corpus-pr3052:"HLV Action Tests": RecNew_40_ReadRec_OnFirstRow `R1;R1;A1/1`, Both_40_ReadRec_OnFirstRow
    /// `R1;A1/1`).
    pub(super) fn long_view_before_action(&mut self, st: &St) -> Result<(), Signal> {
        self.long_view_server_to_row(st)?;
        let rec = self.page_rec(st);
        let table = self.table(&rec)?.object;
        let start = CallStart {
            watch: Some(self.watch_table(table, &rec)),
            first: self.find_row(&rec, "<")?.is_none(),
            ..CallStart::of(&rec)
        };
        let held = held_keys(st);
        if let Some(line) = &mut st.borrow_mut().filter_line {
            line.at_call = Some(start);
            if line.moved_next && line.next_held_at.is_none() {
                line.next_held_at = line
                    .cursor
                    .as_ref()
                    .and_then(|c| held.iter().position(|k| Self::same_key(k, c)));
            }
        }
        Ok(())
    }

    /// The server goes to the row the page stands on and reads it when it stands on another one, also before the OnValidate of
    /// a second SetValue (corpus-pr3052:"HLV Property Tests": the ThenNoRow cells of 40 rows and more, RecNew `R1;V;v;W;W;`,
    /// Both `V;v;W;C_;W;C_;`).
    pub(super) fn long_view_server_to_row(&mut self, st: &St) -> Result<(), Signal> {
        let Some(mut line) = st.borrow().filter_line.clone() else {
            return Ok(());
        };
        let rec = self.page_rec(st);
        let row = match &line.cursor {
            Some(key) => self.row_in_view(&rec, key)?,
            None => None,
        };
        let Some(row) = row.map(|r| r.borrow().fields.to_vec()) else {
            return unsupported(UPDATE_ON_NO_ROW);
        };
        if !line.server_on_cursor() {
            self.client_read(st, &mut line, &row)?;
        }
        st.borrow_mut().filter_line = Some(line);
        Ok(())
    }

    /// After that trigger, when its code left Rec and its filters as they were, called nothing of `CurrPage` but
    /// `Update(false)`, and wrote to the page's table only by `Insert`, `Modify` or `Delete` of a record variable, committed or
    /// not: the page reads the row, fills from it and stays on it (the Add*, ReadRec and UpdateOnly cells of
    /// corpus-pr3052:"HLV Action Tests"; the Commit cells of corpus-pr3080:"HLC Commit Tests"). When it
    /// deleted that row, the page goes to the next one (its DeleteRow cells, `reads_per_deletion`). Every other action
    /// has no cell.
    pub(super) fn long_view_after_action(&mut self, st: &St, mut line: FilterLine) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let (mut row, mut deleted) = (None, None);
        if let (Some(start), Some(key)) = (line.at_call.take(), &line.cursor)
            && self.long_view_action_kept(st, &start)?
        {
            let gone = self.row_by_key(&rec, key)?.is_none();
            if let Some((next, kept)) = self.row_to_stand_on(&rec, key)? {
                if !kept && gone {
                    deleted = self.reads_per_deletion(st, &start, key, &next)?;
                }
                row = (kept || deleted.is_some()).then_some(next);
            }
        }
        let Some(row) = row else {
            return unsupported(UPDATE_ON_NO_ROW);
        };
        let served = self.long_view_read_again(st, &mut line, &row, deleted);
        if !self.torn_down_on_error(st, served)? {
            return unsupported(UPDATE_ON_NO_ROW);
        }
        line.running = false;
        line.writes = self.tx.write_log_mark();
        st.borrow_mut().filter_line = Some(line);
        Ok(())
    }

    pub(super) fn long_view_action_kept(&self, st: &St, start: &CallStart) -> Result<bool, Signal> {
        let (on_row, by_update) = {
            let s = st.borrow();
            (
                s.cursor == Cursor::Row && !s.draft && !s.dirty,
                !s.refresh.asked() || s.refresh.asked_by_update(),
            )
        };
        let plain_writes = start.watch.as_ref().is_some_and(|w| self.only_plain_writes(w));
        let rec = self.page_rec(st);
        let r = rec.borrow();
        Ok(on_row
            && by_update
            && plain_writes
            && self.in_ascending_view(st)
            && start.view == (r.key, r.marked_only)
            && start.saves.iter().all(|s| *s == CurrPageSave::Update(false))
            && crate::records::same_filters(&start.filters, &r.filters)
            && self.same_stored_fields(&rec, &r.fields, &start.fields)?)
    }

    /// Whether a fill from the row the page returns to ends above it. Read it before the page leaves its rows
    /// (`off_the_line`). A page that stood on the first row it held needs 5 rows above and ends with the first load; any other
    /// page needs 6. After Next every load runs (corpus PR 3080, the inserts before the first row and the second filters).
    pub(super) fn loads_end_above(st: &St, line: &FilterLine, view: &ClientView) -> Option<EndsAbove> {
        let first = st.borrow().window.first().map(|w| w.key.clone());
        let on_first_held = matches!((&line.cursor, &first), (Some(c), Some(f)) if Self::same_key(c, f));
        let (least, ends) = match on_first_held {
            true => (5, EndsAbove::FirstLoad),
            false => (6, EndsAbove::SecondLoad),
        };
        (Self::more_after(line, view) && !line.moved_next && view.at >= least).then_some(ends)
    }

    /// After Next the fill of an action depends on the held row the first action after it began on, counted from 1. On rows 2
    /// to 4 every load runs (row 4: corpus-pr3096:"HDF Next Tests"/Next_41Rows_ThreeNextValueRead_ShowsK004). From row 10
    /// (measured: 10 and 18 to 23) no load follows the row's own, and the second load above takes two loads of rows. A delete
    /// of first rows is measured on rows 2 to 5. Rows 3, 10 and 18 to 22 were measured with a local app and are still to be
    /// added to corpus pull request 3096. `false`: a row without a cell.
    fn after_next(line: &FilterLine, view: &mut ClientView, deletes: bool) -> bool {
        if !line.moved_next {
            return true;
        }
        match (deletes, line.next_held_at) {
            (true, Some(1..=4)) | (false, Some(1..=3)) => true,
            (false, Some(9..)) => {
                view.two_above = true;
                view.ends = Self::more_after(line, view).then_some(EndsAbove::SecondLoad);
                true
            }
            _ => false,
        }
    }

    /// The view has more rows after the row than one load: from a row a first load that is just full counts as well; from the
    /// line it does not.
    fn more_after(line: &FilterLine, view: &ClientView) -> bool {
        view.at + load_size() < view.rows.len() + usize::from(line.on_row())
    }

    /// The action deleted the row `current` the page stood on, and `next` is the one after it: how often the page goes to `next`
    /// before it fills. BC applies up to 5 changes one by one, and each deletion of the row the page then stands on moves it to
    /// the next one, which it reads. From 6 changes on it only fills (assumption `list-filter-refresh-long-view-calls`).
    ///
    /// `None`: no rule. The cells delete the first rows of the view in its order, write nothing else, and end on a row the
    /// page held. Without OnAfterGetCurrRecord the page goes there once, also after other plain writes; those cells stand on
    /// the first row.
    fn reads_per_deletion(
        &self,
        st: &St,
        start: &CallStart,
        current: &Key,
        next: &Rec,
    ) -> Result<Option<usize>, Signal> {
        const ONE_BY_ONE: usize = 5;
        if !self.runs_row_trigger(st, "onaftergetcurrrecord") {
            return Ok(start.first.then_some(1));
        }
        // In a secondary key view BC reads another number of times (the K71 cells), which is not served.
        if self.page_rec(st).borrow().key != 0 {
            return Ok(None);
        }
        let Some(gone) = start.watch.as_ref().and_then(|w| w.only_deletes()) else {
            return Ok(None);
        };
        let (held, next) = (held_keys(st), self.row_key(next)?);
        let first_rows = held.get(gone.len()).is_some_and(|k| Self::same_key(k, &next))
            && held.iter().zip(&gone).all(|(h, g)| Self::same_key(h, g));
        let from = gone.iter().position(|k| Self::same_key(k, current));
        Ok(from.filter(|_| first_rows).map(|from| match gone.len() <= ONE_BY_ONE {
            true => gone.len() - from,
            false => 0,
        }))
    }

    /// `deleted`: the action deleted the row the page stood on, and `row` is the one after it. The page goes to that row, which
    /// must be the first now, so many times before it fills (`reads_per_deletion`). `false`: no rule. The page stays on the row
    /// also when the loads now reach the end of the view (corpus-pr3080:"HLC Commit Tests", the DeleteLast and DeleteRow cells
    /// of 40 rows).
    fn long_view_read_again(
        &mut self,
        st: &St,
        line: &mut FilterLine,
        row: &Rec,
        deleted: Option<usize>,
    ) -> Result<bool, Signal> {
        let mut view = self.client_view(row)?;
        view.ends = Self::loads_end_above(st, line, &view);
        let at = view.at;
        if (deleted.is_some() && at > 0) || !Self::after_next(line, &mut view, deleted.is_some()) {
            return Ok(false);
        }
        Self::off_the_line(st);
        if let Some(goes) = deleted {
            for _ in 0..goes {
                self.client_current(st, line, &view.rows[at])?;
            }
            self.client_stand(st, line, &mut view, at)?;
        } else {
            if self.page_rec(st).borrow().key != 0 {
                self.client_read(st, line, &view.rows[at])?;
            }
            view.held[at] = Some(self.client_read(st, line, &view.rows[at])?);
        }
        self.client_fill(st, line, &mut view, true)?;
        line.long_view = true;
        self.client_current(st, line, &view.rows[at])?;
        st.borrow_mut().refresh.cancel();
        Ok(true)
    }
}
