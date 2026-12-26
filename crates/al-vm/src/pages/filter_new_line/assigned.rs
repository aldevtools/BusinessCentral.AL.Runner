//! An action on the line of `filter_new_line.rs` whose code assigns fields of Rec, on a page without OnNewRecord whose new
//! row the view does not hold (BC 28.5, probe app Probe11972R3, not in a corpus pull request yet: the d_ cells). By what the code asks of `CurrPage`:
//! - nothing, or `Update(true)`: the page stores the line as a new row and goes to the row of the view at the place of the
//!   stored key: the nearest one after it, else the last one;
//! - `SaveRecord`: the page stores the row and stays on an empty line;
//! - `Update(false)`: the page drops the values, stores nothing and refreshes as after an action that assigned nothing.
//!
//! `filter_line_store` (by `save_record_now`) stores the row where the code asks for the save; `assigned_line_after_action`
//! (by `filter_line_after_action`) does the rest.

use super::*;

impl Session {
    /// Whether the code of the running action assigned fields of Rec on the untouched line and did nothing else to Rec, its
    /// view or the page's table, on a measured page: the row it makes is not stored yet and is not in the view.
    fn line_assigned(&mut self, st: &St, line: &FilterLine, start: &CallStart) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let table = self.table(&rec)?.object;
        let on_line = {
            let s = st.borrow();
            s.cursor == Cursor::NewLine && s.placeholder_line && !s.dirty && !s.window.is_empty()
        };
        let assigned = {
            let r = rec.borrow();
            r.key == 0
                && r.ascending
                && r.field_descending == 0
                && !Self::same_values(&start.fields, &r.fields)
                && crate::records::same_filters(&start.filters, &r.filters)
                && !al_builtins::filter::row_passes_checked(&r.fields, &r.filters)
        };
        let object = st.borrow().object as usize;
        let inserts = self.declares_or_ext_declares(st, "oninsertrecord")
            || self.engine().events.is_subscribed(object, "oninsertrecordevent");
        Ok(on_line
            && assigned
            && !inserts
            && !self.runs_row_trigger(st, "onnewrecord")
            && !self.others_run_row_triggers(st)
            && self.other_table_writes_since(line.writes, table).is_some()
            && self.stored_row(&rec)?.is_none()
            && self.refuse_delayed_blank_not_blank_key(st).is_ok()
            && self.nearest_row(&rec)?.is_some())
    }

    /// `CurrPage.SaveRecord` or `CurrPage.Update(true)` in an action on the line: `true` when these rules saved it.
    pub(in crate::pages) fn filter_line_store(&mut self, st: &St) -> Result<bool, Signal> {
        if st.borrow().control_onvalidate.is_some() || !self.on_filter_line(st) {
            return Ok(false);
        }
        let Some(line) = st.borrow().filter_line.clone() else {
            return Ok(false);
        };
        let Some(start) = &line.at_call else {
            return Ok(false);
        };
        if self.stored_unchanged(st, start) {
            return Ok(true);
        }
        if start.stored.is_some() || !self.line_assigned(st, &line, start)? {
            return Ok(false);
        }
        let stored = self.store_line(st)?;
        if let Some(call) = st.borrow_mut().filter_line.as_mut().and_then(|l| l.at_call.as_mut()) {
            call.stored = Some(stored);
        }
        Ok(true)
    }

    /// The running action stored the line, and Rec still holds that row.
    fn stored_unchanged(&self, st: &St, start: &CallStart) -> bool {
        let rec = self.page_rec(st);
        let now = rec.borrow();
        start.stored.as_ref().is_some_and(|s| Self::same_values(s, &now.fields))
    }

    /// The line goes into the table as a new row, and the page shows the line as before. Gives the row.
    fn store_line(&mut self, st: &St) -> Result<Vec<Value>, Signal> {
        let line = st.borrow_mut().filter_line.take();
        let (rows, from_start, eof, whole) = {
            let w = &st.borrow().window;
            (w.to_vec(), w.from_start, w.eof, w.whole)
        };
        st.borrow_mut().dirty = true;
        let saved = self.save_row(st);
        {
            let mut s = st.borrow_mut();
            s.window.set_rows(rows);
            (s.window.from_start, s.window.eof, s.window.whole) = (from_start, eof, whole);
            s.cursor = Cursor::NewLine;
            s.draft = true;
            s.placeholder_line = true;
            s.dirty = false;
            s.filter_line = line;
        }
        saved?;
        Ok(self.page_rec(st).borrow().fields.to_vec())
    }

    /// After the action: `false` when it assigned nothing on a measured page, or did more than one of the steps above; Rec
    /// keeps what the code did to it, except a row that is stored already.
    pub(super) fn assigned_line_after_action(
        &mut self,
        st: &St,
        line: &mut FilterLine,
        start: &CallStart,
    ) -> Result<bool, Signal> {
        use CurrPageSave::{SaveRecord, Update};
        let rec = self.page_rec(st);
        let blank = |values: &[Value]| {
            let mut r = rec.borrow_mut();
            r.fields = values.to_vec().into();
            r.position = None;
        };
        match (start.saves.as_slice(), &start.stored) {
            ([], None) if self.line_assigned(st, line, start)? => {
                self.store_line(st)?;
                self.client_at_stored_key(st, line, false)
            }
            ([Update(false)], None) if self.line_assigned(st, line, start)? => {
                let assigned = rec.borrow().fields.to_vec();
                blank(&start.fields);
                let served = self.client_refresh(st, line, true)?;
                if !served {
                    blank(&assigned);
                }
                Ok(served)
            }
            (saves, Some(stored)) if self.stored_unchanged(st, start) => match saves {
                [Update(true)] => self.client_at_stored_key(st, line, true),
                [SaveRecord] => {
                    if let Some(near) = self.nearest_row(&rec)? {
                        let near = near.borrow().fields.to_vec();
                        self.client_read(st, line, &near)?;
                    }
                    self.client_read(st, line, stored)?;
                    blank(&start.fields);
                    Ok(true)
                }
                // SaveRecord left an empty line: `Update(false)` there is the refresh after a save.
                [SaveRecord, Update(false)] => {
                    blank(&start.fields);
                    self.client_after_save(st, line)
                }
                _ => {
                    blank(&start.fields);
                    Ok(false)
                }
            },
            _ => Ok(false),
        }
    }

    /// The page goes to the row of the view at the place of the stored key Rec holds.
    fn client_at_stored_key(&mut self, st: &St, line: &mut FilterLine, reread: bool) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        match self.nearest_row(&rec)? {
            Some(row) => self.client_stays_on(st, line, &row, reread).map(|()| true),
            None => Ok(false),
        }
    }
}
