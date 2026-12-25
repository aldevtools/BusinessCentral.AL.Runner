//! A List opened with OpenEdit on an empty view, on its untouched new-row line, whose header control sets a filter and calls
//! `CurrPage.Update` (al-runner issue 11888): the page reads the rows of the new view as when it opens, then shows its new-row
//! line once. After `CurrPage.SaveRecord` or `CurrPage.Update(true)` it leaves the line and stays on the first row. An action
//! on that line reads the blank Rec before its trigger, and after it the first row, the rows as when the page opens and the
//! line once.
//!
//! Pinned by the QV_Edit_* tests of codeunit 78862 (pages/list-order/AiListOrderTests.al:1885-2180, pages in
//! QvUpdateEmptyValidate.al:27-416). The new view without rows and the action are assumption `list-header-filter-new-line`
//! (corpus pull request 2830). Entry points: `filter_refresh_from_new_line` (by `refresh_after_validate_filter`),
//! `filter_line_before_action`, `filter_line_after_action` (by `actions.rs`).

use super::refresh_new_line::MoreCalls;
use super::*;
use crate::pages::state::{CurrPageSave, ValidateStart};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};

/// The new-row line a header control's filter left the page on (`PageState::filter_line`).
#[derive(Clone, Debug)]
pub struct FilterLine {
    /// Whether the page read rows of the view when it came to the line.
    rows: bool,
    /// The page when the trigger of an action on the line began.
    at_action: Option<ActionStart>,
}

#[derive(Clone, Debug)]
struct ActionStart {
    /// The primary keys of the view's rows.
    keys: Vec<Vec<Value>>,
    /// Rec's fields and filters.
    fields: Vec<Value>,
    filters: Vec<FieldFilter>,
}

