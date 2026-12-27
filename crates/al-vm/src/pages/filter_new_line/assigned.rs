//! An action on the line of `filter_new_line.rs` whose code makes a new row of the line: it assigns fields of Rec, or it calls
//! `Rec.Insert` (BC 28.5, corpus-pr2937:"NLA RecAssign Tests"). The row in the table counts, with the key and the fields that
//! table code, subscribers and AutoIncrement left it, and the view as the action left it, asked after the store:
//! - no call of `CurrPage`, or any `Update`: the page reads its list again and goes to the row of the view at the place of the
//!   stored key: that row, the nearest one after it, else the last one (`client_reads_again`);
//! - `SaveRecord` alone: the page keeps the rows it holds. It stays on the stored row when the view has it, else on the line
//!   (`client_keeps_rows`);
//! - `CurrPage.Close` after the store: the page drops the values, and nothing is read (`filter_line_close`);
//! - `Update(false)` alone: the page drops the values, stores nothing and refreshes as after an action that assigned nothing.
//!
//! The cells of these rules give the line a key. A line whose key stays blank is measured on a page without OnNewRecord whose view
//! does not have the row, for one store and no other step after it (`line_outside_view`, `blank_key_row_left_alone`).
//!
//! `filter_line_store` (by `save_record_now`) stores the row where the code asks for the save; `assigned_line_after_action`
//! (by `filter_line_after_action`) does the rest.

use super::*;

impl Session {
    /// Whether the page is one of the measured ones: its rows in the ascending order of the primary key, no code on
    /// OnInsertRecord, row triggers of the page alone, and rows held.
    fn stores_from_line(&self, st: &St) -> bool {
        let object = st.borrow().object as usize;
        let rec = self.page_rec(st);
        let r = rec.borrow();
        r.key == 0
            && r.ascending
            && r.field_descending == 0
            && !st.borrow().window.is_empty()
            && !self.declares_or_ext_declares(st, "oninsertrecord")
            && !self.engine().events.is_subscribed(object, "oninsertrecordevent")
            && !self.others_run_row_triggers(st)
    }

    /// Whether the code gave Rec a key.
    fn line_has_key(&self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        Ok(!Self::key_is_blank(&rec, &table)?)
    }

    /// Whether the page runs no OnNewRecord and its view does not have Rec as the code left it.
    fn line_outside_view(&self, st: &St) -> bool {
        let rec = self.page_rec(st);
        let r = rec.borrow();
        !al_builtins::filter::row_passes_checked(&r.fields, &r.filters) && !self.runs_row_trigger(st, "onnewrecord")
    }

