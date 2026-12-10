//! The TestPage after a failed step on the new-row line of an empty view (al-runner issue 8523, corpus pull request 1944,
//! StaleUpdateNewLine.al and StaleUpdateNewLineFacts.al, the same on the three supported majors): when a step on a control bound
//! to a page variable fails on the untouched new-row line of a Worksheet, a List or a ListPart whose view has no rows (its
//! OnValidate raises an error, or an Integer control refuses a text that is no number), the TestPage shows blank controls. The
//! state lasts until the page closes: a landing on rows shows the rows, and on a page opened with OpenEdit or OpenView each
//! later landing on the new-row line of an empty view shows it blank again and one time fewer (a List opened with OpenNew keeps
//! main's path at a later landing: no cell measures it). Page code, a temporary source table and earlier successful calls
//! do not change it.
//!
//! State: `PageState::failed_step` (the call that failed, kept until the page opens again) and `PageState::failed_step_blank`
//! (the page shows the blank line now), both owned here. Entry points: `mark_failed_step_blank` and `mark_failed_entry` (the
//! failing steps, `controls.rs`), `failed_step_arrives_on_new_line` (each landing that puts the cursor on the new-row line),
//! `failed_step_starts_draft` (`draft.rs` `start_draft`: a line New() starts reads as main),
//! `failed_step_lands_on_new_line` (`open/landing.rs` `page_first_row`, `actions.rs` `refresh_after_validate_filter`),
//! `failed_step_reads_blank` and `failed_step_as` (the control readers the cells measure),
//! `failed_step_page_method` (the TestPage methods, `dirty_step.rs`) and `failed_step_call` (the found-row refresh,
//! `refresh_new_line.rs`). The mark itself changes no result: each reader that serves a marked answer passes
//! `Assumption::NewLineFailedStepBlank` until the probe is pinned. A reader or method the cells do not measure keeps main's path.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