impl Session {
    /// The refresh of the measured pages; `false` for every other page, state or call, which keeps its refresh.
    /// - the page: a List with DelayedInsert, without AutoSplitKey (corpus:"LT Y50 NL Tests", with AutoSplitKey, leaves the
    ///   line), over a database table, opened by the test with OpenEdit, no part, no OnFindRecord or OnNextRecord;
    /// - the row triggers it declares (OnAfterGetCurrRecord, OnAfterGetRecord, OnNewRecord): one of the four pinned sets;
    /// - the test's calls since the open: value reads and the running SetValue of a page variable's control, and at most one
    ///   DeleteAll of another table between two of them (`Log.Clear()` in the cells);
    /// - that OnValidate changed the filters, each a single value on a field outside the primary key, moved Rec by no record
    ///   call, assigned no field of Rec and wrote nothing to the store but Inserts into other tables;
    /// - its calls: `Update(false)` alone; or, on the pinned page (OnAfterGetRecord and OnNewRecord), SaveRecord then
    ///   `Update(false)`, or `Update(true)` alone, to a view with rows.
    pub(super) fn filter_refresh_from_new_line(
        &mut self,
        st: &St,
        start: &ValidateStart,
        without_curr: bool,
    ) -> Result<bool, Signal> {
        use CurrPageSave::{SaveRecord, Update};
        let on_line = {
            let s = st.borrow();
            s.open
                && s.test_open_edit()
                && s.cursor == Cursor::NewLine
                && s.placeholder_line
                && s.new_line
                && !s.dirty
                && s.window.is_empty()
                && s.parts.is_empty()
                && s.hidden_parts.is_empty()
        };
        let Some(ran) = start.ran.as_ref().filter(|_| on_line && !without_curr) else {
            return Ok(false);
        };
        let object = st.borrow().object as usize;
        let page_ok = self.engine().object_facts[object].page_type == Some(al_ir::PageType::List)
            && self.has_source(st)
            && self.page_property_true(st, "DelayedInsert")
            && !self.page_property_true(st, "AutoSplitKey");
        let [curr, get, new, find, next] = [
            "onaftergetcurrrecord",
            "onaftergetrecord",
            "onnewrecord",
            "onfindrecord",
            "onnextrecord",
        ]
        .map(|t| self.declares(st, t));
        // `in_2830`: corpus pull request 2830 measures the page with a view without rows and with an action.
        let (stays, in_2830) = match (ran.saves.as_slice(), (curr, get, new)) {
            ([Update(false)], (true, false, false) | (false, true, true) | (true, true, true)) => (true, true),
            ([Update(false)], (false, true, false)) => (true, false),
            ([SaveRecord, Update(false)] | [Update(true)], (false, true, true)) => (false, false),
            _ => return Ok(false),
        };
        if !page_ok || find || next || !self.var_control_written_after(st, false, MoreCalls::OtherTableDeleted) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let now = rec.borrow().filters.to_vec();
        let table = self.table(&rec)?;
        let key = &table.keys[0];
        // The log Inserts of the cells' OnValidate (`Log.Add`, pages/list-order/AiFixtures.al:41).
        let only_logged = self
            .other_table_writes_since(ran, table.object)
            .is_some_and(|w| self.only_single_inserts(w, ran.changes));
        let single = |f: &FieldFilter| match &f.expr {
            FilterExpr::Eq(_) => true,
            FilterExpr::Range(Some(a), Some(b)) => Self::same_values(std::slice::from_ref(a), std::slice::from_ref(b)),
            _ => false,
        };
        if rec.borrow().temporary
            || ran.positioned.is_some()
            || !only_logged
            || !Self::same_values(&start.fields, &rec.borrow().fields)
            || !now.iter().all(|f| single(f) && !key.contains(&f.field))
            || crate::records::same_filters(&start.filters, &now)
        {
            return Ok(false);
        }
        let rows = self.view_row_count(st)?;
        // A view longer than one load is not measured: the page keeps its refresh.
        if exceeds_a_load(rows as usize) || (rows == 0 && !in_2830) {
            return Ok(false);
        }
        if rows == 0 {
            assume(Assumption::ListHeaderFilterNewLine);
        }
        self.read_view_then_new_line(st, stays)?;
        if in_2830 {
            st.borrow_mut().filter_line = Some(FilterLine {
                rows: rows > 0,
                at_action: None,
            });
        }
        Ok(true)
    }

    /// Reads the view as when the page opens, then shows the new-row line once when the page `stays` on it. A view without
    /// rows shows the line twice (corpus pull request 2830, RecNew_Edit_FromNewLine_NoRow_None).
    fn read_view_then_new_line(&mut self, st: &St, stays: bool) -> Result<(), Signal> {
        if self.view_row_count(st)? == 0 {
            self.show_new_line_of_empty_view(st, true, false)?;
        } else {
            {
                let mut s = st.borrow_mut();
                s.window.clear();
                s.draft = false;
                s.dirty = false;
                s.placeholder_line = false;
                s.focus = None;
                s.focus_in_row = false;
            }
            let r = self
                .page_first_row(st)
                .and_then(|()| if stays { self.land_on_new_line(st) } else { Ok(()) });
            self.torn_down_on_error(st, r)?;
            st.borrow_mut().refresh.cancel();
        }
        Ok(())
    }

    /// The primary keys of the view's rows.
    fn filter_line_keys(&mut self, st: &St) -> Result<Vec<Vec<Value>>, Signal> {
        let rec = self.page_rec(st);
        let rows = self.view_rows(&rec, usize::MAX)?;
        let table = self.table(&rec)?;
        Ok(rows.iter().map(|r| table.primary_key(r)).collect())
    }

    /// Whether the page still stands untouched on the line of `filter_line`.
    pub(super) fn on_filter_line(&self, st: &St) -> bool {
        let s = st.borrow();
        s.filter_line.is_some() && s.cursor == Cursor::NewLine && s.placeholder_line && !s.dirty
    }

