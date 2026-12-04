//! The TestPage after a failed step on the new-row line of an empty view (al-runner issue 8523, corpus pull request 1944,
//! StaleUpdateNewLine.al and StaleUpdateNewLineFacts.al, the same on the three supported majors): when the OnValidate of a control
//! bound to a page variable raises an error on the untouched new-row line of a Worksheet, a List or a ListPart whose view has no
//! rows, the TestPage shows blank controls (`PageState::failed_step_blank`) until page code calls `CurrPage.Update`, which reads
//! the view again. Page code, a temporary source table, the open mode and earlier successful calls do not change it.
//!
//! Entry points: `mark_failed_step_blank` (the control's OnValidate failed, `controls.rs`), `failed_step_reads_blank` (the
//! control readers whose result the cells measure) and `failed_step_page_method` (the TestPage methods after the failure,
//! `dirty_step.rs`). The mark itself changes no result: each reader that serves a marked answer passes
//! `Assumption::NewLineFailedStepBlank` until the probe is pinned. A reader or method the cells do not measure keeps main's path.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

impl Session {
    /// The OnValidate of the control at `idx` raised an error: on the untouched new-row line of an empty view the TestPage shows
    /// blank controls from now on. Every fact by equality with its cell:
    /// - PageType Worksheet or List at the top level (StaleUpdateNewLine.al:1855 Method_Ws_*, :2413 Method_List_*), or ListPart
    ///   in a host (StaleUpdateNewLineFacts.al:719 Part_EmptyBatch_Boom);
    /// - opened by the test with OpenEdit, OpenView (StaleUpdateNewLine.al:3034, :3190) or OpenNew (:3210, a List; a Worksheet
    ///   does not open with OpenNew, :3054); a part's host with OpenEdit (StaleUpdateNewLineFacts.al:719);
    /// - the page stands on its untouched new-row line and the view has no rows (rows in the view keep the row or read it:
    ///   :3085, :3106; StaleUpdateNewLineFacts.al:601, :619);
    /// - the control is bound to a page variable (a field-bound control does not blank: StaleUpdateNewLineFacts.al:565, :583);
    /// - no earlier call of the test on the page failed (earlier successful calls: a page-variable write, First, Next,
    ///   StaleUpdateNewLine.al:2971, :2992, :3013; a second failure keeps the page blank, :1967).
    ///
    /// Not read: the page's code (StaleUpdateNewLineFacts.al:657 Bare_EmptyBatch_Boom), a temporary source table (:687), what
    /// the OnValidate did before its error (StaleUpdateNewLine.al:16-17, :3293-3556 List modes 0, 2 and 3).
    pub(super) fn mark_failed_step_blank(&mut self, st: &St, idx: usize) -> Result<(), Signal> {
        if st.borrow().failed_step_blank || !self.failed_step_page(st) {
            return Ok(());
        }
        // The new-row line a landing showed, or on a List the row OpenNew started (`draft_from_open`, :3210 Fact_List_OpenNew).
        let shape = {
            let s = st.borrow();
            s.cursor == Cursor::NewLine && (s.placeholder_line || s.draft_from_open) && !s.dirty
        };
        let var_bound = matches!(page_of(&self.engine(), st).controls[idx].binding, ir::Binding::Var(_));
        if !(shape && var_bound && Self::no_earlier_call_failed(st)) {
            return Ok(());
        }
        let rec = self.page_rec(st);
        if !self.view_rows(&rec, 1)?.is_empty() {
            return Ok(());
        }
        // No assumption here: the readers that serve a marked answer pass it (TestPagePageVarValidationError_Tests.al:59, :81
        // read only main's ValidationErrorCount and GetValidationError after such an error).
        st.borrow_mut().failed_step_blank = true;
        Ok(())
    }

    /// The page has the mark and still stands on the new-row line the failed step blanked. Every cell measures the page there;
    /// a page that left it (a Filter.SetFilter whose landing found rows) keeps main's path.
    fn failed_step_on(st: &St) -> bool {
        let s = st.borrow();
        s.failed_step_blank && s.cursor == Cursor::NewLine
    }

