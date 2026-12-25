//! A List opened with OpenEdit on an empty view, on its untouched new-row line, whose header control sets a filter and calls
//! `CurrPage.Update` (al-runner issue 11888): the page reads the rows of the new view as when it opens, then shows its new-row
//! line once. After `CurrPage.SaveRecord` or `CurrPage.Update(true)` it leaves the line and stays on the first row. An action
//! on that line reads the blank Rec before its trigger, and after it the first row, the rows as when the page opens and the
//! line once.
//!
//! Pinned by the QV_Edit_* tests of codeunit 78862 (pages/list-order/AiListOrderTests.al:1885-2180, pages in
//! QvUpdateEmptyValidate.al:27-416). The new view without rows, a further SetValue of the control on that line, the action, and
//! the read `Close` makes after First are assumption `list-header-filter-new-line` (corpus pull request 2830). Entry points:
//! `filter_refresh_from_new_line` and `filter_line_change_unmeasured` (by `refresh_after_validate_filter`),
//! `filter_line_before_action`, `filter_line_after_action` (by `actions.rs`), `first_off_filter_line` (by `page_move_inner`),
//! `filter_line_row_read_at_test_close` (by `close_with`).

use super::pinned_shape::TestCall;
use super::refresh_new_line::MoreCalls;
use super::*;
use crate::pages::state::{CurrPageSave, ValidateStart};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::page_op::PageMethod;

/// The new-row line a header control's filter left the page on (`PageState::filter_line`).
#[derive(Clone, Debug)]
pub struct FilterLine {
    /// Whether the page read rows of the view when it came to the line.
    rows: bool,
    /// The key of the first row the last filter with rows left in the view (`filter_line_change_unmeasured`).
    first_row: Option<Vec<Value>>,
    /// First moved the page off the line, and the test only read values since (`note_filter_line_call`).
    first_moved: bool,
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

/// Every call of the test but a value read and `Close` ends what First left behind (`FilterLine::first_moved`).
pub(super) fn note_filter_line_call(s: &mut PageState, call: TestCall) {
    if let Some(line) = &mut s.filter_line {
        line.first_moved &= matches!(call, TestCall::Read | TestCall::Page(PageMethod::Close));
    }
}

impl Session {
    /// The refresh of the measured pages; `false` for every other page, state or call, which keeps its refresh.
    /// - the page: a List with DelayedInsert, without AutoSplitKey (corpus:"LT Y50 NL Tests", with AutoSplitKey, leaves the
    ///   line), over a database table, opened by the test with OpenEdit, no part, no OnFindRecord or OnNextRecord;
    /// - the row triggers it declares (OnAfterGetCurrRecord, OnAfterGetRecord, OnNewRecord): one of the four pinned sets;
    /// - the test's calls since the open: value reads and the running SetValue of a page variable's control, and at most one
    ///   DeleteAll of another table between two of them (`Log.Clear()` in the cells); on the line of an earlier such refresh
    ///   also the calls of `MoreCalls::FromFilterLine`;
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
                && (s.window.is_empty() || s.filter_line.is_some())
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
        let again = self.on_filter_line(st);
        let calls = if again {
            MoreCalls::FromFilterLine
        } else {
            MoreCalls::OtherTableDeleted
        };
        if !page_ok || find || next || !self.var_control_written_after(st, false, calls) {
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
        if rows == 0 || again {
            assume(Assumption::ListHeaderFilterNewLine);
        }
        let earlier = st.borrow_mut().filter_line.take().and_then(|l| l.first_row);
        self.read_view_then_new_line(st, stays)?;
        if in_2830 {
            let first_row = self.filter_line_keys(st, 1)?.pop().or(earlier);
            st.borrow_mut().filter_line = Some(FilterLine {
                rows: rows > 0,
                first_row,
                first_moved: false,
                at_action: None,
            });
        }
        Ok(true)
    }

