//! The open of a list whose repeater has a control with an Editable expression over the page's variables: the client reads
//! past its window of 20 rows (corpus PR 2147, testpage/RowEditableAfterGetCurrRecord.al, codeunit 69899 "TP RE Agcr Tests";
//! assumption `list-open-reads-on-editable-expression` until a corpus bump pins it).
//!
//! What BC does, on 27.5, 28.5 and 29.0 alike (the `open log`, `last log` and `first log` cells of the `_OpenLog_` and
//! `_WalkLog_` tests; `R<code>` is OnAfterGetRecord, `C<code>` OnAfterGetCurrRecord):
//! - a flat list reads the window and the row it opens on, then the last row of the window again and up to 20 rows after it;
//!   with OnAfterGetCurrRecord it then reads the row it opens on twice more and runs that trigger (OpenByTest
//!   `...;RO7;RH1;RO7;RC7;...;RC10;RH1;RH1;CH1;`, 30 rows; Open60Rows `...;RH14;RH1;RH1;CH1;`, the block stops at row 40), without
//!   it the open ends with the rows read on (OpenNoAgcrFlat);
//! - a tree reads the window and the row it opens on (twice, then OnAfterGetCurrRecord, when it declares it), then the last row
//!   of the window again and every row after it (AgcrTreeTemp_WalkLog `...;RO7;RH1;RH1;CH1;RO7;RC7;...;RC10;`, OpenTree60Rows
//!   reads all 60 rows), with TreeInitialState ExpandAll and CollapseAll alike;
//! - Last after a flat open that stopped after one block reads the last row it holds again and every row after it, then the
//!   last row once more and OnAfterGetCurrRecord (Open60Rows, Open102Rows `last log`); the moves over the rows held read the
//!   row they land on twice and run OnAfterGetCurrRecord (`next log`, `walkH2 log`, `last log`, `first log`).
//!
//! What decides the read on is the Editable expression: the same page without it reads the window and the row it opens on
//! only (OpenBarePlain, OpenBareList). Measured: a Worksheet and a List opened by TestPage.OpenEdit or OpenView, over a stored
//! or a temporary table, in its primary key, ascending, without a filter, opened on the first row of the view, with
//! OnAfterGetRecord, with and without OnAfterGetCurrRecord and OnOpenPage, InsertAllowed on or off; 30, 60 and 102 rows. A
//! view of exactly one window, and every other call than Last and Close (and reads of the controls) after an open that
//! stopped after one block, are not measured: refused. Entry points: `open_reads_on_flat` (by `populate_window_in_view`),
//! `open_reads_on_tree` (by `page_first_row_from`), `last_after_one_block_read_on` (by `last_past_the_window`),
//! `refuse_after_one_block_read_on`, `refuse_control_after_one_block_read_on`.

use super::state::OpenReadOn;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

impl Session {
    /// Whether the page is opening as the measured pages do and its repeater has a control whose Editable expression reads the
    /// page's variables (module comment). The cut of a tree is the only filter allowed.
    fn opens_reading_on(&mut self, st: &St) -> Result<bool, Signal> {
        let opening = {
            let s = st.borrow();
            s.open_read
                && s.opened_by_test
                && s.test_calls.is_empty()
                && matches!(s.mode, PageMode::Edit | PageMode::View)
                && !s.modal
                && !s.lookup
                && s.host.is_none()
                && s.parts.is_empty()
                && !s.open_reads_above
        };
        let object = st.borrow().object as usize;
        let list_type = matches!(
            self.engine.object_facts[object].page_type,
            Some(al_ir::PageType::Worksheet | al_ir::PageType::List)
        );
        if !opening
            || !list_type
            || !self.has_source(st)
            || !self.declares(st, "onaftergetrecord")
            || self.declares(st, "onfindrecord")
            || self.declares(st, "onnextrecord")
        {
            return Ok(false);
        }
        let view = {
            let rec = self.page_rec(st);
            let r = rec.borrow();
            r.key == 0
                && r.adhoc.is_none()
                && r.ascending
                && r.field_descending == 0
                && !r.marked_only
                && r.filters.iter().all(|f| f.group == super::open::TREE_GROUP)
        };
        let controls = page_of(&self.engine(), st).controls.len();
        let editable_expression = (0..controls).any(|i| {
            let expression = matches!(page_of(&self.engine(), st).controls[i].prop("editable"), Some(p) if !matches!(p, ir::PropVal::Lit(_)));
            expression
                && self.in_repeater(st, i)
                && self.prop_global_slots(st, i, "editable").is_some_and(|slots| !slots.is_empty())
        });
        Ok(view && editable_expression)
    }

    /// The read on of a flat list's open, after the window and the read of the row it opens on (module comment): the last row of
    /// the window again and up to 20 rows after it, then, with OnAfterGetCurrRecord, the row it opens on once more (the read
    /// that follows and OnAfterGetCurrRecord are the open's own).
    pub(super) fn open_reads_on_flat(&mut self, st: &St) -> Result<(), Signal> {
        if st.borrow().window.len() != Self::WINDOW
            || self.tree_indentation(st).is_some()
            || !self.opens_reading_on(st)?
        {
            return Ok(());
        }
        self.refuse_a_view_of_one_window(st)?;
        assume(Assumption::ListOpenReadsOnEditableExpression);
        let rec = self.page_rec(st);
        let opened_on = rec.borrow().fields.clone();
        let xrec = self.page_xrec_fields(st);
        let (_, ended) = self.read_on_from_the_last_row_held(st, Some(Self::WINDOW))?;
        rec.borrow_mut().fields = opened_on;
        self.set_xrec_fields(st, xrec);
        st.borrow_mut().open_read_on = if ended {
            OpenReadOn::ToTheEnd
        } else {
            OpenReadOn::OneBlock
        };
        if self.declares(st, "onaftergetcurrrecord") {
            self.page_trigger(st, "onaftergetrecord", vec![])?;
        }
        Ok(())
    }

