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

use super::*;
use crate::pages::state::{CurrPageSave, ValidateStart};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};

/// The new-row line a header control's filter left the page on (`PageState::filter_line`).
#[derive(Clone, Debug)]
pub struct FilterLine {
    /// The primary keys of the view's rows, as the page read them when it came to the line.
    keys: Vec<Vec<Value>>,
    /// Rec's fields and filters when the action's trigger began.
    at_action: Option<(Vec<Value>, Vec<FieldFilter>)>,
}

const ACTION_REASON: &str = "an action on the new-row line that a header control's filter left a list on, outside the measured shapes (what the client reads then is not pinned)";

impl Session {
    /// Whether two filter lists hold the same filters in the same order.
    pub(super) fn same_filters(&self, a: &[FieldFilter], b: &[FieldFilter]) -> bool {
        a.len() == b.len()
            && a.iter().zip(b).all(|(a, b)| {
                a.field == b.field
                    && a.group == b.group
                    && matches!((self.filter_text(&a.expr), self.filter_text(&b.expr)), (Ok(x), Ok(y)) if x == y)
            })
    }

    /// The refresh of the measured pages; `false` for every other page, state or call, which keeps its refresh.
    /// - the page: a List with DelayedInsert, without AutoSplitKey (corpus:"LT Y50 NL Tests", with AutoSplitKey, leaves the
    ///   line), over a database table, opened by the test with OpenEdit, no part, no OnFindRecord or OnNextRecord;
    /// - the row triggers it declares (OnAfterGetCurrRecord, OnAfterGetRecord, OnNewRecord): one of the four pinned sets;
    /// - the test's calls since the open: value reads and the running SetValue of a page variable's control;
    /// - that OnValidate changed the filters, each a single value on a field outside the primary key, moved Rec by no record
    ///   call, assigned no field of Rec and wrote nothing to the store;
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
        let stays = match (ran.saves.as_slice(), (curr, get, new)) {
            (
                [Update(false)],
                (true, false, false) | (false, true, false) | (false, true, true) | (true, true, true),
            ) => true,
            ([SaveRecord, Update(false)] | [Update(true)], (false, true, true)) => false,
            _ => return Ok(false),
        };
        if !page_ok || find || next || !self.only_var_control_written(st, false) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let now = rec.borrow().filters.to_vec();
        let key = self.table(&rec)?.keys[0].clone();
        let single = |f: &FieldFilter| match &f.expr {
            FilterExpr::Eq(_) => true,
            FilterExpr::Range(Some(a), Some(b)) => Self::same_values(std::slice::from_ref(a), std::slice::from_ref(b)),
            _ => false,
        };
        if rec.borrow().temporary
            || ran.positioned.is_some()
            || self.store.change_counter() != ran.changes
            || !Self::same_values(&start.fields, &rec.borrow().fields)
            || !now.iter().all(|f| single(f) && !key.contains(&f.field))
            || self.same_filters(&start.filters, &now)
        {
            return Ok(false);
        }
        let rows = self.view_row_count(st)?;
        // A view longer than one load is not measured: the page keeps its refresh.
        if exceeds_a_load(rows as usize) || (rows == 0 && !stays) {
            return Ok(false);
        }
        if rows == 0 {
            assume(Assumption::ListHeaderFilterNewLine);
        }
        self.read_view_then_new_line(st, stays)?;
        Ok(true)
    }

    /// Reads the view as when the page opens, then shows the new-row line once when the page `stays` on it. A view without
    /// rows shows the line twice (corpus pull request 2830, RecNew_Edit_FromNewLine_NoRow_None).
    fn read_view_then_new_line(&mut self, st: &St, stays: bool) -> Result<(), Signal> {
        let keys = self.view_keys(st)?;
        if keys.is_empty() {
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
        st.borrow_mut().filter_line = stays.then_some(FilterLine { keys, at_action: None });
        Ok(())
    }

    /// The primary keys of the view's rows.
    fn view_keys(&mut self, st: &St) -> Result<Vec<Vec<Value>>, Signal> {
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

    /// Before the trigger of an action on the line: with rows in the view the client reads the blank Rec once
    /// (corpus pull request 2830, RecNew_Edit_FromNewLine_ThreeRows_Nothing `R:;A:;a:;...`), without rows nothing.
    pub(super) fn filter_line_before_action(&mut self, st: &St) -> Result<(), Signal> {
        let Some(mut line) = st.borrow().filter_line.clone() else {
            return Ok(());
        };
        if !Self::same_keys(&self.view_keys(st)?, &line.keys) {
            return unsupported(ACTION_REASON);
        }
        if !line.keys.is_empty() {
            assume(Assumption::ListHeaderFilterNewLine);
            self.calc_row_flowfields(st)?;
            self.populate_expressions(st)?;
            self.page_trigger(st, "onaftergetrecord", vec![])?;
        }
        let rec = self.page_rec(st);
        line.at_action = Some((rec.borrow().fields.to_vec(), rec.borrow().filters.to_vec()));
        st.borrow_mut().filter_line = Some(line);
        Ok(())
    }

    /// After that trigger: the first row when the view held rows before the action, then the rows as when the page opens and
    /// the line once. `false` when the view was empty and holds at most one row: `empty_page_after_action` pins that.
    /// Measured: an action that left Rec and its filters alone and stored nothing or rows after the last one of the view, with
    /// or without `CurrPage.Update(false)`. Another action is refused.
    pub(super) fn filter_line_after_action(&mut self, st: &St) -> Result<bool, Signal> {
        let line = st.borrow_mut().filter_line.take();
        let Some(FilterLine {
            keys,
            at_action: Some((fields, filters)),
        }) = line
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
            && self.same_filters(&filters, &rec.borrow().filters);
        let now = self.view_keys(st)?;
        if keys.is_empty() && now.len() <= 1 {
            return Ok(false);
        }
        if !untouched
            || exceeds_a_load(now.len())
            || now.len() < keys.len()
            || !Self::same_keys(&now[..keys.len()], &keys)
        {
            return unsupported(ACTION_REASON);
        }
        assume(Assumption::ListHeaderFilterNewLine);
        if !keys.is_empty() {
            let first = self.view_rows(&rec, 1)?.remove(0);
            rec.borrow_mut().fields = first.into();
            let r = self.populate_current(st);
            self.torn_down_on_error(st, r)?;
        }
        self.read_view_then_new_line(st, true)?;
        Ok(true)
    }

    fn same_keys(a: &[Vec<Value>], b: &[Vec<Value>]) -> bool {
        a.len() == b.len() && a.iter().zip(b).all(|(a, b)| Self::same_key(a, b))
    }
}