impl Session {
    /// The OnValidate of the control at `idx` raised an error: on the untouched new-row line of an empty view the TestPage shows
    /// blank controls from now on. Every fact by equality with its cell:
    /// - PageType Worksheet or List at the top level (StaleUpdateNewLine.al:1855 Method_Ws_*, :2413 Method_List_*), or ListPart
    ///   in a host (StaleUpdateNewLineFacts.al:721 Part_EmptyBatch_Boom, :918-1443 PartMethod_*);
    /// - opened by the test with OpenEdit, OpenView (StaleUpdateNewLine.al:3034, :3190) or OpenNew (:3210, a List; a Worksheet
    ///   does not open with OpenNew, :3054); a part's host with OpenEdit (StaleUpdateNewLineFacts.al:721);
    /// - the page stands on its untouched new-row line and the view has no rows (rows in the view keep the row or read it:
    ///   :3085, :3106; StaleUpdateNewLineFacts.al:603, :621);
    /// - the control is bound to a page variable (a field-bound control does not blank: StaleUpdateNewLineFacts.al:567, :585);
    /// - no earlier call of the test on the page failed (earlier successful calls: a page-variable write, First, Next,
    ///   StaleUpdateNewLine.al:2971, :2992, :3013; a second failure keeps the page blank, :1967).
    ///
    /// Not read: the page's code (StaleUpdateNewLineFacts.al:659 Bare_EmptyBatch_Boom), a temporary source table (:689), what
    /// the OnValidate did before its error (StaleUpdateNewLine.al:16-17, :3293-3556 List modes 0, 2 and 3).
    pub(super) fn mark_failed_step_blank(&mut self, st: &St, idx: usize) -> Result<(), Signal> {
        if st.borrow().failed_step.is_some() || !self.failed_step_page(st) {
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
        // No assumption here: the readers that serve a marked answer pass it (corpus:"TP PageVar Validation Error"/PageVariableControl_GetValidationError_HasNoRefreshSuffix, corpus:"TP PageVar Validation Error"/PageVariableControl_GetValidationError_SuffixPresenceIsStated
        // read only main's ValidationErrorCount and GetValidationError after such an error).
        let call = Self::top_page(st).borrow().tree_calls.len() - 1;
        let mut s = st.borrow_mut();
        s.failed_step = Some(call);
        s.failed_step_blank = true;
        Ok(())
    }

    /// SetValue of a text that is no number on the Integer control at `idx` failed at entry, before any OnValidate: the same
    /// failed step as `mark_failed_step_blank`, on the Worksheet and the List (StaleUpdateNewLine.al:3735-3834
    /// Entry_Ws_BoomText_*, :3840-3960 Entry_List_BoomText_*, `after entry` `//0/B3:`). Other refused entries keep main's path:
    /// a text longer than a Code variable is measured (:3756, :3861, :3903) but its later refresh is not served.
    pub(super) fn mark_failed_entry(&mut self, st: &St, idx: usize, ty: &RtType) -> Result<(), Signal> {
        if matches!(ty, RtType::Integer) && st.borrow().host.is_none() {
            self.mark_failed_step_blank(st, idx)?;
        }
        Ok(())
    }

    /// The page shows the blank line of the failed step and still stands on it.
    fn failed_step_on(st: &St) -> bool {
        let s = st.borrow();
        s.failed_step_blank && s.cursor == Cursor::NewLine
    }

    /// The index into the top page's `tree_calls` of the call that failed the step, if one did since the page opened.
    pub(super) fn failed_step_call(st: &St) -> Option<usize> {
        st.borrow().failed_step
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

    /// New() starts a line (`start_draft`: TestPage New() from a row, OpenNew, the filter landing of an OpenNew page). No cell
    /// measures such a line after the failed step, so it reads as main; New() on the blank line itself is answered by
    /// `failed_step_page_method` and does not get here.
    pub(super) fn failed_step_starts_draft(st: &St) {
        st.borrow_mut().failed_step_blank = false;
    }

    /// The cursor arrives on the new-row line (every landing that sets `Cursor::NewLine`; `start_draft` clears the blank with
    /// `failed_step_starts_draft`): on a page with the failed step the line reads blank again when the view has no rows
    /// (StaleUpdateNewLine.al:4190-4264 RowsBack_* `on empty` `//:`;
    /// StaleUpdateNewLineFacts.al:1631 Plain_RowsBack_Boom `empty again` `/:`). A new-row line below rows is not measured and
    /// reads as main; a row the cursor moves to reads as main (`failed_step_on` reads the cursor).
    pub(super) fn failed_step_arrives_on_new_line(&mut self, st: &St) -> Result<(), Signal> {
        let blank = if st.borrow().failed_step.is_some() {
            let rec = self.page_rec(st);
            self.view_rows(&rec, 1)?.is_empty()
        } else {
            false
        };
        st.borrow_mut().failed_step_blank = blank;
        Ok(())
    }

    /// A landing on the new-row line of an empty view on a page with the failed step shows the line one time fewer:
    /// OnNewRecord and OnAfterGetCurrRecord once on a Worksheet or a List, twice on a part (without the failed step twice,
    /// corpus:"LT FltNew Lands On New Line"/OpenNew_FilterSetFilter_ThenSetValueDescr_StoresRowWithFilterKey, and three times on a part, StaleUpdateNewLineFacts.al
    /// PartMethod_FilterSetFilter_NoBoom). Measured: Filter.SetFilter (`page_first_row`; StaleUpdateNewLine.al:2166, :2724;
    /// StaleUpdateNewLineFacts.al:1073 the part, :1674 Plain_EmptyToEmpty_Boom, :1631 Plain_RowsBack_Boom after the rows of
    /// another filter) and the refresh of a batch switch with CurrPage.Update(true) or Update(false) from rows
    /// (`refresh_after_validate_filter`; StaleUpdateNewLine.al:4190, :4210 RowsBack_Ws_* `empty`). Returns whether it does; the
    /// assumption runs only then.
    pub(super) fn failed_step_lands_on_new_line(&self, st: &St) -> bool {
        let marked = st.borrow().failed_step.is_some();
        if marked {
            assume(Assumption::NewLineFailedStepBlank);
        }
        marked
    }

    /// Whether control `idx` reads blank because of the failed step: a control bound to a field of Rec. Read by the readers the
    /// cells measure: Value (StaleUpdateNewLine.al:1855 `after boom` `/:`), AssertEquals (:1855 `Actual = ''`, :1878),
    /// AsInteger and AsDecimal (:1990, :2012 `0`), SetValue (:1900 TestRowNotFound) and Editable (:2277 `No/Yes/Yes`); on the part
    /// StaleUpdateNewLineFacts.al:1140-1273.
    pub(super) fn failed_step_reads_blank(&self, st: &St, idx: usize) -> bool {
        let blank = Self::failed_step_on(st)
            && matches!(page_of(&self.engine(), st).controls[idx].binding, ir::Binding::Field(_));
        if blank {
            assume(Assumption::NewLineFailedStepBlank);
        }
        blank
    }

    /// SetValue of the control at `idx` after the failed step raises TestRowNotFound before its validation, on the Worksheet and
    /// the List (StaleUpdateNewLine.al:1909 `step log` empty). The part: `failed_step_part_set_value`.
    pub(super) fn failed_step_refuses_set_value(&self, st: &St, idx: usize) -> bool {
        st.borrow().host.is_none() && self.failed_step_reads_blank(st, idx)
    }

    /// SetValue of the control at `idx` of a part after the failed step, with the entry already checked: the table's OnValidate
    /// runs with the entry, then the step raises TestRowNotFound and the page stays blank with no row stored
    /// (StaleUpdateNewLineFacts.al:1117 PartMethod_SetValueFieldControl `step log` `L.No:X`, `after step` `//:`, `stored after
    /// step` unchanged). Every fact by equality with the cell: a part (a host), a control bound to a field of Rec (read blank),
    /// no OnValidate of the control, no extension triggers on it and no subscriber of the page's validate events
    /// (StaleUpdateNewLineFacts.al:102-105). An error with a text out of the table's OnValidate also gives TestRowNotFound after
    /// the trigger ran (:1295 PartMethod_SetValueTableError `step log` `L.No:BOOM`); `Error('')` there ends the SetValue quietly
    /// and the page stays blank (:1319 PartMethod_SetValueTableEmptyError `step` `Yes`, `after step` `//:`). `None` runs main's
    /// path.
    pub(super) fn failed_step_part_set_value(
        &mut self,
        st: &St,
        idx: usize,
        entry: &Value,
    ) -> Option<Result<Value, Signal>> {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let ctl = &page_of(&engine, st).controls[idx];
        let ir::Binding::Field(pos) = ctl.binding else {
            return None;
        };
        let measured = st.borrow().host.is_some()
            && ctl.trigger("onvalidate").is_none()
            && ctl.ext_triggers.is_empty()
            && ["onbeforevalidateevent", "onaftervalidateevent"]
                .iter()
                .all(|event| !engine.events.is_subscribed(object, event))
            && self.failed_step_reads_blank(st, idx);
        if !measured {
            return None;
        }
        let rec = self.page_rec(st);
        let before = rec.borrow().fields.clone();
        let validated = self.validate_table_field(st, &rec, pos, entry.clone());
        rec.borrow_mut().fields = before;
        Some(match validated {
            Ok(()) => Err(row_not_found()),
            Err(Signal::Error(e)) if e.message.is_empty() => self.end_set_value_quietly(*e),
            Err(Signal::Error(_)) => Err(row_not_found()),
            Err(other) => Err(other),
        })
    }

    /// `As<type>` of control `idx` on the blank line: the type's blank value for AsInteger, AsDecimal (StaleUpdateNewLine.al:1990,
    /// :2012), AsBoolean, AsDate (:4376, :4436 `No`, `Yes/`) and AsTime (:4392, :4452 `Yes/`); on the part
    /// StaleUpdateNewLineFacts.al:1229-1273. AsDateTime raises an exception no AL code catches (the comment above TryAsWs,
    /// StaleUpdateNewLine.al:4266), which is refused. `None` runs main's path.
    pub(super) fn failed_step_as(&self, st: &St, idx: usize, to: &RtType) -> Option<Result<Value, Signal>> {
        if !self.failed_step_reads_blank(st, idx) {
            return None;
        }
        Some(match to {
            RtType::DateTime => unsupported(
                "AsDateTime on the blank TestPage line after a failed step (BC raises an exception no AL code catches)",
            ),
            _ => Ok(Value::default_for(to)),
        })
    }

    /// TestPage method `name` (`test_call`: the test calls it) on a page after the failed step. `Some` is the measured answer;
    /// `None` runs main's path.
    /// - Next, First, Last, Previous, GoToRecord and GoToKey answer No and read no rows (StaleUpdateNewLine.al:2034-2165,
    ///   `next` `No//:`; the part StaleUpdateNewLineFacts.al:940-1051);
    /// - New raises DB:ClientInsertDenied (:2210, :2385; the part StaleUpdateNewLineFacts.al:918);
    /// - Expand does nothing (:2188; the part StaleUpdateNewLineFacts.al:1095).
    ///
    /// Page code's `CurrPage.Update` reads the view again through main's path; the page keeps the failed step (StaleUpdateNewLine.al
    /// :4190-4250 RowsBack_*). Caption, Editable, ValidationErrorCount and GetValidationError run main's path, which gives the
    /// measured values (:2233, :2255, :1923, :1945). Every other method also keeps main's path.
    pub(super) fn failed_step_page_method(
        &mut self,
        st: &St,
        test_call: bool,
        name: PageMethod,
    ) -> Option<Result<Value, Signal>> {
        if !test_call || !Self::failed_step_on(st) {
            return None;
        }
        use PageMethod::{Expand, First, GoToKey, GoToRecord, Last, New, Next, Previous};
        let answer = match name {
            Next | First | Last | Previous | GoToRecord | GoToKey => Ok(Value::Boolean(false)),
            New => self.new_denied_error(st).and_then(Err),
            Expand => Ok(Value::Null),
            _ => return None,
        };
        assume(Assumption::NewLineFailedStepBlank);
        Some(answer)
    }
}
