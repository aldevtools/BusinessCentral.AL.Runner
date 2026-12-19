//! The open of a list whose first window of 20 rows is full and that has a column whose source is a function (assumption
//! `long-list-open-columns`; corpus PR 2357, LastOnLongListFnColumnCounts.al and LastOnLongListFnColumn.al, `open` of each cell).
//!
//! The client runs each function column, of the page or of a page extension, right after the OnAfterGetRecord of each of rows 1
//! to 20, reads row 1 again without a column, then reads it once more with the column and runs the column once more after
//! OnAfterGetCurrRecord: `R1;F1;...;R20;F20;R1;R1;F1;C1;F1`. A find page reads the same around its OnNextRecord and OnFindRecord
//! (`...;R20;F20;R1;N(-1)=0;F(=)=Yes;R1;F1;C1;F1`). Without OnAfterGetCurrRecord the open ends `R20;F20;R1`. A shape the cells do
//! not have keeps main's open (`row_expr_controls`: the own columns of a list opened for view, run after each row only).
//!
//! Entry points: `open_row_columns` (the columns the open's loop runs per row), `run_open_tail_columns` (the two runs after
//! the row's last reads).

use super::*;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// The columns `populate_window_in_view` runs after each row it reads: the pinned long open's (`long_open_columns`), else
    /// main's (`row_expr_controls`). Sets `open_tail_columns` for the runs after the current row's reads.
    pub(super) fn open_row_columns(&mut self, st: &St, opening: bool) -> Result<Option<Rc<Vec<usize>>>, Signal> {
        st.borrow_mut().open_tail_columns.clear();
        let Some(columns) = self.long_open_columns(st, opening)? else {
            return Ok(self.row_expr_controls(st));
        };
        assume(Assumption::LongListOpenColumns);
        if self.declares(st, "onaftergetcurrrecord") {
            st.borrow_mut().open_tail_columns = columns.clone();
        }
        Ok(Some(Rc::new(columns)))
    }

    /// Runs the open's columns for the row Rec stands on: after its last OnAfterGetRecord (`last`: false) and after its
    /// OnAfterGetCurrRecord (`last`: true, the end of the open's runs).
    pub(super) fn run_open_tail_columns(&mut self, st: &St, last: bool) -> Result<(), Signal> {
        let columns = if last {
            std::mem::take(&mut st.borrow_mut().open_tail_columns)
        } else {
            st.borrow().open_tail_columns.clone()
        };
        self.note_current_row_exprs(st, &columns)
    }

    /// The function columns of the pinned long open (module comment), else `None`. Each fact is one the cells have:
    /// - the page: List, not a tree, no part and not one, the primary key ascending, not temporary, OnAfterGetRecord, no control
    ///   with StyleExpr (that open reads two windows), no OnNewRecord on a page with the blank line;
    /// - the rows: a full window and rows after it (`view_row_count` of 20 or more), the list opened on the first row of its view;
    /// - the triggers and the way it opened: with OnAfterGetCurrRecord opened for view, for edit (the blank line) or as a lookup
    ///   variable, without OnFindRecord and OnNextRecord; with both of them only opened for view; without OnAfterGetCurrRecord
    ///   only opened for edit, with the blank line, without them;
    /// - the extension columns: the shapes of `extension_columns_measured`; every other mix keeps main's open.
    fn long_open_columns(&mut self, st: &St, opening: bool) -> Result<Option<Vec<usize>>, Signal> {
        let (own_page, new_line) = {
            let s = st.borrow();
            (s.host.is_none() && s.parts.is_empty(), s.new_line)
        };
        let (agr, agcr) = (
            self.declares(st, "onaftergetrecord"),
            self.declares(st, "onaftergetcurrrecord"),
        );
        let (find, next) = (self.declares(st, "onfindrecord"), self.declares(st, "onnextrecord"));
        // The way the page was opened (OpenView, OpenEdit, a lookup variable, RunModal, Page.Run) does not decide the reads.
        let triggers_ok = match (agcr, find && next, !find && !next) {
            (true, false, true) | (true, true, false) => true,
            (false, false, true) => new_line,
            _ => false,
        };
        let rec = self.page_rec(st);
        if !(opening
            && own_page
            && triggers_ok
            && agr
            && self.is_list_page(st)
            && self.has_source(st)
            && self.tree_indentation(st).is_none()
            && Self::plain_order(&rec)
            && !st.borrow().open_reads_above
            && !(new_line && self.declares(st, "onnewrecord"))
            && !self.page_has_control_property(st, "styleexpr"))
        {
            return Ok(None);
        }
        let columns = self.expression_columns(st, true);
        // A page whose only columns are hidden runs none (the cells: Only_OpenView_*); a page with no column at all has no long open.
        if (columns.is_empty() && self.expression_columns(st, false).is_empty())
            || !self.extension_columns_measured(st, &columns)
            || (self.view_row_count(st)? as usize) < Self::WINDOW
        {
            return Ok(None);
        }
        Ok(Some(columns))
    }
}