    /// The page kinds and opens of `mark_failed_step_blank`'s first two facts.
    fn failed_step_page(&self, st: &St) -> bool {
        use al_ir::PageType::{List, Other, Worksheet};
        let page_type = self.engine.object_facts[st.borrow().object as usize].page_type.clone();
        let top = Self::top_page(st);
        let t = top.borrow();
        let test_open = t.opened_by_test && !t.modal;
        match (page_type, Rc::ptr_eq(&top, st)) {
            (Some(Worksheet), true) => test_open && matches!(t.mode, PageMode::Edit | PageMode::View),
            (Some(List), true) => test_open && matches!(t.mode, PageMode::Edit | PageMode::View | PageMode::New),
            (Some(Other(o)), false) if o == "listpart" => {
                test_open && t.mode == PageMode::Edit && st.borrow().host.is_some()
            }
            _ => false,
        }
    }

    /// The test's calls on the page of `st` (on its host for a part) since the open, the running one last, are known and none
    /// before the running one raised an error. A call that answered No (First or Next on the empty view) did not fail.
    fn no_earlier_call_failed(st: &St) -> bool {
        let top = Self::top_page(st);
        let t = top.borrow();
        !t.tree_calls_unknown
            && t.tree_calls
                .split_last()
                .is_some_and(|(_, earlier)| earlier.iter().all(|c| !c.failed))
    }

    /// Whether control `idx` reads blank because of the failed step: a control bound to a field of Rec. Read by the readers the
    /// cells measure: Value (StaleUpdateNewLine.al:1855 `after boom` `/:`), AssertEquals (:1855 `Actual = ''`, :1878),
    /// AsInteger and AsDecimal (:1990, :2012 `0`), SetValue (:1900 TestRowNotFound) and Editable (:2277 `No/Yes/Yes`).
    pub(super) fn failed_step_reads_blank(&self, st: &St, idx: usize) -> bool {
        let blank = Self::failed_step_on(st)
            && matches!(page_of(&self.engine(), st).controls[idx].binding, ir::Binding::Field(_));
        if blank {
            assume(Assumption::NewLineFailedStepBlank);
        }
        blank
    }

    /// TestPage method `name` (`test_call`: the test calls it; otherwise page code's CurrPage call) on a page after the failed
    /// step. `Some` is the measured answer; `None` runs main's path.
    /// - Next, First, Last, Previous, GoToRecord and GoToKey answer No and read no rows (StaleUpdateNewLine.al:2034-2165,
    ///   `next` `No//:`);
    /// - New raises DB:ClientInsertDenied (:2210, :2385);
    /// - Expand does nothing (:2188);
    /// - page code's `CurrPage.Update` reads the view again (StaleUpdateNewLine.al:18-20; :3425 and :3491, List).
    ///
    /// Caption, Editable, ValidationErrorCount and GetValidationError run main's path, which gives the measured values (:2233,
    /// :2255, :1923, :1945). Every other method also keeps main's path.
    pub(super) fn failed_step_page_method(
        &mut self,
        st: &St,
        test_call: bool,
        name: PageMethod,
    ) -> Option<Result<Value, Signal>> {
        if !Self::failed_step_on(st) {
            return None;
        }
        use PageMethod::{Expand, First, GoToKey, GoToRecord, Last, New, Next, Previous, Update};
        let answer = match (test_call, name) {
            (true, Next | First | Last | Previous | GoToRecord | GoToKey) => Ok(Value::Boolean(false)),
            (true, New) => self.new_denied_error(st).and_then(Err),
            (true, Expand) => Ok(Value::Null),
            (false, Update) => {
                st.borrow_mut().failed_step_blank = false;
                return None;
            }
            _ => return None,
        };
        assume(Assumption::NewLineFailedStepBlank);
        Some(answer)
    }

    /// The test's `Filter.SetFilter` with a filter text on a page after the failed step, whose view is left without rows: the page
    /// shows its new-row line once, OnNewRecord and OnAfterGetCurrRecord one time (StaleUpdateNewLine.al:2166 Worksheet, :2724
    /// List, `N:/0 below=Yes;C:/0`; without the failed step it is twice, pages/triggers/FilterChangeNewLine.al:158), and stays
    /// blank. Sets `PageState::failed_step_filter_landing` for that landing; `failed_step_lands_once` reads it.
    pub(super) fn failed_step_filter_landing(&self, st: &St) {
        let on = Self::failed_step_on(st);
        st.borrow_mut().failed_step_filter_landing = on;
    }

    /// Whether the landing of the empty view (`page_first_row`) shows the new-row line once because of
    /// `failed_step_filter_landing`; the assumption runs only when it does.
    pub(super) fn failed_step_lands_once(&self, st: &St) -> bool {
        let once = st.borrow().failed_step_filter_landing;
        if once {
            assume(Assumption::NewLineFailedStepBlank);
        }
        once
    }
}
