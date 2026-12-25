//! A List opened with OpenEdit on an empty view, on its untouched new-row line, whose header control sets a filter and calls
//! `CurrPage.Update` (al-runner issue 11888): the page reads the rows of the new view as when it opens, then shows its new-row
//! line once. After `CurrPage.SaveRecord` or `CurrPage.Update(true)` it leaves the line and stays on the first row. An action
//! on that line reads the blank Rec before its trigger, and after it the first row, the rows as when the page opens and the
//! line once.
//!
//! Pinned by the QV_Edit_* tests of codeunit 78862 (pages/list-order/AiListOrderTests.al:1885-2180, pages in
//! QvUpdateEmptyValidate.al:27-416). Assumption `list-header-filter-new-line` (corpus pull requests 2830 and 2850)
//! holds the new view without rows, a further SetValue of the control on that line, the action, the reads of
//! First on a page with OnAfterGetRecord and OnAfterGetCurrRecord, `Close` on that line and the read `Close` makes after
//! First. A step of the test that neither measures is refused from there on (`FilterLine::only_measured`). Entry points:
//! `filter_refresh_from_new_line` and `refuse_first_row_left_filter_line` (by `refresh_after_validate_filter`),
//! `filter_line_call_begins`, `filter_line_call_ends` (by `dirty_step.rs`), `filter_line_before_action`,
//! `filter_line_after_action` (by `actions.rs`), `first_off_filter_line` (by `page_move_inner`), `end_filter_line` (by
//! `land_on_new_line_staged`), `filter_line_row_read_at_test_close` (by `close_with`).

use super::pinned_shape::TestCall;
use super::refresh_new_line::MoreCalls;
use super::*;
use crate::pages::state::{CurrPageSave, ValidateStart};
use crate::state::WriteLogMark;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::page_op::PageMethod;

/// The page after a header control's filter that `filter_refresh_from_new_line` served (`PageState::filter_line`).
#[derive(Clone, Debug)]
pub struct FilterLine {
    /// Whether the page read rows of the view when it came to the line.
    rows: bool,
    /// The key of the first row of the first filter with rows, on a page with OnAfterGetRecord and OnAfterGetCurrRecord.
    first_row: Option<Vec<Value>>,
    /// The page takes only the calls BC measured from here (`filter_line_call_begins`): every page of a filter with rows, but
    /// for one with OnAfterGetRecord and OnAfterGetCurrRecord only after a filter without its `first_row`.
    only_measured: bool,
    at: At,
    /// A SetValue or an action began under `only_measured` and is not served yet.
    running: bool,
    /// The write log when the last call ended.
    writes: WriteLogMark,
    /// The page when the trigger of an action on the line began.
    at_action: Option<ActionStart>,
}

/// Where the page stands (`FilterLine::at`).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum At {
    /// On the untouched line.
    Line,
    /// On the line, a primary key field typed.
    KeyTyped,
    /// On the first row, where First went from the line.
    FirstRow,
    /// On the first row, where SaveRecord or `Update(true)` in the OnValidate left the page.
    Saved,
}

#[derive(Clone, Debug)]
struct ActionStart {
    /// The primary keys of the view's rows.
    keys: Vec<Vec<Value>>,
    /// Rec's fields and filters.
    fields: Vec<Value>,
    filters: Vec<FieldFilter>,
}

/// `CurrPage.Update` on a page that shows no stored row, and every step `filter_new_line.rs` does not serve from there.
pub(super) const UPDATE_ON_NO_ROW: &str = "CurrPage.Update on a page that shows no row (empty view or new line) while its view has rows (which row it shows then is not pinned)";

/// A step from the page of `FilterLine` that no cell measures.
fn unmeasured<T>() -> Result<T, Signal> {
    unsupported(UPDATE_ON_NO_ROW)
}