    /// Whether the code of the running action assigned fields of Rec on the untouched line and did nothing else to Rec, its
    /// view or the page's table: the row it makes is not stored yet.
    fn line_assigned(&mut self, st: &St, line: &FilterLine, start: &CallStart) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let table = self.table(&rec)?.object;
        let assigned = {
            let r = rec.borrow();
            !Self::same_values(&start.fields, &r.fields) && crate::records::same_filters(&start.filters, &r.filters)
        };
        Ok(assigned
            && (self.line_has_key(st)? || self.line_outside_view(st))
            && Self::on_untyped_new_line(st)
            && self.stores_from_line(st)
            && self.other_table_writes_since(line.writes, table).is_some()
            && self.stored_row(&rec)?.is_none()
            && self.refuse_delayed_blank_not_blank_key(st).is_ok())
    }

    /// Whether the line is in the table as one new row, the only write to the page's table since the action began, and Rec still
    /// holds that row: `Rec.Insert` in its code, or the store of `filter_line_store`.
    fn line_is_the_one_insert(&mut self, st: &St, line: &FilterLine, start: &CallStart) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let now = rec.borrow().fields.to_vec();
        let key = table.primary_key(&now);
        let inserted = self.tx.writes_since(line.writes).is_some_and(|writes| {
            let mut own = writes.iter().filter(|w| w.table == table.object);
            own.next()
                .is_some_and(|w| w.kind == crate::state::TxWriteKind::Insert && Self::same_key(&w.pk, &key))
                && own.next().is_none()
        });
        Ok(inserted
            && Self::on_untyped_new_line(st)
            && self.stores_from_line(st)
            && crate::records::same_filters(&start.filters, &rec.borrow().filters)
            && self.stored_row(&rec)?.is_some_and(|row| Self::same_values(&row, &now)))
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
        let stored = match &start.stored {
            Some(stored) if self.stored_line_assigned(st, stored)? => self.store_line(st, false)?,
            None if self.line_assigned(st, &line, start)? => self.store_line(st, true)?,
            _ => return Ok(false),
        };
        if let Some(call) = st.borrow_mut().filter_line.as_mut().and_then(|l| l.at_call.as_mut()) {
            call.stored = Some(stored);
        }
        Ok(true)
    }

    /// `CurrPage.Close` in an action that stored the line: Rec holds the values the line had when the action began (the b_SClose,
    /// b_UClose, b_NSClose and b_NUClose cells). Measured on a page the test opened, without close triggers, for a close right
    /// after the store; any other close after a store is refused, as before these rules.
    pub(in crate::pages) fn filter_line_close(&mut self, st: &St) -> Result<(), Signal> {
        let Some(line) = st.borrow().filter_line.clone() else {
            return Ok(());
        };
        let Some(start) = line.at_call.as_ref().filter(|call| call.stored.is_some()) else {
            return Ok(());
        };
        let measured = st.borrow().opened_by_test
            && !self.runs_row_trigger(st, "onqueryclosepage")
            && !self.runs_row_trigger(st, "onclosepage")
            && self.line_has_key(st)?
            && self.line_is_the_one_insert(st, &line, start)?;
        if !measured {
            return unsupported(UPDATE_ON_NO_ROW);
        }
        self.blank_line(st, start);
        Ok(())
    }

    /// The running action stored the line, and Rec still holds that row.
    fn stored_unchanged(&self, st: &St, start: &CallStart) -> bool {
        let rec = self.page_rec(st);
        let now = rec.borrow();
        start.stored.as_ref().is_some_and(|s| Self::same_values(s, &now.fields))
    }

    /// Whether the code only assigned other fields of Rec since the page stored it as `stored` (the SaveAssignSave cells). A page
    /// with code on OnModifyRecord is not measured.
    fn stored_line_assigned(&mut self, st: &St, stored: &[Value]) -> Result<bool, Signal> {
        let object = st.borrow().object as usize;
        let rec = self.page_rec(st);
        Ok(self.line_has_key(st)?
            && !self.declares_or_ext_declares(st, "onmodifyrecord")
            && !self.engine().events.is_subscribed(object, "onmodifyrecordevent")
            && self
                .stored_row(&rec)?
                .is_some_and(|row| Self::same_values(&row, stored)))
    }

    /// The line goes into the table, as a new row (`new`) or as a change of the row it made before, and the page shows the line
    /// as before. Gives the row.
    fn store_line(&mut self, st: &St, new: bool) -> Result<Vec<Value>, Signal> {
        assume(Assumption::ListHeaderFilterNewLine);
        let line = st.borrow_mut().filter_line.take();
        let (rows, from_start, eof, whole) = {
            let w = &st.borrow().window;
            (w.to_vec(), w.from_start, w.eof, w.whole)
        };
        {
            let mut s = st.borrow_mut();
            s.dirty = true;
            if !new {
                (s.cursor, s.draft) = (Cursor::Row, false);
            }
        }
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

    /// After the action: `false` when it made no row on a measured page, or did more than one of the steps above; Rec keeps
    /// what the code did to it. `filter_line_after_action` refuses a `false` after the page stored the row.
    pub(super) fn assigned_line_after_action(
        &mut self,
        st: &St,
        line: &mut FilterLine,
        start: &CallStart,
    ) -> Result<bool, Signal> {
        use CurrPageSave::{SaveRecord, Update};
        match (start.saves.as_slice(), &start.stored) {
            ([], None) => {
                let by_code = self.line_has_key(st)? && self.line_is_the_one_insert(st, line, start)?;
                if by_code {
                    assume(Assumption::ListHeaderFilterNewLine);
                } else if self.line_assigned(st, line, start)? {
                    self.store_line(st, true)?;
                } else {
                    return Ok(false);
                }
                // The insert ran, so no other row can answer.
                if !self.client_reads_again(st, line, None, by_code)? {
                    return unsupported(UPDATE_ON_NO_ROW);
                }
                Ok(true)
            }
            ([Update(false)], None) if self.line_dropped(st, line, start)? => {
                let assigned = self.page_rec(st).borrow().fields.to_vec();
                self.blank_line(st, start);
                let served = self.client_refresh(st, line, true)?;
                if !served {
                    self.page_rec(st).borrow_mut().fields = assigned.into();
                }
                Ok(served)
            }
            (saves, Some(stored)) if self.stores_from_line(st) => {
                let rec = self.page_rec(st);
                let table = self.table(&rec)?;
                let same_row = Self::same_key(&table.primary_key(stored), &table.primary_key(&rec.borrow().fields));
                if !same_row || !(self.line_has_key(st)? || self.blank_key_row_left_alone(st, line, start)?) {
                    return Ok(false);
                }
                if saves.iter().all(|s| *s == SaveRecord) {
                    self.client_keeps_rows(st, line, start, stored)
                } else {
                    self.client_reads_again(st, line, Some(stored), true)
                }
            }
            _ => Ok(false),
        }
    }

    /// Whether the code did nothing after the one store of the line but the calls measured for a row with a blank key.
    fn blank_key_row_left_alone(&mut self, st: &St, line: &FilterLine, start: &CallStart) -> Result<bool, Signal> {
        use CurrPageSave::{SaveRecord, Update};
        let calls = matches!(
            start.saves.as_slice(),
            [Update(true)] | [SaveRecord] | [SaveRecord, Update(false)]
        );
        Ok(calls && self.line_is_the_one_insert(st, line, start)?)
    }

    /// `line_assigned` for `Update(false)`, which stores nothing: measured where `line_outside_view` holds.
    fn line_dropped(&mut self, st: &St, line: &FilterLine, start: &CallStart) -> Result<bool, Signal> {
        Ok(self.line_outside_view(st) && self.line_assigned(st, line, start)?)
    }

    /// Rec holds the values the line had when the action began.
    fn blank_line(&self, st: &St, start: &CallStart) {
        let rec = self.page_rec(st);
        let mut r = rec.borrow_mut();
        r.fields = start.fields.clone().into();
        r.position = None;
    }

    /// The first read after the code of the action stored the row: the row `near`. Values the code assigned to Rec after the
    /// page stored it as `stored` are still there for that read (the NSAssign2 and NUAssign2 cells). `false`, before anything
    /// ran: the row is Rec's own, and another variable changed it too.
    fn client_reads_near(
        &mut self,
        st: &St,
        line: &mut FilterLine,
        stored: Option<&[Value]>,
        near: &Rec,
    ) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let row = near.borrow().fields.to_vec();
        let now = rec.borrow().fields.to_vec();
        let own = Self::same_key(&self.row_key(near)?, &self.row_key(&rec)?);
        let assigned = own && !Self::same_values(&now, &row) && stored.is_some_and(|s| !Self::same_values(s, &now));
        if assigned && !stored.is_some_and(|s| Self::same_values(s, &row)) {
            return Ok(false);
        }
        self.client_read(st, line, if assigned { &now } else { &row })?;
        Ok(true)
    }

    /// The page reads its list again and goes to the row of the view at the place of Rec's key; after a store by the code of the
    /// action (`by_code`) it reads that row once before. `false`, before anything ran: the view has no row.
    fn client_reads_again(
        &mut self,
        st: &St,
        line: &mut FilterLine,
        stored: Option<&[Value]>,
        by_code: bool,
    ) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let Some(near) = self.nearest_row(&rec)? else {
            return Ok(false);
        };
        if by_code && !self.client_reads_near(st, line, stored, &near)? {
            return Ok(false);
        }
        self.client_stays_on(st, line, &near, false)?;
        Ok(true)
    }

    /// `SaveRecord` alone: the page keeps the rows it holds and stays on the row it stored, `stored`. When the view does not have
    /// that row, it reads the row at its place and then the stored row (not a row another variable changed since: the SModAll
    /// cell), and shows the line again. A row the code deleted is not read: the row at its place is the current one before the
    /// line shows (the SDel cells). `false`, before anything ran: the view has no row.
    fn client_keeps_rows(
        &mut self,
        st: &St,
        line: &mut FilterLine,
        start: &CallStart,
        stored: &[Value],
    ) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let Some(near) = self.nearest_row(&rec)? else {
            return Ok(false);
        };
        let (own, place) = (self.row_key(&rec)?, self.row_key(&near)?);
        line.kept = true;
        let now = rec.borrow().fields.to_vec();
        let row = self.stored_row(&rec)?;
        if !self.client_reads_near(st, line, Some(stored), &near)? {
            return Ok(false);
        }
        if Self::same_key(&own, &place) {
            Self::leaves_line(st);
            st.borrow_mut().cursor = Cursor::Row;
            line.cursor = Some(own);
            self.set_xrec(st);
            return Ok(true);
        }
        match row {
            Some(row) if [stored, now.as_slice()].iter().any(|v| Self::same_values(v, &row)) => {
                self.client_read(st, line, &row)?;
            }
            Some(_) => {}
            None => {
                let near = near.borrow().fields.to_vec();
                self.client_current(st, line, &near)?;
                line.cursor = None;
                let mut s = st.borrow_mut();
                (s.cursor, s.draft, s.placeholder_line) = (Cursor::NewLine, true, true);
            }
        }
        self.blank_line(st, start);
        Ok(true)
    }
}
