//! When a page reads its row again: the reads of an action that did not call `CurrPage.Update` (`read_page_again`), a real
//! View/Edit switch (`switch_mode_and_read`), and the row another page's action or OnValidate changed
//! (`action_beside_other_pages`, `onvalidate_beside_other_pages`; al-runner issues 12427 and 12428). Whether that code changed
//! the row is asked of the table: the stored row before the trigger against the one after the action. Cell names (C01, S10,
//! ...) are the tests of the corpus pull request the assumption `testpage-row-reread` cites.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::record_op::RecordOp;

impl Session {
    /// The reads of the row before the trigger of an action that reads rows. `true`: the row was gone and was read
    /// (`gone_row_before_action`), so the refresh after the action starts from it.
    pub(super) fn read_row_before_action(
        &mut self,
        st: &St,
        read_after_goto: bool,
        read_unread_row: bool,
    ) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        if self.stored_row(&rec)?.is_some() {
            // A GoToKey that moved a list without OnAfterGetCurrRecord: the row is read once more first
            // (corpus:"LT AI List Update Order"/Keep_Nav, corpus:"LT AI List Update Order"/Keep_Plain, corpus:"LT AI List Update Order"/DropCurrent_RowsAfter_FindOnly, corpus:"LT AI List Update Order"/DropCurrent_RowsAfter_Plain `R:R1002;R:R1002;A:...`; corpus:"LT QG GoToKey Next Call").
            if read_after_goto {
                self.read_after_goto_move(st, false)?;
            }
            // A later row the client reached by `Next` alone (`note_client_row_at_action`).
            if read_unread_row {
                self.populate_current(st)?;
            }
            self.sync_marked_row(st)?;
            self.populate_current(st)?;
            return Ok(false);
        }
        let gone = self.gone_row_before_action(st)?;
        if gone {
            assume(Assumption::ListValidateFilterGetRecordOnly);
            self.populate_current(st)?;
        }
        Ok(gone)
    }

    /// Whether the page stands on a row that is no longer stored while its view still holds rows, before an action: the client
    /// reads that row once more before the action, and not after it (corpus pull request 2703, "LT WR3 H3 Ws Tests":
    /// H3_noupd_delcur_middle `all=B1:A5 S(..) B1..B5 B1 A4..A1`; H3_noupd_delcur_only, no row left: `all=:S()`).
    fn gone_row_before_action(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        // A page without a repeater keeps its answer (al-runner issue 11845).
        if !self.is_list(st) || self.stored_row(&rec)?.is_some() || !self.get_record_only_cell(st)? {
            return Ok(false);
        }
        Ok(self.view_row_count(st)? > 0)
    }

    /// The refresh after that action, as after a header OnValidate that deleted the row (H3_delcur_middle): `false` when the
    /// action put the row back or left the view without rows, the caller goes on.
    pub(super) fn refresh_from_gone_row(&mut self, st: &St) -> Result<bool, Signal> {
        if !st.borrow().open || !self.gone_row_before_action(st)? {
            return Ok(false);
        }
        assume(Assumption::ListValidateFilterGetRecordOnly);
        self.reread_view_after_filter(st, false, false)?;
        Ok(true)
    }

    /// The reads of an action that did not call `CurrPage.Update`, before the refresh's own (see
    /// `action_invoke`).
    pub(super) fn read_page_again(&mut self, st: &St) -> Result<(), Signal> {
        if !st.borrow().open || st.borrow().cursor != Cursor::Row || st.borrow().draft {
            return Ok(());
        }
        let rec = self.page_rec(st);
        if self.stored_row(&rec)?.is_none() {
            return Ok(());
        }
        if !self.is_list(st) {
            return self.populate_current(st);
        }
        let key = self.row_key(&rec)?;
        // A list part with one row, without OnAfterGetCurrRecord: the row is read once more before the refresh's own read (misc/
        // corpus:"LT PnG New Record"/PartPendingNewRowSavedBeforeAction: `Part.AGR` twice after the action). More rows are not pinned.
        if st.borrow().host.is_some() && !self.declares(st, "onaftergetcurrrecord") {
            let alone = {
                self.ret_used = true;
                let after = matches!(self.record_op(RecordOp::Next, &rec, &mut [Value::Integer(1)])?, Value::Integer(n) if n != 0);
                let mut pk = key.clone();
                self.ret_used = true;
                self.record_op(RecordOp::Get, &rec, &mut pk)?;
                self.ret_used = true;
                let before = matches!(self.record_op(RecordOp::Next, &rec, &mut [Value::Integer(-1)])?, Value::Integer(n) if n != 0);
                let mut pk = key.clone();
                self.ret_used = true;
                self.record_op(RecordOp::Get, &rec, &mut pk)?;
                !after && !before
            };
            if alone {
                return self.populate_current(st);
            }
            return Ok(());
        }
        if self.declares(st, "onaftergetcurrrecord") && self.declares(st, "onaftergetrecord") {
            return self.read_list_again_from_row(st, &rec, &key);
        }
        if !self.stands_on_first_of_view(st, &rec, &key)?
            || self.view_row_count(st)? > 1 && self.get_record_only_rereads(st)?
        {
            return self.read_list_again_from_row(st, &rec, &key);
        }
        st.borrow_mut().landing_first = true;
        let r = self.populate_window(st);
        st.borrow_mut().landing_first = false;
        r?;
        st.borrow_mut().window.from_start = true;
        Ok(())
    }

    /// The built-in View or Edit that really changes the mode of `st`: a typed value is saved, then the page and its parts read
    /// their current row again (`TestPageRowReread`: C01 to C03, U02, D01, D03, L01, L06). A typed value whose stored row
    /// changed under the page is not saved and nothing is read (U03).
    pub(super) fn switch_mode_and_read(&mut self, st: &St, mode: PageMode) -> Result<Value, Signal> {
        let typed = st.borrow().dirty;
        if typed && !self.typed_row_as_read(st)? {
            return self.switch_mode(st, mode);
        }
        if typed {
            assume(Assumption::TestPageRowReread);
            self.save_row(st)?;
        }
        let v = self.switch_mode(st, mode)?;
        for p in super::shown::shown_tree(st) {
            if self.read_current_row_again(&p)? {
                p.borrow_mut().mode_actions.note_row_read();
            }
        }
        Ok(v)
    }

    /// Runs action `idx` of `st` as `action_invoke` does. The typed value of another page the test opened is saved first (U04,
    /// U05, L10). After it, each other page whose current row the action's code changed reads that row again (S10 to S13, F03 to
    /// F07, F13 to F15, D05, D06).
    pub(super) fn action_beside_other_pages(&mut self, st: &St, idx: usize) -> Result<Value, Signal> {
        self.save_typed_beside_action(st)?;
        self.pages.rows_beside_action.push(Vec::new());
        let r = self.action_invoke(st, idx);
        let rows = self.pages.rows_beside_action.pop().unwrap_or_default();
        let v = r?;
        self.read_changed_rows(rows)?;
        Ok(v)
    }

    /// The trigger of the running action of `st` starts, after the client's own save, which does not count (S08, S09, S16).
    pub(super) fn note_rows_beside_action(&mut self, st: &St) -> Result<(), Signal> {
        let rows = self.rows_of_other_pages(st)?;
        if let Some(noted) = self.pages.rows_beside_action.last_mut() {
            *noted = rows;
        }
        Ok(())
    }

    /// The trigger failed: what other pages show then is not measured.
    pub(super) fn forget_rows_beside_action(&mut self) {
        if let Some(noted) = self.pages.rows_beside_action.last_mut() {
            noted.clear();
        }
    }

    /// OnValidate (routine `r`) of control `idx` of `st`; other pages whose row it changed read it again (F11).
    pub(super) fn onvalidate_beside_other_pages(&mut self, st: &St, idx: usize, r: usize) -> Result<Value, Signal> {
        let rows = self.rows_of_other_pages(st)?;
        let v = self.control_routine(st, idx, r)?;
        self.read_changed_rows(rows)?;
        Ok(v)
    }

    /// The pages the running test method opened itself and holds open in a variable beside the one `st` belongs to; none when
    /// the test did not open that one. A page an earlier test left open is not read (C13, S10 to S13 log only their own pages).
    fn other_test_pages(&self, st: &St) -> Vec<St> {
        let root = super::shown::shown_root(st);
        let this_method = self.pages.test_methods_started;
        let test_opened = |p: &St| {
            let s = p.borrow();
            let by_test = s.opened_by_test && s.opened_in_test_method == this_method;
            s.open && by_test && !s.modal && s.host.is_none() && s.running_action.is_none() && {
                drop(s);
                crate::page_held_bindings::page_outside_refs(p) > 1
            }
        };
        if !root.borrow().opened_by_test || root.borrow().modal {
            return Vec::new();
        }
        let pages = self.events.pages_with_instance.iter().filter_map(std::rc::Weak::upgrade);
        pages.filter(|p| !Rc::ptr_eq(p, &root) && test_opened(p)).collect()
    }

    /// Whether `st` stands on a row it can read again: not the new line, not a typed value, not a temporary source (T02).
    fn shows_table_row(&self, st: &St) -> bool {
        let s = st.borrow();
        s.open && s.cursor == Cursor::Row && !s.draft && !s.dirty && self.has_source(st) && {
            drop(s);
            !self.page_rec(st).borrow().temporary
        }
    }

    fn rows_of_other_pages(&mut self, st: &St) -> Result<Vec<ShownStoredRow>, Signal> {
        let mut rows = Vec::new();
        for root in self.other_test_pages(st) {
            for page in super::shown::shown_tree(&root) {
                if self.shows_table_row(&page)
                    && let Some(stored) = self.stored_row(&self.page_rec(&page))?
                {
                    rows.push(ShownStoredRow { page, stored });
                }
            }
        }
        Ok(rows)
    }

    /// Each page of `rows` whose stored row is another one now reads it again. An unchanged row (F01, F02, F08, F09) and a
    /// row that is gone (not measured) are left.
    fn read_changed_rows(&mut self, rows: Vec<ShownStoredRow>) -> Result<(), Signal> {
        for ShownStoredRow { page, stored } in rows {
            if !self.shows_table_row(&page) {
                continue;
            }
            let rec = self.page_rec(&page);
            let Some(now) = self.stored_row(&rec)? else { continue };
            if !self.same_stored_fields(&rec, &stored, &now)? {
                assume(Assumption::TestPageRowReread);
                self.read_current_row_again(&page)?;
            }
        }
        Ok(())
    }

    /// Whether the stored row of `st`, which holds a typed value, is still the one the page read.
    fn typed_row_as_read(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.has_source(st) || st.borrow().cursor != Cursor::Row || st.borrow().draft {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let read = self.page_xrec_fields(st);
        match self.stored_row(&rec)? {
            Some(stored) => self.same_stored_fields(&rec, &read, &stored),
            None => Ok(false),
        }
    }

    /// Before an action of `st`: the typed value of another page is saved, and `st` reads its row again when that changed it.
    /// A page or table with its own modify code is not measured.
    fn save_typed_beside_action(&mut self, st: &St) -> Result<(), Signal> {
        for page in self.other_test_pages(st) {
            if !page.borrow().dirty || !self.has_source(&page) || self.page_rec(&page).borrow().temporary {
                continue;
            }
            let object = page.borrow().object as usize;
            let modify_code = self.declares(&page, "onmodifyrecord")
                || self.declares_record_trigger(&page, &["onmodify"])
                || self.engine().events.any_subscriber_of(object);
            if modify_code || !self.typed_row_as_read(&page)? {
                continue;
            }
            let own = if self.shows_table_row(st) { self.stored_row(&self.page_rec(st))? } else { None };
            assume(Assumption::TestPageRowReread);
            self.save_row(&page)?;
            if let Some(stored) = own {
                self.read_changed_rows(vec![ShownStoredRow { page: st.clone(), stored }])?;
            }
        }
        Ok(())
    }

    /// The current row of `st`, read again: OnFindRecord(`=`), OnAfterGetRecord, OnAfterGetCurrRecord. A read nobody can see (no
    /// row trigger, the same values) carries no assumption. `false`: no stored row to read.
    fn read_current_row_again(&mut self, st: &St) -> Result<bool, Signal> {
        let readable = {
            let s = st.borrow();
            s.open && s.cursor == Cursor::Row && !s.draft && !s.dirty
        };
        if !readable || !self.has_source(st) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let Some(stored) = self.stored_row(&rec)? else {
            return Ok(false);
        };
        let before = rec.borrow().fields.to_vec();
        if !self.nav_find(st, "=")? {
            return Ok(false);
        }
        self.populate_current(st)?;
        self.current_record_trigger(st, None)?;
        let shown = rec.borrow().fields.to_vec();
        let key = self.row_key(&rec)?;
        let row_code = ["onfindrecord", "onaftergetrecord", "onaftergetcurrrecord"].iter().any(|t| self.declares(st, t))
            || self.engine().events.any_subscriber_of(st.borrow().object as usize);
        if row_code || !Self::same_values(&before, &shown) {
            assume(Assumption::TestPageRowReread);
        }
        if let Some(w) = st.borrow_mut().window.iter_mut().find(|w| Self::same_key(&w.key, &key)) {
            w.stored = stored;
            w.shown = shown;
        }
        self.shown_refresh(st);
        Ok(true)
    }
}

/// A page and the stored row it stood on.
pub(crate) struct ShownStoredRow {
    page: St,
    stored: Vec<Value>,
}
