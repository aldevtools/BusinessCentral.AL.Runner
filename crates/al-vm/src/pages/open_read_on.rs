//! The view read of a list whose repeater has a control whose Editable or Enabled property is an expression, or whose StyleExpr
//! names a Text variable: the client reads past its window of 20 rows (corpus PR 2147, testpage/RowEditableAfterGetCurrRecord.al,
//! codeunit 69899 "TP RE Agcr Tests"; corpus PR 2180, testpage/EditableExpressionReadOn.al, codeunit 69853 "TP RN Tests";
//! assumption `list-open-reads-on-editable-expression` until a corpus bump pins them).
//!
//! What BC does, on 27.5, 28.5 and 29.0 alike (`R<code>` is OnAfterGetRecord, `C<code>` OnAfterGetCurrRecord):
//! - a flat list reads the window and the row it opens on, then the last row of the window again and up to 20 rows after it;
//!   with OnAfterGetCurrRecord it then reads the row it opens on twice more and runs that trigger (2147 OpenByTest
//!   `...;RO7;RH1;RO7;RC7;...;RC10;RH1;RH1;CH1;`, 30 rows; Open60Rows `...;RH14;RH1;RH1;CH1;`, the block stops at row 40), without
//!   it the open ends with the rows read on (OpenNoAgcrFlat). A view of exactly one window reads no row past it (2180
//!   Flat20_OpenLastFirst `open` `...;RO7;RH1;RH1;CH1;`) and Last moves over the rows held (`last` `RO7;RO7;CO7;`);
//! - a tree reads the window and the row it opens on (twice, then OnAfterGetCurrRecord, when it declares it), then the last row
//!   of the window again and every row after it (2147 AgcrTreeTemp_WalkLog `...;RO7;RH1;RH1;CH1;RO7;RC7;...;RC10;`,
//!   OpenTree60Rows reads all 60 rows), with TreeInitialState ExpandAll and CollapseAll alike; 20 rows read no more (2180
//!   Tree20_OpenLastFirst);
//! - after a flat read that stopped after one block, a move onto a row held reads it twice and runs OnAfterGetCurrRecord, and
//!   Next onto the last row held reads it again and up to 20 rows after it first (2180 Flat60_NextFrom36To45 `walk`
//!   `Yes|H14|RH14;RO14;...;RC20;RH14;RH14;CH14;`), without OnAfterGetCurrRecord after a read of the row it stands on
//!   (FlatNoAgcr60_NextFrom36To45 `walk`); GoToKey, GoToRecord, FindFirstField and FindNextField are First and then Next until
//!   the row, FindPreviousField Previous (Flat60_GoToKey, Flat60_GoToRecord, Flat60_FindFirstField, Flat60_FindNextPrevious);
//!   a GoToKey past the end reads the rest of the view on its walk, and Last then moves over the rows held
//!   (Flat60_GoToKeyBack); SetValue and the reads of properties run no trigger (Flat60_SetValuePastTheBlock,
//!   Flat60_PropertyReads);
//!   Last: `last_after_one_block_read_on`; a read on from a later block into more rows is not measured and keeps main's
//!   move (`leaves_a_later_block_to_main`);
//! - TestPage.Filter.SetFilter reads the new view as the open does (2180 Flat60_Filter, Flat30_Filter `filter`).
//!
//! What decides the read on is a repeater control whose Editable or Enabled is an expression: of a page variable, of a field of
//! Rec, or Enabled only (2180 RecExpr30, EnabledOnly30, VarNotRow30); or whose StyleExpr names a Text variable (StyleExpr30).
//! The page without one reads the window and the row it opens on only (2147 OpenBarePlain, OpenBareList), and so does an
//! expression on a field outside the repeater, a Visible expression or Editable = false (2180 Outside30, VisibleExpr30,
//! EditableLiteral30). A StyleExpr of another kind keeps main's read, and so does a tree in any shape but the one 2147
//! measured (`opens_reading_on`). Measured on flat lists to make no difference: a Worksheet or a List, a stored or a temporary
//! table, OpenEdit, OpenView or a page TestPage.Trap caught, a range of the primary key, a descending view, another key,
//! OnOpenPage, OnAfterGetCurrRecord,
//! InsertAllowed. Every other view, a page with OnFindRecord or OnNextRecord, a part, a modal or lookup page, and an open after
//! other calls keep main's read. Entry points: `open_reads_on_flat` (by `populate_window_in_view`), `open_reads_on_tree` (by
//! `page_first_row_from`), `last_after_one_block_read_on` and `next_onto_the_last_row_held` (by `move_in_client_rows`).

use super::pinned_shape::TestCall;
use super::state::OpenReadOn;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

