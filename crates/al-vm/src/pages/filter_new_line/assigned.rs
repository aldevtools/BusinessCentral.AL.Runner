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
//! A line whose key stays blank follows them when the code asks for the store (the x_Set, x_NSet and x_NSetUF cells; `Update(true)`
//! there is that store and the read of x_NSetUF, a Close is the one of b_NoSKC). Without such a call it is measured on a page
//! whose view does not have the row (`line_outside_view`; with OnNewRecord the W_CalcNote and W_NoteCalc cells of
//! corpus-pr2937:"NLF FlowField Tests").
//!
//! A FlowField or a FlowFilter field is no part of the row: a change of one alone makes no row, and every comparison with a
//! stored row leaves them out (`Session::same_stored_fields`; the same codeunit).
//!
//! `filter_line_store` (by `save_record_now`) stores the row where the code asks for the save; `assigned_line_after_action`
//! (by `filter_line_after_action`) does the rest.

use super::*;

/// A save by the action after the one that stored the line (`Session::later_save`).
enum LaterSave {
    Modify,
    NoSuchRow,
}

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

    /// Whether the view of the page does not have Rec as the code left it.
    fn line_outside_view(&self, st: &St) -> bool {
        let rec = self.page_rec(st);
        let r = rec.borrow();
        !al_builtins::filter::row_passes_checked(&r.fields, &r.filters)
    }

    /// Whether Rec holds the row the table has under its key.
    pub(super) fn rec_as_stored(&mut self, rec: &Rec) -> Result<bool, Signal> {
        match self.stored_row(rec)? {
            Some(row) => self.same_stored_fields(rec, &rec.borrow().fields, &row),
            None => Ok(false),
        }
    }

    /// Whether the table still has the row the page stored as `stored`.
    fn still_stored(&mut self, rec: &Rec, stored: &[Value]) -> Result<bool, Signal> {
        match self.stored_as(rec, stored)? {
            Some(row) => self.same_stored_fields(rec, &row, stored),
            None => Ok(false),
        }
    }

    /// Whether the code of the running action changed stored fields of Rec on the untouched line and did nothing else to Rec,
    /// its view or the page's table: the row it makes is not stored yet.
    fn line_assigned(&mut self, st: &St, line: &FilterLine, start: &CallStart) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let table = self.table(&rec)?.object;
        let assigned = {
            let r = rec.borrow();
            !self.same_stored_fields(&rec, &r.fields, &start.fields)?
                && crate::records::same_filters(&start.filters, &r.filters)
        };
        Ok(assigned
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
        let key = table.primary_key(&rec.borrow().fields);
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
            && self.rec_as_stored(&rec)?)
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
        let stored = match &start.stored {
            Some(stored) => match self.later_save(st, stored)? {
                Some(LaterSave::Modify) => self.store_line(st, Some(&start.fields))?,
                Some(LaterSave::NoSuchRow) => return self.modify_blank_key(st, &start.fields).map(|()| true),
                None => return Ok(false),
            },
            None if self.line_assigned(st, &line, start)? => self.store_line(st, None)?,
            None => return Ok(false),
        };
        if let Some(call) = st.borrow_mut().filter_line.as_mut().and_then(|l| l.at_call.as_mut()) {
            call.stored = Some(stored);
        }
        Ok(true)
    }

    /// `CurrPage.Close` in an action that stored the line: Rec holds the values the line had when the action began, before the
    /// close triggers of the page run, whatever the code called or assigned since the store (the b_SClose, b_UClose, b_NSClose and
    /// b_NUClose cells, and every b_ cell of round 5 with a C). Measured on a page the test opened, whose close triggers are its
    /// own, while the stored row is as the page stored it; any other close after a store is refused, as before these rules.
    pub(in crate::pages) fn filter_line_close(&mut self, st: &St) -> Result<(), Signal> {
        let Some(line) = st.borrow().filter_line.clone() else {
            return Ok(());
        };
        let Some((start, stored)) = line.at_call.as_ref().and_then(|c| c.stored.as_ref().map(|s| (c, s))) else {
            return Ok(());
        };
        let object = st.borrow().object as usize;
        let events = ["onqueryclosepageevent", "onclosepageevent"];
        let rec = self.page_rec(st);
        let measured = st.borrow().opened_by_test
            && !self.ext_declares(st, &["onqueryclosepage", "onclosepage"])
            && !events.iter().any(|e| self.engine().events.is_subscribed(object, e))
            && self.stores_from_line(st)
            && crate::records::same_filters(&start.filters, &rec.borrow().filters)
            && self.still_stored(&rec, stored)?;
        if !measured {
            return unsupported(UPDATE_ON_NO_ROW);
        }
        self.blank_line(st, start);
        Ok(())
    }

    /// The running action stored the line and closed the page (`filter_line_close`): a save or an Update after that does nothing (the
    /// b_ cells with a C before another call).
    pub(in crate::pages) fn closed_after_store(st: &St) -> bool {
        let s = st.borrow();
        let call = s.filter_line.as_ref().and_then(|line| line.at_call.as_ref());
        !s.open && call.is_some_and(|call| call.stored.is_some())
    }

    /// What a save after the first one of the action does to the row the page stored as `stored`: it modifies that row, also when
    /// Rec did not change since. A blank key on Rec asks for a row that is not there. `None`: no cell (another key, a row
    /// that another variable changed, OnModifyRecord of a page extension or a subscriber).
    fn later_save(&mut self, st: &St, stored: &[Value]) -> Result<Option<LaterSave>, Signal> {
        let object = st.borrow().object as usize;
        let on_modify = "onmodifyrecord";
        if self.ext_declares(st, &[on_modify]) || self.engine().events.is_subscribed(object, "onmodifyrecordevent") {
            return Ok(None);
        }
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let same_row = Self::same_key(&table.primary_key(stored), &table.primary_key(&rec.borrow().fields));
        Ok(if same_row {
            self.still_stored(&rec, stored)?.then_some(LaterSave::Modify)
        } else {
            (self.stored_row(&rec)?.is_none() && !self.line_has_key(st)? && !self.declares(st, on_modify))
                .then_some(LaterSave::NoSuchRow)
        })
    }

    /// The save of a stored row whose key the code made blank: the Modify finds no row and raises its error.
    fn modify_blank_key(&mut self, st: &St, line: &[Value]) -> Result<(), Signal> {
        assume(Assumption::ListHeaderFilterNewLine);
        self.set_xrec_fields(st, line.to_vec());
        let rec = self.page_rec(st);
        self.ret_used = false;
        self.modify_saved_row(st, &rec).map(|_| ())
    }

    /// The line goes into the table, as a new row or as a change of the row it made before, and the page shows the line as before.
    /// `modify`: the line as it was before the first save of the action. It is the xRec of every modify trigger of the later
    /// saves (the s_ cells, also for a third save). Gives the row.
    fn store_line(&mut self, st: &St, modify: Option<&[Value]>) -> Result<Vec<Value>, Signal> {
        assume(Assumption::ListHeaderFilterNewLine);
        let line = st.borrow_mut().filter_line.take();
        let (rows, from_start, eof, whole) = {
            let w = &st.borrow().window;
            (w.to_vec(), w.from_start, w.eof, w.whole)
        };
        st.borrow_mut().dirty = true;
        let saved = match modify {
            None => self.save_row(st),
            Some(line) => {
                self.set_xrec_fields(st, line.to_vec());
                let mut s = st.borrow_mut();
                (s.cursor, s.draft, s.set_value_held) = (Cursor::Row, false, true);
                drop(s);
                self.save_row_outcome(st).and_then(|modified| match modified {
                    Some(_) => Ok(()),
                    // OnModifyRecord kept the page from the save: no cell.
                    None => unsupported(UPDATE_ON_NO_ROW),
                })
            }
        };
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
                } else if (self.line_has_key(st)? || self.line_outside_view(st))
                    && self.line_assigned(st, line, start)?
                {
                    // A blank key on a line the view has is measured only for a store that the code asks for (the x_N cells).
                    self.store_line(st, None)?;
                } else {
                    return Ok(false);
                }
                let own = self.row_key(&self.page_rec(st))?;
                line.stored_at = Some(self.stored_at(st, start, &own)?);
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
                let (key, object) = (table.primary_key(stored), table.object);
                let same_row = Self::same_key(&key, &table.primary_key(&rec.borrow().fields));
                // Another key than a blank one, assigned after the store, has no cell. Nor has one rule for all versions the
                // list of a store whose table code took rows out of the view.
                if !same_row && self.line_has_key(st)? || self.store_took_a_held_row(st, line, object, &key)? {
                    return Ok(false);
                }
                let keeps = saves.iter().all(|s| *s == SaveRecord);
                line.stored_at = Some(self.stored_at(st, start, &key)?);
                if keeps {
                    self.client_keeps_rows(st, line, start, stored)
                } else {
                    self.client_reads_again(st, line, Some(stored), true)
                }
            }
            _ => Ok(false),
        }
    }

    /// `line_assigned` for `Update(false)`, which stores nothing: measured where `line_outside_view` holds on a page without
    /// OnNewRecord.
    fn line_dropped(&mut self, st: &St, line: &FilterLine, start: &CallStart) -> Result<bool, Signal> {
        Ok(self.line_outside_view(st)
            && !self.runs_row_trigger(st, "onnewrecord")
            && self.line_assigned(st, line, start)?)
    }

    /// The row in the table with the key of `values`.
    fn stored_as(&mut self, rec: &Rec, values: &[Value]) -> Result<Option<Vec<Value>>, Signal> {
        let probe = Rc::new(RefCell::new(rec.borrow().working_copy()));
        probe.borrow_mut().fields = values.to_vec().into();
        self.stored_row(&probe)
    }

    /// Whether a page extension of the page has one of the triggers `names`.
    fn ext_declares(&self, st: &St, names: &[&str]) -> bool {
        let engine = self.engine();
        page_of(&engine, st)
            .ext_triggers
            .iter()
            .any(|(n, _, _)| names.contains(&n.as_str()))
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
        // After `Rec.Insert` (`stored` is `None`) only a FlowField or a FlowFilter field of Rec can differ from the row.
        let assigned = own && !Self::same_values(&now, &row) && stored.is_none_or(|s| !Self::same_values(s, &now));
        if let (true, Some(stored)) = (assigned, stored)
            && !self.same_stored_fields(&rec, &row, stored)?
        {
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
        self.client_stays_on(st, line, &near, None)?;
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
        let (own, place) = (self.table(&rec)?.primary_key(stored), self.row_key(&near)?);
        let in_view = self.row_in_view(&rec, &own)?.is_some();
        // When the page does not hold the row at that place, it reads its rows again and goes to that row (the v_TM_45_*S cells;
        // it holds the row in the q_NRC_45_R9* cells): no rule has that.
        if !in_view && st.borrow().window.at(&place).is_none() {
            return Ok(false);
        }
        let now = rec.borrow().fields.to_vec();
        let row = self.stored_as(&rec, stored)?;
        if !self.client_reads_near(st, line, Some(stored), &near)? {
            return Ok(false);
        }
        let as_shown = |key: Key| WindowRow {
            key,
            stored: stored.to_vec(),
            shown: rec.borrow().fields.to_vec(),
        };
        if Self::same_key(&own, &place) {
            Self::leaves_line(st);
            st.borrow_mut().cursor = Cursor::Row;
            line.list = Some(Self::client_list(st, line, Some(as_shown(own.clone()))));
            line.cursor = Some(own);
            self.set_xrec(st);
            return Ok(true);
        }
        match row {
            // The code made the key of Rec blank: the page goes to the row it stored (the b_NoSSK, SAK, SKA and SKK cells).
            Some(row) if in_view => {
                self.client_read(st, line, &row)?;
                Self::leaves_line(st);
                for _ in 0..2 {
                    self.client_current(st, line, &row)?;
                }
                line.list = Some(Self::client_list(st, line, Some(as_shown(own))));
                return Ok(true);
            }
            Some(row) => {
                if self.same_stored_fields(&rec, &row, stored)? || self.same_stored_fields(&rec, &row, &now)? {
                    self.client_read(st, line, &row)?;
                }
            }
            None => {
                let near = near.borrow().fields.to_vec();
                self.client_current(st, line, &near)?;
                line.cursor = None;
                let mut s = st.borrow_mut();
                (s.cursor, s.draft, s.placeholder_line) = (Cursor::NewLine, true, true);
            }
        }
        line.list = Some(Self::client_list(st, line, None));
        self.blank_line(st, start);
        Ok(true)
    }
}