    /// The read on of a tree's open, after its OnAfterGetCurrRecord (module comment): the last row of the window again and every
    /// row after it, the rows its cut hides too. The client's rows then split into the ones the tree shows and the ones it hides.
    pub(in crate::pages) fn open_reads_on_tree(&mut self, st: &St) -> Result<(), Signal> {
        let held = st.borrow().window.len() + st.borrow().tree_hidden.len();
        if held != Self::WINDOW
            || st.borrow().window_eof
            || self.tree_indentation(st).is_none()
            || !self.tree_expand_all_with_row_triggers(st)
            || !self.opens_reading_on(st)?
        {
            return Ok(());
        }
        let Some(level) = self.tree_level_field(st)? else {
            return Ok(());
        };
        let rec = self.page_rec(st);
        // The rows the open read, in the order of the view (the tree's cut left out).
        let view: Vec<Vec<Value>> = self.tree_rows(&rec, level)?.into_iter().map(|(k, _)| k).collect();
        let mut read = {
            let mut s = st.borrow_mut();
            let mut read = std::mem::take(&mut s.window);
            read.append(&mut s.tree_hidden);
            read
        };
        let mut window = Vec::with_capacity(view.len());
        for key in view.iter().take(Self::WINDOW) {
            if let Some(i) = read.iter().position(|w| Self::same_key(&w.key, key)) {
                window.push(read.remove(i));
            }
        }
        if window.len() != Self::WINDOW || view.len() == Self::WINDOW {
            return unsupported(
                "the open of a tree whose repeater has a control with an Editable expression, over a view of exactly one window or with rows its open did not read in order (not pinned)",
            );
        }
        assume(Assumption::ListOpenReadsOnEditableExpression);
        st.borrow_mut().window = window;
        let opened_on = rec.borrow().fields.clone();
        let xrec = self.page_xrec_fields(st);
        if !self.read_tree_rows_whole(st, |this| this.read_on_from_the_last_row_held(st, None).map(|_| ()))? {
            return unsupported("the open of a tree that holds no cut of its rows (not pinned)");
        }
        rec.borrow_mut().fields = opened_on;
        self.set_xrec_fields(st, xrec);
        st.borrow_mut().open_read_on = OpenReadOn::ToTheEnd;
        Ok(())
    }

    /// A view of exactly one window: what the read on asks then is not measured.
    fn refuse_a_view_of_one_window(&mut self, st: &St) -> Result<(), Signal> {
        let probe = Rc::new(RefCell::new(self.page_rec(st).borrow().clone()));
        let Some(last) = st.borrow().window.last().map(|w| w.stored.clone()) else {
            return Ok(());
        };
        probe.borrow_mut().fields = last.into();
        if self.neighbor_row(&probe, 1)?.is_none() {
            return unsupported(
                "the open of a list whose repeater has a control with an Editable expression, over a view of exactly one window (the read on is not pinned)",
            );
        }
        Ok(())
    }

    /// Whether `Last` reads past the rows the client holds (`last_past_the_window`): on a full window, but not on the rows of a
    /// tree whose open read its whole view, and after an open that read one block past the window.
    pub(super) fn last_reads_past_the_rows_held(&self, st: &St, whole_find_view: bool) -> bool {
        let s = st.borrow();
        match s.open_read_on {
            OpenReadOn::OneBlock => true,
            OpenReadOn::ToTheEnd => false,
            OpenReadOn::No => s.window.len() == Self::WINDOW && !whole_find_view,
        }
    }

    /// `Last` after an open that read one block past the window: the last row held again and every row after it (Open60Rows,
    /// Open102Rows `last log`). The caller reads the last row once more and runs OnAfterGetCurrRecord. With the blank line of an
    /// insert-allowed list opened for edit it is not measured.
    pub(super) fn last_after_one_block_read_on(&mut self, st: &St) -> Result<(), Signal> {
        if st.borrow().new_line {
            return unsupported(
                "Last on a list with the new-row line after its open read one block past the window (not pinned)",
            );
        }
        assume(Assumption::ListOpenReadsOnEditableExpression);
        self.read_on_from_the_last_row_held(st, None)?;
        st.borrow_mut().open_read_on = OpenReadOn::ToTheEnd;
        Ok(())
    }

    /// After an open that read one block past the window only Last and Close are measured (Open60Rows, Open102Rows).
    pub(super) fn refuse_after_one_block_read_on(&self, st: &St, m: PageMethod) -> Result<(), Signal> {
        if st.borrow().open_read_on == OpenReadOn::OneBlock && !matches!(m, PageMethod::Last | PageMethod::Close) {
            return unsupported(format!(
                "TestPage.{m} after the open of a list read one block past the window and stopped before the end of its view (only Last and Close are pinned)"
            ));
        }
        Ok(())
    }

    /// A control call in that state: reads of a field's value are measured (`open log`), Editable and Enabled read the same row.
    pub(super) fn refuse_control_after_one_block_read_on(
        &self,
        c: &ControlRef,
        m: PageMethod,
        no_args: bool,
    ) -> Result<(), Signal> {
        let read = no_args && matches!(m, PageMethod::Value | PageMethod::Editable | PageMethod::Enabled);
        if c.page.borrow().open_read_on == OpenReadOn::OneBlock && !read {
            return unsupported(format!(
                "{m} of a control after the open of a list read one block past the window and stopped before the end of its view (only reads of a field are pinned)"
            ));
        }
        Ok(())
    }
}