    /// First from the line landed on the first row: whether the page declares OnAfterGetRecord and OnAfterGetCurrRecord and so
    /// read it as First off the line `New()` starts does (`read_row_off_new_line`). The step from this line: codeunit 78862,
    /// QV_Edit_G2_Both_Four `first` = Yes and the first row; corpus pull request 2830 shows its reads, `R:B1;R:B1;C:B1`.
    pub(super) fn first_off_filter_line(&mut self, st: &St) -> Result<bool, Signal> {
        let both = self.on_filter_line(st)
            && self.declares(st, "onaftergetrecord")
            && self.declares(st, "onaftergetcurrrecord");
        if both {
            self.read_row_off_new_line(st)?;
        }
        Ok(both)
    }

    /// Before the trigger of an action on the line: a page that read rows when it came to the line reads the blank Rec once
    /// (corpus pull request 2830, RecNew_Edit_FromNewLine_ThreeRows_Nothing `R:;A:;a:;...`). `false` for a page that read
    /// none: `empty_page_before_action` has that line.
    pub(super) fn filter_line_before_action(&mut self, st: &St) -> Result<bool, Signal> {
        let rows = st.borrow().filter_line.as_ref().is_some_and(|l| l.rows);
        if rows {
            assume(Assumption::ListHeaderFilterNewLine);
            self.calc_row_flowfields(st)?;
            self.populate_expressions(st)?;
            self.page_trigger(st, "onaftergetrecord", vec![])?;
        }
        let rec = self.page_rec(st);
        let start = ActionStart {
            keys: self.filter_line_keys(st)?,
            fields: rec.borrow().fields.to_vec(),
            filters: rec.borrow().filters.to_vec(),
        };
        if let Some(line) = &mut st.borrow_mut().filter_line {
            line.at_action = Some(start);
        }
        Ok(rows)
    }

    /// After that trigger: the first row when the view held rows before the action, then the rows as when the page opens and
    /// the line once. `false` for every action outside the measured ones, which goes on as an action on any new-row line.
    /// Measured: an action that left Rec and its filters alone and stored nothing or rows after the last one of the view, with
    /// or without `CurrPage.Update(false)`; a view that was empty and holds at most one row is `empty_page_after_action`'s.
    pub(super) fn filter_line_after_action(&mut self, st: &St) -> Result<bool, Signal> {
        let line = st.borrow_mut().filter_line.take();
        let Some(ActionStart { keys, fields, filters }) = line.and_then(|l| l.at_action) else {
            return Ok(false);
        };
        let rec = self.page_rec(st);
        let untouched = {
            let s = st.borrow();
            s.cursor == Cursor::NewLine
                && s.placeholder_line
                && !s.dirty
                && !s.save_record_called
                && (!s.refresh.asked() || s.refresh.asked_by_update_false())
        } && Self::same_values(&fields, &rec.borrow().fields)
            && crate::records::same_filters(&filters, &rec.borrow().filters);
        let now = self.filter_line_keys(st)?;
        if !untouched
            || (keys.is_empty() && now.len() <= 1)
            || exceeds_a_load(now.len())
            || now.len() < keys.len()
            || !Self::same_keys(&now[..keys.len()], &keys)
        {
            return Ok(false);
        }
        assume(Assumption::ListHeaderFilterNewLine);
        if !keys.is_empty() {
            let first = self.view_rows(&rec, 1)?.remove(0);
            rec.borrow_mut().fields = first.into();
            let r = self.populate_current(st);
            self.torn_down_on_error(st, r)?;
        }
        self.read_view_then_new_line(st, true)?;
        st.borrow_mut().filter_line = Some(FilterLine {
            rows: true,
            at_action: None,
        });
        Ok(true)
    }

    fn same_keys(a: &[Vec<Value>], b: &[Vec<Value>]) -> bool {
        a.len() == b.len() && a.iter().zip(b).all(|(a, b)| Self::same_key(a, b))
    }
}