impl Session {
    /// A call of the test on the page of `FilterLine`. Under `only_measured` it is refused unless it is one of the calls the
    /// cells make from there, and the page's table was not written since the last call:
    /// - value reads and Close, wherever the page stands (Close on the line runs no trigger, corpus pull request 2850,
    ///   RecNew_ThreeRows_Close);
    /// - on the line: Next, First, and a SetValue or an action, which `filter_line_call_ends` refuses when it was not served;
    /// - on the first row after SaveRecord or `Update(true)`: Next and First (QV_Edit_G2_RecNew_Save_Four, _UpdateTrue_Four).
    pub(super) fn filter_line_call_begins(
        &mut self,
        st: &St,
        call: Option<TestCall>,
        control: Option<&ControlTarget>,
    ) -> Result<(), Signal> {
        use PageMethod::{Close, First, Invoke, Next};
        if !st.borrow().open {
            st.borrow_mut().filter_line = None;
        }
        let line = st.borrow().filter_line.clone();
        let (Some(call), Some(line)) = (call, line) else {
            return Ok(());
        };
        let read = Self::call_reads_row(call);
        let change = matches!(call, TestCall::Write(_) | TestCall::Other(Invoke));
        if !line.only_measured {
            return match line.at {
                At::KeyTyped if !read && !matches!(call, TestCall::Write(_)) => unmeasured(),
                At::FirstRow if !read && call != TestCall::Page(Close) => {
                    st.borrow_mut().filter_line = None;
                    Ok(())
                }
                _ => Ok(()),
            };
        }
        let measured = match (line.at, call) {
            _ if line.running => false,
            _ if read => true,
            (_, TestCall::Page(Close)) | (At::Line | At::Saved, TestCall::Page(Next | First)) => true,
            (At::Line, _) => change && matches!(control, Some(ControlTarget::Control(_))),
            _ => false,
        };
        let rec = self.page_rec(st);
        let table = self.table(&rec)?.object;
        if !measured || self.other_table_writes_since(line.writes, table).is_none() {
            return unmeasured();
        }
        if line.at == At::Line && call == TestCall::Page(Close) {
            assume(Assumption::ListHeaderFilterNewLine);
        }
        if let Some(line) = &mut st.borrow_mut().filter_line {
            line.running = change;
        }
        Ok(())
    }

    /// That call ended without an error.
    pub(super) fn filter_line_call_ends(&mut self, st: &St, call: Option<TestCall>) -> Result<(), Signal> {
        let Some(line) = st.borrow().filter_line.clone() else {
            return Ok(());
        };
        if line.running {
            return unmeasured();
        }
        let typed_key = match (call, &line.first_row) {
            (Some(TestCall::Write(i)), Some(first)) if line.at == At::Line => {
                let rec = self.page_rec(st);
                let table = self.table(&rec)?;
                let engine = self.engine();
                matches!(page_of(&engine, st).controls[i].binding, ir::Binding::Field(f) if table.keys[0].contains(&f))
                    && !Self::same_key(&table.primary_key(&rec.borrow().fields), first)
            }
            _ => false,
        };
        let writes = self.tx.write_log_mark();
        if let Some(line) = &mut st.borrow_mut().filter_line {
            line.writes = writes;
            if typed_key {
                line.at = At::KeyTyped;
            }
        }
        Ok(())
    }

    /// The page lands on a new-row line on another way than the served ones.
    pub(super) fn end_filter_line(&self, st: &St) -> Result<(), Signal> {
        match st.borrow_mut().filter_line.take() {
            Some(line) if line.only_measured => unmeasured(),
            _ => Ok(()),
        }
    }

