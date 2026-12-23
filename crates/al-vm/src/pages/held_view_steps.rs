//! The steps on a long list whose whole view the client holds, as `Last` leaves it (`long_view.rs`). One rule: every step reads
//! the rows it goes onto, one by one, each as a move onto a held row reads it (`read_client_row`); a step that stays on its row
//! reads nothing. What the step does not depend on: the row count, how the page was opened, and the calls before it.
//!
//! | step | rows read |
//! |---|---|
//! | Last | on the last row nothing, or on a list with the blank line that line twice and the last row; else the last row |
//! | Previous, Next, First | the row it goes onto; no such row: nothing |
//! | GoToKey(k), GoToRecord(k) | rows 1 to k, with the parts at every row; no such key: every row |
//! | FindFirstField, FindNextField, FindPreviousField | the rows it passes; a miss ends with one move onto the start row, or none when the search ended there |
//!
//! Measured by corpus LastOnLongListStepsAfterLast.al and LastOnLongListAfterLastMatrix.al (corpus PR 2406, merged, not pinned
//! yet), assumption `last-long-list-code`. A view shorter than the client's window keeps the older answers (`rows.rs`).
//! Entry points: `holds_whole_view`, `columns_to_walk`, `walk_columns`, `last_on_held_last_row`, `blank_line_read`,
//! `blank_line_columns`, `no_ask_above_held_view`, `way_back_on_held_view`, `sync_parts_on_scan_step`.