    /// A filter changed on the line in a shape `filter_refresh_from_new_line` does not accept, after a filter with rows:
    /// refused, as without that refresh. There a page without one of the two read triggers stops at the filter with rows, and
    /// a page with both, which stood on the first row then, when its filter leaves that row.
    pub(super) fn filter_line_change_unmeasured(&mut self, st: &St) -> Result<bool, Signal> {
        let first = st.borrow().filter_line.as_ref().and_then(|l| l.first_row.clone());
        let Some(first) = first.filter(|_| self.on_filter_line(st)) else {
            return Ok(false);
        };
        let both = self.declares(st, "onaftergetrecord") && self.declares(st, "onaftergetcurrrecord");
        let keys = self.filter_line_keys(st, usize::MAX)?;
        Ok(!both || !keys.iter().any(|k| Self::same_key(k, &first)))
    }

    /// Reads the view as when the page opens, then shows the new-row line once when the page `stays` on it. A view without
    /// rows shows the line twice (corpus pull request 2830, RecNew_Edit_FromNewLine_NoRow_None).
    fn read_view_then_new_line(&mut self, st: &St, stays: bool) -> Result<(), Signal> {
        // The rows the client holds above the line of an earlier filter.
        st.borrow_mut().window.clear();
        if self.view_row_count(st)? == 0 {
            self.show_new_line_of_empty_view(st, true, false)?;
        } else {
            {
                let mut s = st.borrow_mut();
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

    /// The primary keys of the view's first `limit` rows.
    fn filter_line_keys(&mut self, st: &St, limit: usize) -> Result<Vec<Vec<Value>>, Signal> {
        let rec = self.page_rec(st);
        let rows = self.view_rows(&rec, limit)?;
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
    /// A page with OnAfterGetRecord and OnNewRecord alone reads that row at Close (`filter_line_row_read_at_test_close`).
    pub(super) fn first_off_filter_line(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.on_filter_line(st) {
            return Ok(false);
        }
        let [curr, get, new] =
            ["onaftergetcurrrecord", "onaftergetrecord", "onnewrecord"].map(|t| self.declares(st, t));
        if let Some(line) = &mut st.borrow_mut().filter_line {
            line.first_moved = line.rows && (curr, get, new) == (false, true, true);
        }
        let both = get && curr;
        if both {
            self.read_row_off_new_line(st)?;
        }
        Ok(both)
    }

    /// `TestPage.Close()` (`test_close`) after First off the line and value reads: OnAfterGetRecord runs for the first row
    /// (corpus pull request 2830, RecNew_Edit_FromNewLine_* `stored` ends `:R:A1;`, `:R:B1;`, `:R:Z1;`). A page with both read
    /// triggers, one with OnAfterGetCurrRecord alone, and a view without rows read nothing there.
    pub(in crate::pages) fn filter_line_row_read_at_test_close(
        &mut self,
        st: &St,
        test_close: bool,
    ) -> Result<(), Signal> {
        let due = {
            let s = st.borrow();
            test_close && s.cursor == Cursor::Row && s.filter_line.as_ref().is_some_and(|l| l.first_moved)
        };
        if due {
            assume(Assumption::ListHeaderFilterNewLine);
            self.read_first_row_of_view(st)?;
        }
        Ok(())
    }

    /// Reads the first row of the view, which holds one, into Rec and runs OnAfterGetRecord for it.
    fn read_first_row_of_view(&mut self, st: &St) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        let Some(first) = self.view_rows(&rec, 1)?.pop() else {
            return Ok(());
        };
        rec.borrow_mut().fields = first.into();
        let r = self.populate_current(st);
        self.torn_down_on_error(st, r)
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
            keys: self.filter_line_keys(st, usize::MAX)?,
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
        let Some((first_row, ActionStart { keys, fields, filters })) =
            line.and_then(|l| Some((l.first_row, l.at_action?)))
        else {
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
        let now = self.filter_line_keys(st, usize::MAX)?;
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
            self.read_first_row_of_view(st)?;
        }
        self.read_view_then_new_line(st, true)?;
        st.borrow_mut().filter_line = Some(FilterLine {
            rows: true,
            first_row,
            first_moved: false,
            at_action: None,
        });
        Ok(true)
    }

    fn same_keys(a: &[Vec<Value>], b: &[Vec<Value>]) -> bool {
        a.len() == b.len() && a.iter().zip(b).all(|(a, b)| Self::same_key(a, b))
    }
}