impl Session {
    /// Whether the page is reading its view as the measured pages do, and its repeater has a control whose property makes the
    /// client read on (module comment). A flat list: its open before any other call, or `TestPage.Filter.SetFilter` after reads
    /// of field values only (corpus PR 2180 Flat60_Filter, Flat30_Filter `filter`), in the views of the module comment, with an
    /// Editable or Enabled expression or a StyleExpr naming a Text variable. A tree only as corpus PR 2147 measured it: opened
    /// by the test, in its primary key, ascending, filtered by its cut only, with an Editable expression over the page's
    /// variables (corpus PR 2180 measured the other facts on flat lists only).
    fn opens_reading_on(&mut self, st: &St) -> Result<bool, Signal> {
        let flat = self.tree_indentation(st).is_none();
        let opening = {
            let s = st.borrow();
            let reads_its_view = (s.open_read && s.test_calls.is_empty() && (flat || s.opened_by_test))
                || (flat
                    && s.filter_read
                    && s.test_calls.iter().all(|c| {
                        matches!(
                            c,
                            TestCall::Read
                                | TestCall::Page(PageMethod::Filter)
                                | TestCall::Other(PageMethod::SetFilter)
                        )
                    }));
            reads_its_view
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
        // The view of a flat list: in any key, either order, filtered in group 0 on a field of the primary key or not at all
        // (corpus PR 2180 ViewedRange, ViewedDescending, ViewedRankKey `open`, Flat60_Filter `filter`); the cut of a tree is its
        // own.
        let view = {
            let rec = self.page_rec(st);
            let pk = self.table(&rec)?.keys[0].clone();
            let r = rec.borrow();
            r.adhoc.is_none()
                && r.field_descending == 0
                && !r.marked_only
                && (flat || (r.key == 0 && r.ascending))
                && r.filters
                    .iter()
                    .all(|f| f.group == super::open::TREE_GROUP || (flat && f.group == 0 && pk.contains(&f.field)))
        };
        let controls = page_of(&self.engine(), st).controls.len();
        let expression = (0..controls).any(|i| {
            if !self.in_repeater(st, i) {
                return false;
            }
            if !flat {
                let editable = matches!(page_of(&self.engine(), st).controls[i].prop("editable"), Some(p) if !matches!(p, ir::PropVal::Lit(_)));
                return editable && self.prop_global_slots(st, i, "editable").is_some_and(|slots| !slots.is_empty());
            }
            let engine = self.engine();
            let control = &page_of(&engine, st).controls[i];
            // A StyleExpr is kept as the text of its expression; the one measured names a Text variable of the page (corpus PR
            // 2180 StyleExpr30_OpenLastFirst `open`). A Visible expression or a literal Editable does not read on
            // (VisibleExpr30_OpenLastFirst, EditableLiteral30_OpenLastFirst `open`).
            let style_var = matches!(control.prop("styleexpr"), Some(ir::PropVal::Lit(t))
                if matches!(
                    super::code_inserted_coded::global_type(&engine.program.objects[object].globals, t),
                    Some(RtType::Text(_))
                ));
            style_var
                || ["editable", "enabled"]
                    .iter()
                    .any(|name| matches!(control.prop(name), Some(p) if !matches!(p, ir::PropVal::Lit(_))))
        });
        Ok(view && expression)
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
        assume(Assumption::ListOpenReadsOnEditableExpression);
        if self.view_ends_with_the_window(st)? {
            return Ok(());
        }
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
        assume(Assumption::ListOpenReadsOnEditableExpression);
        if view.len() == Self::WINDOW {
            Self::knows_the_end_of_the_view(st);
            return Ok(());
        }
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
        if window.len() != Self::WINDOW {
            return unsupported(
                "the open of a tree whose repeater has a control with an Editable expression, with rows its open did not read in order (not pinned)",
            );
        }
        st.borrow_mut().window = window;
        let opened_on = rec.borrow().fields.clone();
        let xrec = self.page_xrec_fields(st);
        let agcr_noted = st.borrow().agcr_prop_row.clone();
        if !self.read_tree_rows_whole(st, |this| this.read_on_from_the_last_row_held(st, None).map(|_| ()))? {
            return unsupported("the open of a tree that holds no cut of its rows (not pinned)");
        }
        rec.borrow_mut().fields = opened_on;
        self.set_xrec_fields(st, xrec);
        st.borrow_mut().agcr_prop_row = agcr_noted;
        st.borrow_mut().open_read_on = OpenReadOn::ToTheEnd;
        Ok(())
    }

    /// A view of exactly one window: the open reads no row past it and knows the end of the view, so Last is a move over the
    /// rows held (corpus PR 2180 Flat20_OpenLastFirst, FlatNoAgcr20_OpenLastFirst `open`, `last`).
    fn view_ends_with_the_window(&mut self, st: &St) -> Result<bool, Signal> {
        if self.view_goes_on_past_the_rows_held(st)? {
            return Ok(false);
        }
        Self::knows_the_end_of_the_view(st);
        Ok(true)
    }

    /// Whether the view has a row after the last row the client holds (read with a copy of Rec: no trigger runs).
    fn view_goes_on_past_the_rows_held(&mut self, st: &St) -> Result<bool, Signal> {
        let probe = Rc::new(RefCell::new(self.page_rec(st).borrow().clone()));
        let Some(last) = st.borrow().window.last().map(|w| w.stored.clone()) else {
            return Ok(false);
        };
        probe.borrow_mut().fields = last.into();
        Ok(self.neighbor_row(&probe, 1)?.is_some())
    }

    /// Whether a move would read on from a later block than the open's (the client holds more than rows 1 to 40) into more rows:
    /// the cells read on from row 40 (corpus PR 2180 Flat60_NextFrom36To45, Flat60_FirstLastAround; PR 2147 Open102Rows) and,
    /// past a later block, only to a view that ends there. Main runs that move (the neighbor test
    /// Flat80_LastPastTheSecondBlock), so it is left to main's path: the read on is forgotten and the caller takes the move
    /// main takes on a list that holds more than its first block (`window_past_first_block_unpinned`).
    pub(super) fn leaves_a_later_block_to_main(&mut self, st: &St) -> Result<bool, Signal> {
        if st.borrow().open_read_on != OpenReadOn::OneBlock
            || st.borrow().window.len() <= 2 * Self::WINDOW
            || !self.view_goes_on_past_the_rows_held(st)?
        {
            return Ok(false);
        }
        st.borrow_mut().open_read_on = OpenReadOn::No;
        Ok(true)
    }

    /// The client holds the whole view from the row it opened on: no later move reads past the rows held.
    fn knows_the_end_of_the_view(st: &St) {
        let mut s = st.borrow_mut();
        s.window_eof = true;
        s.window_whole = true;
        s.open_read_on = OpenReadOn::ToTheEnd;
    }

    /// Whether `Last` reads past the rows the client holds (`last_past_the_window`): on a full window, but not on the rows of a
    /// list whose open read its whole view.
    pub(super) fn last_reads_past_the_rows_held(&self, st: &St, whole_find_view: bool) -> bool {
        let s = st.borrow();
        s.open_read_on != OpenReadOn::ToTheEnd && s.window.len() == Self::WINDOW && !whole_find_view
    }

    /// `Last` after an open that read one block past the window: the last row held again and every row after it (Open60Rows,
    /// Open102Rows `last log`; corpus PR 2180 Flat60_FirstLastAround `last`); without OnAfterGetCurrRecord the row the cursor
    /// stands on is read first, and the move ends with the read (FlatNoAgcr60_LastFirst `last` `RH1;RH14;...;RC20;`). The last
    /// row is then read once more and OnAfterGetCurrRecord runs (`RC20;CC20;`); `None` when Last then moves over the rows held
    /// as on any list: when the read found no new row (Flat40_OpenLastFirst `last` `RH14;RH14;RH14;CH14;`), or with the
    /// new-row line, which Last passes on the way (FlatInsert60_LastFirst `last` `...;RC20;C;RC20;RC20;CC20;`).
    pub(super) fn last_after_one_block_read_on(&mut self, st: &St) -> Result<Option<bool>, Signal> {
        assume(Assumption::ListOpenReadsOnEditableExpression);
        let agcr = self.declares(st, "onaftergetcurrrecord");
        if !agcr {
            self.populate_current(st)?;
        }
        let rec = self.page_rec(st);
        let on = rec.borrow().fields.clone();
        let xrec = self.page_xrec_fields(st);
        let before = self.xrec_before_move(st);
        let (new_rows, _) = self.read_on_from_the_last_row_held(st, None)?;
        if new_rows == 0 || st.borrow().new_line {
            rec.borrow_mut().fields = on;
            self.set_xrec_fields(st, xrec);
            return Ok(None);
        }
        if !agcr {
            return Ok(Some(true));
        }
        self.populate_current(st)?;
        if self.still_reads_once_more(st) {
            self.populate_current(st)?;
        }
        self.current_record_trigger(st, before)?;
        Ok(Some(true))
    }

    /// `Next` onto the last row the client holds after an open that read one block past the window: the client reads that row
    /// again and up to 20 rows after it, then moves onto the row as onto any row it holds (corpus PR 2180
    /// Flat60_NextFrom36To45 `walk` `Yes|H14|RH14;RO14;...;RC20;RH14;RH14;CH14;`); without OnAfterGetCurrRecord the row the
    /// cursor stands on is read first, as Last does (FlatNoAgcr60_NextFrom36To45 `walk` `Yes|H14|RC13;RH14;RO14;...;RC20;`).
    /// Nothing in any other state.
    pub(super) fn next_onto_the_last_row_held(&mut self, st: &St) -> Result<(), Signal> {
        if st.borrow().open_read_on != OpenReadOn::OneBlock {
            return Ok(());
        }
        assume(Assumption::ListOpenReadsOnEditableExpression);
        if !self.declares(st, "onaftergetcurrrecord") {
            self.populate_current(st)?;
        }
        let rec = self.page_rec(st);
        let on = rec.borrow().fields.clone();
        let xrec = self.page_xrec_fields(st);
        self.read_on_from_the_last_row_held(st, Some(Self::WINDOW))?;
        rec.borrow_mut().fields = on;
        self.set_xrec_fields(st, xrec);
        Ok(())
    }
}