use super::state::PageState;
use super::*;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// The client holds the whole view, from its first row to its end, and that is at least one window of rows.
    pub(super) fn holds_whole_view(s: &PageState) -> bool {
        s.window.eof && s.window.from_start && s.window.holds_a_load()
    }

    /// The view is in the primary key, ascending, without marks, of a stored table.
    pub(super) fn plain_order(rec: &Rec) -> bool {
        let r = rec.borrow();
        r.key == 0 && r.adhoc.is_none() && r.ascending && r.field_descending == 0 && !r.marked_only && !r.temporary
    }

    /// The function columns a step onto a held row runs: those the `Last` of this page walked. A page without
    /// OnAfterGetCurrRecord reads nothing there and shows the value the walk noted (corpus LastOnLongListAfterLastMatrix.al
    /// `Shape_NoCurrFn_41Rows_View_LGk5` `s2Log` = `0:`).
    pub(super) fn walk_columns(&mut self, st: &St) -> Vec<usize> {
        if !self.declares(st, "onaftergetcurrrecord") {
            return Vec::new();
        }
        st.borrow()
            .last_walk
            .as_ref()
            .map_or_else(Vec::new, |w| w.columns.clone())
    }

    /// The function columns `Last` and the steps after it run themselves: every one but those the page runs after each of its row
    /// triggers, as a page with parts does (`fn_controls.rs`).
    pub(super) fn columns_to_walk(&mut self, st: &St) -> Vec<usize> {
        let by_trigger = self.fn_log_controls(st);
        let mut columns = self.expression_columns(st, true);
        columns.retain(|c| !by_trigger.contains(c));
        columns
    }

    /// The page is one the table above is measured on: a list page on its own with OnAfterGetRecord and OnAfterGetCurrRecord,
    /// in plain order, whose whole view the client holds.
    fn steps_on_held_view(&mut self, st: &St) -> bool {
        Self::holds_whole_view(&st.borrow())
            && st.borrow().host.is_none()
            && self.is_list_page(st)
            && self.tree_indentation(st).is_none()
            && Self::plain_order(&self.page_rec(st))
            && self.declares(st, "onaftergetrecord")
            && self.declares(st, "onaftergetcurrrecord")
    }

    /// `Last` with the cursor on the last row of a view the client holds whole; false: not that shape. A list with the blank line
    /// goes over it twice and back (`C0;C0;R20;R20;C20`, with a function column `F0;C0;F0;F0;C0;F0;R20;R20;F20;C20;F20`); with
    /// OnNewRecord or OnFindRecord such a list is not measured.
    pub(super) fn last_on_held_last_row(&mut self, st: &St) -> Result<bool, Signal> {
        if st.borrow().dirty || !self.steps_on_held_view(st) {
            return Ok(false);
        }
        let key = self.row_key(&self.page_rec(st))?;
        let last = st.borrow().window.len() - 1;
        let blank = st.borrow().new_line;
        if !Self::same_key(&st.borrow().window[last].key, &key)
            || (blank && (self.declares(st, "onnewrecord") || self.declares(st, "onfindrecord")))
        {
            return Ok(false);
        }
        assume(Assumption::LastLongListCode);
        if blank {
            let before = self.xrec_before_move(st);
            self.blank_line_visit(st)?;
            self.blank_line_visit(st)?;
            self.read_client_row_from(st, last, false, before)?;
        }
        Ok(true)
    }

    /// What the client does when the walk of an editable list reaches the blank line: `blank_line_visit`, then the last row is
    /// read again (`...;R41;F0;C0;F0;R41;R41;F41;C41;F41`, corpus LastOnLongListStepsAfterLast.al). A page without
    /// OnAfterGetCurrRecord runs the columns once and reads nothing more (`R20;{R,F}21..<n>;F0`).
    pub(super) fn blank_line_read(&mut self, st: &St) -> Result<(), Signal> {
        self.blank_line_visit(st)?;
        if self.declares(st, "onaftergetcurrrecord") {
            self.populate_current_pair_first(st)?;
        }
        Ok(())
    }

    /// The client passes the blank line of an editable list without staying on it: the function columns on the empty record,
    /// OnAfterGetCurrRecord on it, the columns again (`F0;C0;F0`); no OnAfterGetRecord. Rec is then the last row held, or, on a
    /// page without OnAfterGetCurrRecord, the record it was.
    fn blank_line_visit(&mut self, st: &St) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let table = rec.borrow().table as usize;
        let last = st.borrow().window.last().map(|w| w.stored.clone());
        let held = rec.borrow().fields.clone();
        rec.borrow_mut().fields = self.initial_fields(table);
        let columns = self.expression_columns(st, true);
        self.run_row_exprs(st, &columns);
        if !self.declares(st, "onaftergetcurrrecord") {
            rec.borrow_mut().fields = held;
            return Ok(());
        }
        let ran = self.page_trigger(st, "onaftergetcurrrecord", vec![]);
        let columns = self.columns_to_walk(st);
        self.run_row_exprs(st, &columns);
        rec.borrow_mut().fields = last.map_or(held, Into::into);
        ran.map(|_| ())
    }

    /// The function columns that run around OnAfterGetCurrRecord when the cursor goes onto the blank line of a list whose
    /// `Last` walked them (`F0;C0;F0`, corpus LastOnLongListStepsAfterLast.al `E_Next`); none on any other page.
    pub(in crate::pages) fn blank_line_columns(&mut self, st: &St) -> Vec<usize> {
        if st.borrow().last_walk.is_none() || !self.steps_on_held_view(st) {
            return Vec::new();
        }
        assume(Assumption::LastLongListCode);
        self.expression_columns(st, true)
    }

    /// Previous on the first row of a held view on a page with OnFindRecord answers No and asks the page nothing (corpus
    /// LastOnLongListStepsAfterLast.al `Find_<n>Rows_View_FindPrev`: no `N(-1)` after `C1`).
    pub(super) fn no_ask_above_held_view(&mut self, st: &St) -> bool {
        let quiet = self.declares(st, "onfindrecord") && self.steps_on_held_view(st);
        if quiet {
            assume(Assumption::LastLongListCode);
        }
        quiet
    }

    /// The way back of a FindFirstField, FindNextField or FindPreviousField that found no row, onto the row with key `origin`:
    /// one move onto it, or none when the search ended there. The parts do not read again. False: not that shape.
    pub(super) fn way_back_on_held_view(&mut self, st: &St, origin: &[Value]) -> Result<bool, Signal> {
        if !self.steps_on_held_view(st) {
            return Ok(false);
        }
        let Some(at) = st.borrow().window.iter().position(|w| Self::same_key(&w.key, origin)) else {
            return Ok(false);
        };
        assume(Assumption::LastLongListCode);
        let on_row = st.borrow().cursor == Cursor::Row && !st.borrow().draft;
        if on_row && Self::same_key(&self.row_key(&self.page_rec(st))?, origin) {
            return Ok(true);
        }
        let before = self.xrec_before_move(st);
        {
            let mut s = st.borrow_mut();
            s.draft = false;
            s.cursor = Cursor::Row;
        }
        self.read_client_row_from(st, at, false, before)?;
        Ok(true)
    }

    /// The parts of a host read at every row a GoToKey or GoToRecord passes (`R1;R1;C1;P1;Q1;R2;...`); at the row it finds
    /// (`found`) the move itself makes them read.
    pub(super) fn sync_parts_on_scan_step(&mut self, st: &St, found: bool) -> Result<(), Signal> {
        if found || st.borrow().parts.is_empty() || !self.steps_on_held_view(st) {
            return Ok(());
        }
        assume(Assumption::LastLongListCode);
        self.sync_parts(st)
    }
}