    /// The refresh of the measured pages; `false` for every other page, state or call, which keeps its refresh.
    /// - the page: a List with DelayedInsert, without AutoSplitKey (corpus:"LT Y50 NL Tests", with AutoSplitKey, leaves the
    ///   line), over a database table, opened by the test with OpenEdit, no part, no OnFindRecord or OnNextRecord;
    /// - the row triggers it declares (OnAfterGetCurrRecord, OnAfterGetRecord, OnNewRecord): one of the four pinned sets;
    /// - the test's calls since the open: value reads and the running SetValue of a page variable's control, each after no or
    ///   one DeleteAll of another table (`Log.Clear()` before the SetValue and on the line after it, AiListOrderTests.al:1898,
    ///   :1902); on the line of an earlier such refresh also the calls of `MoreCalls::FromFilterLine`;
    /// - that OnValidate changed the values of the filters and not their fields or groups, each a single value on a field
    ///   outside the primary key, moved Rec by no record call, assigned no field of Rec and wrote nothing to the store but
    ///   Inserts into other tables;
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
        let stays = match (ran.saves.as_slice(), (curr, get, new)) {
            (
                [Update(false)],
                (true, false, false) | (false, true, false) | (false, true, true) | (true, true, true),
            ) => true,
            ([SaveRecord, Update(false)] | [Update(true)], (false, true, true)) => false,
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
            .other_table_writes_since(ran.record_writes, table.object)
            .is_some_and(|w| self.only_single_inserts(w, ran.changes));
        let single = |f: &FieldFilter| match &f.expr {
            FilterExpr::Eq(_) => true,
            FilterExpr::Range(Some(a), Some(b)) => Self::same_values(std::slice::from_ref(a), std::slice::from_ref(b)),
            _ => false,
        };
        let same_places = !now.is_empty()
            && now.len() == start.filters.len()
            && now
                .iter()
                .all(|a| start.filters.iter().any(|b| (a.field, a.group) == (b.field, b.group)));
        if rec.borrow().temporary
            || ran.positioned.is_some()
            || !same_places
            || !only_logged
            || !Self::same_values(&start.fields, &rec.borrow().fields)
            || !now.iter().all(|f| single(f) && !key.contains(&f.field))
            || crate::records::same_filters(&start.filters, &now)
        {
            return Ok(false);
        }
        let rows = self.view_row_count(st)?;
        // Not measured: a view longer than one load, and one without rows after SaveRecord or `Update(true)`. The page keeps
        // its refresh.
        if exceeds_a_load(rows as usize) || (rows == 0 && !stays) {
            return Ok(false);
        }
        let left = self.first_row_left_filter_line(st)?;
        let earlier = st.borrow_mut().filter_line.take();
        // A view without rows on a line that never held any reads as it did before this refresh on a page with
        // OnAfterGetRecord alone or with all three triggers (the `_NoRow*` tests of tests/neighbors/list-new-line-refresh
        // give the same text on both binaries), so it takes no id there.
        let unchanged = rows == 0
            && matches!((curr, get, new), (false, true, false) | (true, true, true))
            && !earlier.as_ref().is_some_and(|l| l.rows);
        if (rows == 0 || again) && !unchanged {
            assume(Assumption::ListHeaderFilterNewLine);
        }
        self.read_view_then_new_line(st, stays)?;
        let both = curr && get;
        let only_measured = left || earlier.as_ref().is_some_and(|l| l.only_measured) || (!both && rows > 0);
        let first_row = match earlier.and_then(|l| l.first_row) {
            None if both => self.filter_line_keys(st, 1)?.pop(),
            first_row => first_row,
        };
        st.borrow_mut().filter_line = Some(FilterLine {
            rows: rows > 0,
            first_row,
            only_measured,
            at: if stays { At::Line } else { At::Saved },
            running: false,
            writes: self.tx.write_log_mark(),
            at_action: None,
        });
        Ok(true)
    }

    /// Whether the page stands on the line and `FilterLine::first_row` is not in the view any more.
    fn first_row_left_filter_line(&mut self, st: &St) -> Result<bool, Signal> {
        let first = st.borrow().filter_line.as_ref().and_then(|l| l.first_row.clone());
        let Some(first) = first.filter(|_| self.on_filter_line(st)) else {
            return Ok(false);
        };
        let keys = self.filter_line_keys(st, usize::MAX)?;
        Ok(!keys.iter().any(|k| Self::same_key(k, &first)))
    }

    /// A refresh on the line that `filter_refresh_from_new_line` does not serve, after a filter that left `first_row`.
    pub(super) fn refuse_first_row_left_filter_line(&mut self, st: &St) -> Result<(), Signal> {
        if self.first_row_left_filter_line(st)? {
            return unmeasured();
        }
        Ok(())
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
        s.filter_line.as_ref().is_some_and(|l| l.at == At::Line)
            && s.cursor == Cursor::NewLine
            && s.placeholder_line
            && !s.dirty
    }

    /// First from the line landed on the first row: whether the page declares OnAfterGetRecord and OnAfterGetCurrRecord and so
    /// read it as First off the line `New()` starts does (`read_row_off_new_line`). The step from this line: codeunit 78862,
    /// QV_Edit_G2_Both_Four `first` = Yes and the first row; corpus pull request 2830 shows its reads, `R:B1;R:B1;C:B1`.
    /// A page with OnAfterGetRecord and without OnAfterGetCurrRecord reads that row at Close
    /// (`filter_line_row_read_at_test_close`).
    pub(super) fn first_off_filter_line(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.on_filter_line(st) {
            return Ok(false);
        }
        if let Some(line) = &mut st.borrow_mut().filter_line {
            line.at = At::FirstRow;
        }
        let both = self.declares(st, "onaftergetrecord") && self.declares(st, "onaftergetcurrrecord");
        if both {
            assume(Assumption::ListHeaderFilterNewLine);
            self.read_row_off_new_line(st)?;
        }
        Ok(both)
    }

    /// `TestPage.Close()` (`test_close`) after First off the line and value reads: OnAfterGetRecord runs for the first row
    /// (corpus pull request 2830, RecNew_Edit_FromNewLine_* `stored` ends `:R:A1;`, `:R:B1;`, `:R:Z1;`, and
    /// corpus pull request 2850, Rec_ThreeRows_First_Close). A page with OnAfterGetCurrRecord and a view without rows read nothing there.
    pub(in crate::pages) fn filter_line_row_read_at_test_close(
        &mut self,
        st: &St,
        test_close: bool,
    ) -> Result<(), Signal> {
        let due = test_close
            && st.borrow().cursor == Cursor::Row
            && st
                .borrow()
                .filter_line
                .as_ref()
                .is_some_and(|l| l.rows && l.at == At::FirstRow)
            && ["onaftergetcurrrecord", "onaftergetrecord"].map(|t| self.declares(st, t)) == [false, true];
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
    /// the line once. Every action outside the measured ones is refused under `only_measured`, and when it left a page with
    /// `first_row` without rows; else `false`: it goes on as an action on any new-row line.
    /// Measured: an action that left Rec and its filters alone and stored nothing or rows after the last one of the view, with
    /// or without `CurrPage.Update(false)`; a view that was empty and holds at most one row is `empty_page_after_action`'s.
    pub(super) fn filter_line_after_action(&mut self, st: &St) -> Result<bool, Signal> {
        let Some(mut line) = st.borrow_mut().filter_line.take() else {
            return Ok(false);
        };
        let Some(ActionStart { keys, fields, filters }) = line.at_action.take() else {
            return if line.only_measured { unmeasured() } else { Ok(false) };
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
            if line.only_measured {
                return unmeasured();
            }
            if line.first_row.is_some() && now.is_empty() {
                self.empty_view_after_action(st, &rec)?;
            }
            return Ok(false);
        }
        assume(Assumption::ListHeaderFilterNewLine);
        if !keys.is_empty() {
            self.read_first_row_of_view(st)?;
        }
        self.read_view_then_new_line(st, true)?;
        line.rows = true;
        line.running = false;
        st.borrow_mut().filter_line = Some(line);
        Ok(true)
    }

    fn same_keys(a: &[Vec<Value>], b: &[Vec<Value>]) -> bool {
        a.len() == b.len() && a.iter().zip(b).all(|(a, b)| Self::same_key(a, b))
    }
}
