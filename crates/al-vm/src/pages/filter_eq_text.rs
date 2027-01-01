//! A `TestPage.Filter.SetFilter` text that starts with `=` (`'=1'`, `'=Yes'`, `'=Quote'`): Business Central sets no filter. The
//! filter reads back as it was (empty, or the test's earlier filter on the field) and the rows stay, whether the field has a control
//! on the page or not (corpus:"TP TmpFilter Tests"; al-runner issue 6924). Only the measured shapes take
//! this path (`eq_text_sets_no_filter`). Another text that starts with `=` (also after blanks) on a Boolean, Enum or Option field
//! of a List or Worksheet refuses; a text on another page type or field type keeps the filter `filter.rs` parses. The atoms of an
//! Enum text beyond these cells are `filter_enum_text.rs`'s, which runs first and leaves these cells to this module.
//!
//! The measured cells: a List or Worksheet the test opened with OpenView, or a temporary Worksheet it opened with OpenEdit with
//! `=0` or `=1` on a Boolean field after the calls of one measured scenario (`eq_text_open_edit_cell`, corpus:"WOE Tests"); a
//! Boolean word, an Enum or Option member or a measured ordinal after the `=` (corpus:"TP TmpFilter Tests" and
//! corpus:"WEQ Tests"); the cells are `eq_text_cell`; an earlier filter counts only when the test typed it
//! (`PageState::test_typed_filter`). `eq_text_measured` names the missed fact. Entry point: `eq_text_sets_no_filter` (by
//! `filter.rs`).

use super::filter_enum_text::new_row_of_the_test;
use super::pinned_shape::{NextEnd, PinnedEnd, Reads, TestCall};
use super::validation_left::ValidationLeft;
use super::*;
use al_builtins::assumptions::Assumption;
use al_builtins::filter::FilterExpr;
use al_builtins::page_op::PageMethod;
use al_builtins::value::RtType;
use al_data::TableDef;

/// What a page lets through after the OpenEdit cell of corpus:"WOE Tests": the filter's GetFilter, First, Next and GoToKey
/// (WalkEq corpus:"WOE Tests"/WalkEq, GoToEq corpus:"WOE Tests"/GoToEq), the control reads of the walk, the Fill action's Invoke when it did not come before the
/// filter (BeforeEq corpus:"WOE Tests"/BeforeEq), and Close (corpus:"WOE Tests"/AfterEq, corpus:"WOE Tests"/BeforeEq, corpus:"WOE Tests"/GoToEq).
const OPEN_EDIT_END: PinnedEnd = PinnedEnd {
    reason: "a call of the test on a temporary Worksheet it opened with OpenEdit, after the '=0' or '=1' filter, other than \
             GetFilter, First, Next, GoToKey, a control's value read, one action Invoke or Close (not measured; al-runner issue \
             6924)",
    reads: Reads::Any,
    caption: false,
    part_reads: false,
    one_action: false,
    first_ends: false,
    part_visible: false,
    no_writes: false,
    next: NextEnd::Refused,
    close: true,
    ok: false,
    walk: true,
    set_filter: false,
    part_steps: &[],
    reopen: false,
    steps_assumption: None,
};

const HIST_END_REASON: &str = "a call of the test on a temporary Worksheet it opened with OpenEdit, after the '=0' or '=1' \
                               filter, other than GetFilter, First, Next, GoToKey, a control's value read, Close or SetFilter \
                               with a measured text on an Enum field (not measured; al-runner issue 6924)";

/// The calls after the filter in the `Hist*` walks of corpus:"WOE Tests" (WorksheetOpenEditTemp.al:881-915): those of
/// `OPEN_EDIT_END` without the action, and the next `SetFilter` (corpus:"WOE Tests"/HistPlain_EqText_OpenEdit).
const OPEN_EDIT_HIST_END: PinnedEnd = PinnedEnd {
    reason: HIST_END_REASON,
    set_filter: true,
    ..OPEN_EDIT_END
};

/// The calls after the filter in the cells of corpus PR 2822 and 2669: those of `OPEN_EDIT_HIST_END` and a value read of a
/// FactBox control (`PartExt_*`; `CellCc`).
const EXTENDED_WORKSHEET_END: PinnedEnd = PinnedEnd {
    part_reads: true,
    ..OPEN_EDIT_HIST_END
};

/// `EXTENDED_WORKSHEET_END` behind a trapped Run(): the source may be stored and the test opened nothing, so the refusal
/// names neither.
const TRAPPED_WORKSHEET_END: PinnedEnd = PinnedEnd {
    reason: "a call of the test on a Worksheet that Run() of a page variable opened and Trap() caught, after the '=0' or \
             '=1' filter, other than GetFilter, First, Next, GoToKey, a value read, Close or SetFilter with a measured \
             text on an Enum field (not measured; al-runner issue 6924)",
    ..EXTENDED_WORKSHEET_END
};

/// The properties of the `Hist*` pages of corpus:"WOE Tests" next to the plain ones, with their values.
const HIST_PROPERTIES: [(&str, &str); 5] = [
    ("sourcetabletemporary", "true"),
    ("insertallowed", "false"),
    ("modifyallowed", "true"),
    ("deleteallowed", "false"),
    ("savevalues", "true"),
];

/// The triggers the cells of corpus PR 2669 have on a FactBox (codeunit "WGP Tests").
const FACTBOX_TRIGGERS: [&str; 6] = [
    "onopenpage",
    "onfindrecord",
    "onaftergetrecord",
    "onaftergetcurrrecord",
    "onpagebackgroundtaskcompleted",
    "onpagebackgroundtaskerror",
];

/// The record-read triggers of a page.
const READS: [&str; 4] = [
    "onfindrecord",
    "onnextrecord",
    "onaftergetrecord",
    "onaftergetcurrrecord",
];

/// The Boolean words after the `=` the corpus measured on a List, as written: corpus:"TP TmpFilter Tests"/TempList_Fill_FieldWithoutControl_BooleanTexts
/// (Hidden, no control), corpus:"TP TmpFilter Tests"/TempList_Fill_FieldWithControl_BooleanTexts (Shown, a control), corpus:"TP TmpFilter Tests"/DatabaseList_FieldWithoutControl_BooleanTexts (database list), corpus:"TP TmpFilter Tests"/DatabaseList_FieldWithControl_BooleanTexts.
const LIST_BOOLEAN_WORDS: [&str; 6] = ["1", "0", "Yes", "No", "true", "false"];

/// The Boolean words corpus:"WEQ Tests" measured on the temporary Worksheet (corpus:"WEQ Tests"/TempWorksheet_BooleanWithoutControl_Texts).
const TEMP_WORKSHEET_BOOLEAN_WORDS: [&str; 2] = ["1", "0"];

fn is_temporary_worksheet_word(kind: EqText) -> bool {
    matches!(kind, EqText::Boolean(w) if TEMP_WORKSHEET_BOOLEAN_WORDS.contains(&w))
}

/// The Boolean word corpus:"WEQ Tests" measured on the database Worksheet (corpus:"WEQ Tests"/PhysWorksheet_Texts).
const DATABASE_WORKSHEET_BOOLEAN_WORDS: [&str; 1] = ["1"];

/// The positions of the Enum members corpus:"WEQ Tests" measured on the database Worksheet: Quote and Order (corpus:"WEQ Tests"/PhysWorksheet_Texts).
const DATABASE_WORKSHEET_ENUM_POSITIONS: [usize; 2] = [0, 1];

/// The position of the Option member corpus:"WEQ Tests" measured on the database Worksheet: Order (corpus:"WEQ Tests"/PhysWorksheet_Texts).
const DATABASE_WORKSHEET_OPTION_POSITION: usize = 1;

/// The member count of the Enum and the Option WorksheetEnumEqFilter.al measured (:25-46: Quote, Order, Invoice); the Enum has no
/// enumextension member. An Enum or Option of another size is not measured.
const PROBE_MEMBER_COUNT: usize = 3;

/// The ordinals after the `=` corpus:"WEQ Tests" measured on an Enum, on the temporary Worksheet only (corpus:"WEQ Tests"/TempWorksheet_EnumWithControl_Texts).
const ENUM_ORDINALS: [&str; 2] = ["0", "1"];

/// The ordinal after the `=` corpus:"WEQ Tests" measured on an Option, on the temporary Worksheet and List (corpus:"WEQ Tests"/TempWorksheet_Option_Texts, corpus:"WEQ Tests"/TempList_Option_OtherValues).
const OPTION_ORDINALS: [&str; 1] = ["1"];

/// The text after the `=`, when it has the form of a measured one (`Session::eq_text_kind`).
#[derive(Clone, Copy, PartialEq, Eq)]
enum EqText<'a> {
    Boolean(&'a str),
    /// The name of the Enum member at this position.
    EnumName(usize),
    EnumOrdinal,
    /// The name of the Option member at this index.
    OptionName(usize),
    OptionOrdinal,
    /// A member's name of an Enum or Option that shows captions, or a name that is not one word; `option_first`: the first
    /// member of an Option.
    OtherName {
        option_first: bool,
    },
    /// A member's name or an ordinal of `ENUM_ORDINALS` of an Enum whose ordinals are not its positions (0, 1, 2, ...), or that
    /// does not have `PROBE_MEMBER_COUNT` members, or has an enumextension member; or a member's name or the ordinal 1 of an
    /// Option that does not have `PROBE_MEMBER_COUNT` members. The corpus enum and option are as the probe wrote them
    /// (WorksheetEnumEqFilter.al:25-46).
    UnmeasuredEnum,
    /// The first member's name of an Option that does not have `PROBE_MEMBER_COUNT` members: only the pinned cell of the
    /// temporary List (corpus:"TP TmpFilter Tests"/TempList_FillOne_FirstThenTwoFiltersThenFirst) covers it.
    UnmeasuredOptionFirst,
}

/// What a shape of the rule does on its page (`Session::eq_text_cell`).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum EqCell {
    /// Measured: the text sets no filter. corpus:"TP TmpFilter Tests"; tests/al-language/testpage/filters/
    /// corpus:"WEQ Tests"/TempWorksheet_EnumWithControl_Texts, corpus:"WEQ Tests"/TempWorksheet_EnumWithoutControl_Texts, corpus:"WEQ Tests"/TempWorksheet_Option_Texts, corpus:"WEQ Tests"/TempWorksheet_BooleanWithoutControl_Texts, corpus:"WEQ Tests"/TempWorksheet_ReportedSequence_FirstValue, corpus:"WEQ Tests"/TempWorksheet_ReportedSequence_OtherValue, corpus:"WEQ Tests"/TempWorksheet_BareFilterThenEqFilter, corpus:"WEQ Tests"/TempList_Enum_Texts, corpus:"WEQ Tests"/TempList_Option_OtherValues, corpus:"WEQ Tests"/PhysWorksheet_Texts; on a page the test opened with
    /// OpenEdit, corpus:"WOE Tests"/AfterFill_Eq_OpenEdit, corpus:"WOE Tests"/BeforeFill_Eq_OpenEdit, corpus:"WOE Tests"/GoToKey_Eq_OpenEdit, corpus:"WOE Tests"/AfterFill_Act_OpenEdit, corpus:"WOE Tests"/BeforeFill_Act_OpenEdit, corpus:"WOE Tests"/GoToKey_Act_OpenEdit, corpus:"WOE Tests"/AfterFill_Shown_OpenEdit, corpus:"WOE Tests"/BeforeFill_Shown_OpenEdit,
    /// corpus:"WOE Tests"/GoToKey_Shown_OpenEdit, corpus:"WOE Tests"/AfterFill_Open_OpenEdit, corpus:"WOE Tests"/GoToKey_Open_OpenEdit.
    Pinned,
    /// Not measured, for this reason: refused.
    Unmeasured(&'static str),
}

impl Session {
    /// Whether `text` on the field at `pos` of `table` is a filter text Business Central drops on page `st`.
    ///
    /// The rule's neighborhood is a text that starts with `=`, after any blanks, on a Boolean, Enum or Option field of a List or
    /// Worksheet page: the probe found the text dropped on every such shape it measured (the file header of corpus:"WEQ Tests"), so main's
    /// filter is not an answer there. In it, a measured cell (`eq_text_measured`) sets no filter and every other shape refuses. A text on
    /// another page type or field type keeps the filter `filter.rs` parses.
    pub(super) fn eq_text_sets_no_filter(
        &self,
        st: &St,
        rec: &Rec,
        table: &TableDef,
        pos: usize,
        text: &str,
    ) -> Result<bool, Signal> {
        if !text.trim_start().starts_with('=') {
            return Ok(false);
        }
        let list = self.is_list_page(st);
        let worksheet =
            self.engine.object_facts[st.borrow().object as usize].page_type == Some(al_ir::PageType::Worksheet);
        let measured_field = matches!(
            table.fields[pos].ty,
            RtType::Boolean | RtType::Option(_) | RtType::Enum(_)
        );
        if !((list || worksheet) && measured_field) {
            return Ok(false);
        }
        // The probes wrote every text with the `=` first (corpus:"WEQ Tests"/TempWorksheet_EnumWithControl_Texts, corpus:"WEQ Tests"/PhysWorksheet_Texts;
        // corpus:"TP TmpFilter Tests"/TempList_Fill_FieldWithoutControl_BooleanTexts, corpus:"TP TmpFilter Tests"/TempList_Fill_FieldWithControl_BooleanTexts): a blank before it is in the neighborhood and not measured.
        let cell = match text.strip_prefix('=') {
            Some(rest) => self.eq_text_measured(st, rec, table, pos, rest, list),
            None => EqCell::Unmeasured("with a blank before the '=' (only a text with the '=' first is measured)"),
        };
        match cell {
            EqCell::Pinned => Ok(true),
            EqCell::Unmeasured(why) => Err(Signal::unsupported(format!(
                "TestPage.Filter.SetFilter: the text '{text}' on a {} page over a {} table {why} (Business Central sets no \
                 filter for a text that starts with '=' on every shape the corpus measured; this shape is not measured; \
                 al-runner issue 6924)",
                if list { "List" } else { "Worksheet" },
                if rec.borrow().temporary {
                    "temporary"
                } else {
                    "database"
                },
            ))),
        }
    }

    /// The cell of the text after the `=` (`rest`) on a List (`list`) or Worksheet `st`. Every fact is required as the corpus
    /// measured it:
    /// - the page opened by the test's own `OpenView` (corpus:"TP TmpFilter Tests"/TempCase, corpus:"TP TmpFilter Tests"/PhysCase, corpus:"TP TmpFilter Tests"/TempList_FillOne_FirstThenTwoFiltersThenFirst, corpus:"TP TmpFilter Tests"/TempList_Fill_FirstThenTwoFiltersThenFirst;
    ///   corpus:"WEQ Tests"/WsCase, corpus:"WEQ Tests"/ListCase, corpus:"WEQ Tests"/PhysCase), at the top level (not a part, not a page AL code ran); or by its own
    ///   `OpenEdit` in the one cell `eq_text_open_edit_cell` covers;
    /// - the text after the `=`, exactly as written (`eq_text_kind`), and the page and source table it was measured on
    ///   (`eq_text_cell`);
    /// - no filter of group 0 on the field yet; or, on the temporary Worksheet with an Enum member's name, the test's own filter
    ///   typed as a member's name (corpus:"WEQ Tests"/TempWorksheet_BareFilterThenEqFilter: `Order`, then `=Quote` and `=Invoice` keep `Order`), which
    ///   stays.
    pub(super) fn eq_text_measured(
        &self,
        st: &St,
        rec: &Rec,
        table: &TableDef,
        pos: usize,
        rest: &str,
        list: bool,
    ) -> EqCell {
        let (open_view, open_edit) = {
            let s = st.borrow();
            (s.test_open_view(), s.test_open_edit())
        };
        let kind = self.eq_text_kind(table, pos, rest);
        let temporary = rec.borrow().temporary;
        let unfiltered = rec.borrow().filters.iter().all(|f| !(f.field == pos && f.group == 0));
        if !open_view && !open_edit {
            // Any filter on the field stays (corpus PR 3128 "XA R3 WFM Tests"/Kept_*). On a stored source only a Boolean field
            // is measured (RowStored_*).
            let value = match table.fields[pos].ty {
                RtType::Boolean => kind.is_some_and(is_temporary_worksheet_word),
                _ => temporary && self.enum_trapped_ordinal(st, rec, table, pos, rest),
            };
            if !list && value && st.borrow().trapped_variable_run_edit() && self.eq_text_extended_cell(st, rec) {
                return EqCell::Pinned;
            }
            return EqCell::Unmeasured(
                "that the test did not open with its own OpenView or OpenEdit and that is not the measured trapped Run() \
                 (=0 or =1 on a Boolean field, an ordinal on an Enum field of a temporary table; Run() of a Page variable in \
                 Edit mode, with at most one SetTableView and one SetRecord before it)",
            );
        }
        let Some(kind) = kind else {
            return EqCell::Unmeasured(
                "whose text after the '=' is not a measured Boolean word, member name or ordinal",
            );
        };
        if open_edit {
            return self.eq_text_open_edit_cell(st, rec, list, temporary, unfiltered, kind);
        }
        if unfiltered {
            return Self::eq_text_cell(list, temporary, kind);
        }
        let earlier_name = {
            let s = st.borrow();
            let r = rec.borrow();
            s.test_typed_filter(&r, pos)
                .is_some_and(|t| matches!(self.eq_text_kind(table, pos, t), Some(EqText::EnumName(_))))
        };
        if !list && temporary && matches!(kind, EqText::EnumName(_)) && earlier_name {
            return EqCell::Pinned;
        }
        EqCell::Unmeasured(
            "after a filter on the field (only the test's own Enum member name, then an Enum member name, on a temporary \
             Worksheet is measured)",
        )
    }

    /// The cell corpus:"WOE Tests" measured on a page the test opened with its own `OpenEdit`: a Worksheet over a temporary
    /// table, the Boolean field IsHist, no earlier filter on the field, the text `=0` or `=1`, and one of three scenarios, tried
    /// in this order, whose later calls are the only ones let through:
    /// - the walks: no call before the filter or one action Invoke, on a page of `eq_text_open_edit_page` (`OPEN_EDIT_END`);
    /// - the `Hist*` sequence, not on a new row of the test: the calls of `eq_text_hist_calls` on a page of `eq_text_hist_page`
    ///   (`OPEN_EDIT_HIST_END`);
    /// - not on a new row of the test: the calls of `eq_text_extended_calls` on a page of `eq_text_extended_page`
    ///   (`EXTENDED_WORKSHEET_END`, an assumption).
    fn eq_text_open_edit_cell(
        &self,
        st: &St,
        rec: &Rec,
        list: bool,
        temporary: bool,
        unfiltered: bool,
        kind: EqText,
    ) -> EqCell {
        if list || !temporary || !unfiltered || !is_temporary_worksheet_word(kind) {
            return EqCell::Unmeasured(
                "that the test opened with OpenEdit (only the Boolean words 0 and 1 on a temporary Worksheet, with no earlier \
                 filter on the field, are measured there)",
            );
        }
        // Main's cell goes first: its pages and calls also fit the extended Worksheet path, whose pass is a flagged one.
        let page = self.eq_text_open_edit_page(st, rec);
        if let Some(action) = page
            && let Some(action_before) = Self::eq_text_open_edit_calls(st, action)
        {
            st.borrow_mut().pinned_end = Some(PinnedEnd {
                one_action: action && !action_before,
                ..OPEN_EDIT_END
            });
            return EqCell::Pinned;
        }
        let new_row = new_row_of_the_test(st);
        if !new_row && self.eq_text_hist_calls(st) && self.eq_text_hist_page(st, rec) {
            st.borrow_mut().pinned_end = Some(OPEN_EDIT_HIST_END);
            return EqCell::Pinned;
        }
        if self.eq_text_extended_cell(st, rec) {
            return EqCell::Pinned;
        }
        EqCell::Unmeasured(match page {
            None => {
                "that the test opened with OpenEdit, on a page whose triggers, properties, controls or source table no cell of \
                 WorksheetOpenEditTemp.al has"
            }
            Some(_) => {
                "that the test opened with OpenEdit, after test calls on the page no cell of WorksheetOpenEditTemp.al makes \
                 before the filter (only none, or one action Invoke)"
            }
        })
    }

    /// The extended Worksheet of `eq_text_extended_page`, not on a new row of the test, after the calls of
    /// `eq_text_extended_calls`: served, as an assumption, with `EXTENDED_WORKSHEET_END`.
    fn eq_text_extended_cell(&self, st: &St, rec: &Rec) -> bool {
        let fits = !new_row_of_the_test(st) && self.eq_text_extended_calls(st) && self.eq_text_extended_page(st, rec);
        if fits {
            al_builtins::assumptions::assume(Assumption::TestfilterEqTextExtendedWorksheet);
            let trapped = st.borrow().trapped_variable_run_edit();
            let end = if trapped {
                TRAPPED_WORKSHEET_END
            } else {
                EXTENDED_WORKSHEET_END
            };
            st.borrow_mut().pinned_end = Some(end);
        }
        fits
    }

    /// What GetFilter reads for a filter that AL code set on a Boolean or Enum field of a trapped Worksheet, temporary or
    /// stored, before and after a '=' text: numbers for one value, `<>` and a range (corpus PR 3128 "XA R3 WFM
    /// Tests"/Kept_True_Bool, Kept_Text_Bool, Kept_NotEqual_Bool, Kept_Range_Bool; "XA R4F Tests"/
    /// GetFilter_S_Procedure_Value, GetFilter_S_Procedure_NotEqual, GetFilter_S_Procedure_SetByNameWithText), words for a
    /// list, empty for an empty caption in it (GetFilter_T_Procedure_List). `None`: the read of any other filter.
    pub(super) fn trapped_kept_read(
        &self,
        st: &St,
        rec: &Rec,
        filter: &al_builtins::filter::FieldFilter,
    ) -> Option<(String, Assumption)> {
        let s = st.borrow();
        let r = rec.borrow();
        let worksheet = self.engine.object_facts[s.object as usize].page_type == Some(al_ir::PageType::Worksheet);
        if !worksheet
            || filter.group != 0
            || !s.trapped_variable_run_edit()
            || s.test_typed_filter(&r, filter.field).is_some()
        {
            return None;
        }
        let number = |b: &bool| u8::from(*b);
        let text = match &filter.expr {
            FilterExpr::Eq(Value::Boolean(b)) => number(b).to_string(),
            // A text with one Enum member (Kept_Text_Enum).
            FilterExpr::Eq(Value::Enum(_, ordinal)) => ordinal.to_string(),
            FilterExpr::Ne(Value::Boolean(b)) => format!("<>{}", number(b)),
            FilterExpr::Range(Some(Value::Boolean(a)), Some(Value::Boolean(b))) if a == b => number(a).to_string(),
            FilterExpr::Range(Some(Value::Boolean(a)), Some(Value::Boolean(b))) => {
                format!("{}..{}", number(a), number(b))
            }
            FilterExpr::Or(of) => self.enum_list_with_empty_caption(of)?,
            _ => return None,
        };
        Some((text, Assumption::TestfilterEqTextExtendedWorksheet))
    }

    /// The next `SetFilter` of a `Hist*` walk is one of the measured ones (`enum_text_after_hist`;
    /// corpus:"WOE Tests"/HistPlain_EqText_OpenEdit sends `=C`, then `<>C`): every other one refuses.
    pub(super) fn eq_text_hist_next_filter(&self, st: &St, ty: &RtType, text: &str) -> Result<(), Signal> {
        let end = st.borrow().pinned_end.filter(|e| e.set_filter);
        match end {
            Some(end) if !self.enum_text_after_hist(ty, text) => Err(Signal::unsupported(format!(
                "TestPage.Filter.SetFilter: {}",
                end.reason
            ))),
            _ => Ok(()),
        }
    }

    /// Whether the test's calls before the filter are those of the `Hist*` tests (WorksheetOpenEditTemp.al:881-915,
    /// :1104-1141): values set on controls bound to page variables, one action Invoke, First, then reads of values only.
    fn eq_text_hist_calls(&self, st: &St) -> bool {
        let Some(calls) = Self::test_calls_all_succeeded(st) else {
            return false;
        };
        let [
            before @ ..,
            TestCall::Page(PageMethod::Filter),
            TestCall::Other(PageMethod::SetFilter),
        ] = calls.as_slice()
        else {
            return false;
        };
        let writes = before.iter().take_while(|c| self.writes_page_variable(st, **c)).count();
        matches!(&before[writes..], [TestCall::Other(PageMethod::Invoke), TestCall::Page(PageMethod::First), reads @ ..]
            if reads.iter().all(|c| *c == TestCall::Read))
    }

    /// Whether `call` sets the value of a control of `st` bound to a page variable, or to an element of a page array
    /// (`DocFilter[2]`, WorksheetOpenEditTemp.al:1565), which lowers to an expression.
    fn writes_page_variable(&self, st: &St, call: TestCall) -> bool {
        let TestCall::Write(i) = call else { return false };
        let engine = self.engine();
        let binding = page_of(&engine, st).controls.get(i).map(|c| &c.binding);
        matches!(binding, Some(ir::Binding::Var(_) | ir::Binding::Expr(_)))
    }

    /// Whether `call` sets the value of a control that a page extension adds, bound to a variable of the extension of a
    /// measured type (`measured_extension_variable`), on a page with InsertAllowed = false.
    fn writes_extension_variable(&self, st: &St, call: TestCall) -> bool {
        let TestCall::Write(i) = call else { return false };
        let engine = self.engine();
        let control = page_of(&engine, st).controls.get(i);
        control.is_some_and(|c| measured_extension_variable(&engine.program, c))
            && insert_denied(&engine, st.borrow().object as usize)
    }

    /// Whether the test's calls before the filter are steps of the cells of corpus PR 2822, 2669, 2923 and of the `Hist*` tests:
    /// values set on controls bound to page variables, one action Invoke, then First, GoToKey, reads of the filter and values of
    /// `writes_extension_variable`; value reads of the page and of its FactBoxes anywhere. Each call succeeded. No cell sets another filter before the Boolean one.
    fn eq_text_extended_calls(&self, st: &St) -> bool {
        let calls: Vec<TestCall> = {
            let s = st.borrow();
            let read = |c: &TestCall| *c == TestCall::Read;
            let Some((_, earlier)) = s.tree_calls.split_last() else {
                return false;
            };
            if s.host.is_some()
                || s.tree_calls_unknown
                || earlier
                    .iter()
                    .any(|c| c.no || c.failed || (c.part.is_some() && !read(&c.call)))
            {
                return false;
            }
            earlier.iter().map(|c| c.call).filter(|c| !read(c)).collect()
        };
        let writes = calls.iter().take_while(|c| self.writes_page_variable(st, **c)).count();
        let step = |c: &TestCall| {
            matches!(
                c,
                TestCall::Page(PageMethod::First | PageMethod::GoToKey | PageMethod::Filter)
                    | TestCall::Other(PageMethod::GetFilter)
            ) || self.writes_extension_variable(st, *c)
        };
        // Such a write is served only while the runner's page is BC's after the validations (`validation_left.rs`).
        let unserved = st.borrow().validation_left == ValidationLeft::Unserved;
        let invoke = TestCall::Other(PageMethod::Invoke);
        let steps = &calls[writes..];
        let extension_write = steps.iter().any(|c| self.writes_extension_variable(st, *c));
        if unserved && extension_write {
            return false;
        }
        if matches!(steps, [first, rest @ ..] if *first == invoke && rest.iter().all(step)) {
            return true;
        }
        if writes > 0 || extension_write {
            return false;
        }
        // Behind a trapped Run() an action may also run later or not at all (corpus PR 3128 "XA R3 WFM Tests"/
        // Kept_Replaced_Bool, RowTemp_*); on a page the test opened without OnOpenPage the text may be the first call, after
        // the `P.Filter` it is typed on (NewEmpty_*_Edit).
        if st.borrow().trapped_variable_run_edit() {
            steps.iter().all(|c| *c == invoke || step(c))
        } else {
            steps.iter().all(|c| *c == TestCall::Page(PageMethod::Filter))
                && !self.declares_or_ext_declares(st, "onopenpage")
        }
    }

    /// Whether page `st` with Rec `rec` is as the Worksheets of corpus PR 2822 (`HxfXaObjects.al`, extended by
    /// `HxfXbExtensions.al`) and 2669 (`WorksheetFactBoxAfterFilterFixtures.al`):
    /// - no page trigger of its own but OnOpenPage, and the properties of the `Hist*` pages (`hist_properties`);
    /// - extensions, subscribers and FactBoxes as `extended_reads_measured` lists them; no TestPage rule ran before (no
    ///   `pinned_end`);
    /// - every control property a literal, or on a page with InsertAllowed = false a Visible of `shown_by_extension_variable`;
    /// - a normal source table, with its own table triggers and table extensions or without, no field trigger, no subscriber.
    fn eq_text_extended_page(&self, st: &St, rec: &Rec) -> bool {
        // A stored source only behind a trapped Run() (corpus PR 3128 "XA R3 WFM Tests"/RowStored_*).
        let source = match rec.borrow().temporary {
            true => self.hist_properties(st),
            false => st.borrow().trapped_variable_run_edit() && self.stored_hist_properties(st),
        };
        if st.borrow().pinned_end.is_some() || !source || !self.unwatched_reads(st, true) {
            return false;
        }
        let engine = self.engine();
        let page = page_of(&engine, st);
        let table = rec.borrow().table as usize;
        let no_insert = insert_denied(&engine, st.borrow().object as usize);
        let measured = |c: &ir::Control, (n, v): &(String, ir::PropVal)| {
            matches!(v, ir::PropVal::Lit(_))
                || (no_insert && n == "visible" && shown_by_extension_variable(&engine.program, c, v))
        };
        // Corpus PR 2919 "XA HXS Tests" `ValModify_EqZero_Once`.
        let validated_after = |c: &ir::Control| {
            c.ext_triggers.is_empty() || (no_insert && c.ext_triggers.iter().all(|(n, ..)| n == "onaftervalidate"))
        };
        // Behind a trapped Run(), a page that allows inserts has no FactBox: BC runs no FactBox trigger at the text there, the
        // read the page makes here would (cell `W_SFbIns_Rows` of a standalone run, corpus PR 3128; main refuses it).
        if !no_insert && st.borrow().trapped_variable_run_edit() && page.controls.iter().any(|c| c.part_page.is_some())
        {
            return false;
        }
        // OnNewRecord: the text runs it again on an empty page only (corpus PR 3128 "XA R3 WFM Tests"/New_*, NewEmpty_*).
        page.triggers
            .iter()
            .all(|(n, _)| n == "onopenpage" || n == "onnewrecord")
            && page
                .controls
                .iter()
                .all(|c| validated_after(c) && c.props.iter().all(|p| measured(c, p)))
            && matches!(
                engine.object_facts[table].table_type,
                None | Some(al_ir::TableType::Normal)
            )
            && engine.program.objects[table]
                .routines
                .iter()
                .all(|r| !r.is_trigger || r.field.is_none())
            && !engine.events.any_subscriber_of(table)
    }

    /// Whether a '=' filter on page `st` can ask what its validations left (`validation_left.rs`): both askers,
    /// `extended_reads_measured` and `eq_text_extended_calls`, want InsertAllowed = false and a subscriber to the page or a
    /// write of `writes_extension_variable`.
    pub(super) fn validation_state_read(&self, st: &St) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        insert_denied(&engine, object)
            && (engine.events.any_subscriber_of(object)
                || page_of(&engine, st)
                    .controls
                    .iter()
                    .any(|c| measured_extension_variable(&engine.program, c)))
    }

    /// Whether the reads of page `st` after a dropped text are those of a measured page:
    /// - an extension of the page declares no trigger but OnOpenPage (corpus PR 2822 `CtlExt_*`; `TrigExt_*` also has
    ///   OnAfterGetRecord and OnAfterGetCurrRecord, whose number of runs after a filter is wrong here: al-runner issue 8230);
    /// - a FactBox declares no trigger outside `FACTBOX_TRIGGERS` (corpus PR 2669), an extension of it none but
    ///   OnAfterGetCurrRecord (corpus PR 2822 `PartExt_*`) and, on a host with InsertAllowed = false, OnOpenPage (corpus PR 2870
    ///   `TestFilter_SetFilter_PartOpen*`; on a FactBox without a read trigger: corpus PR 2919 `Quiet_*`);
    /// - an event subscriber of the page, static or `Manual`, on a host with InsertAllowed = false, listens to an event of
    ///   `events_outside_filters` (`SetFilter` raises none of them: corpus PR 2870 `TestFilter_SetFilter_SubEvent*`, corpus PR 2919
    ///   "XA HXS Tests", corpus PR 2923 "XA HXE Tests"); no event subscriber of a FactBox. A page whose subscribers are static
    ///   and listen only to its own events is served whatever a validation did; any other one only while the
    ///   validations left the runner's page as BC's (`validation_left.rs`).
    pub(super) fn extended_reads_measured(&self, st: &St) -> bool {
        self.unwatched_reads(st, false)
    }

    /// `extended_reads_measured`; with `inserts`, a page that allows inserts may have static subscribers to its own events too,
    /// and a local event of the page that no code raises counts (a Boolean or trapped '=' text: corpus PR 3128 "XA R3 WFM Tests"/New_InsSub_Edit, New_InsSub_Trap).
    pub(super) fn unwatched_reads(&self, st: &St, inserts: bool) -> bool {
        let engine = self.engine();
        let within =
            |page: &ir::Page, names: &[&str]| page.ext_triggers.iter().all(|(n, ..)| names.contains(&n.as_str()));
        let object = st.borrow().object as usize;
        let no_insert = insert_denied(&engine, object);
        let part_ext_triggers: &[&str] = match no_insert {
            true => &["onaftergetcurrrecord", "onopenpage"],
            false => &["onaftergetcurrrecord"],
        };
        let page_as_bc = st.borrow().validation_left != ValidationLeft::Unserved;
        let events_no_filter_raises = || {
            let outside = super::event_raise_sites::events_outside_filters(&engine, object);
            let own = if inserts {
                &outside.own_or_unraised
            } else {
                &outside.own
            };
            let own: Vec<&str> = own.iter().map(String::as_str).collect();
            let all: Vec<&str> = outside.all.iter().map(String::as_str).collect();
            engine.events.only_subscribed_to(object, &own, |s| !s.manual)
                || (no_insert && page_as_bc && engine.events.only_subscribed_to(object, &all, |_| true))
        };
        let host = page_of(&engine, st);
        let mut parts = host.controls.iter().filter_map(|c| c.part_page);
        within(host, &["onopenpage"])
            && (!engine.events.any_subscriber_of(object) || ((no_insert || inserts) && events_no_filter_raises()))
            && parts.all(|p| {
                let page = engine.program.objects[p].page.as_ref();
                !engine.events.any_subscriber_of(p)
                    && page.is_some_and(|page| {
                        within(page, part_ext_triggers)
                            && page
                                .triggers
                                .iter()
                                .all(|(n, _)| FACTBOX_TRIGGERS.contains(&n.as_str()))
                    })
            })
    }

    /// Whether page `st` declares no property but the plain ones, SourceTableTemporary = true, and of InsertAllowed,
    /// ModifyAllowed, DeleteAllowed and SaveValues only the values of the `Hist*` pages (WorksheetOpenEditTemp.al:1467-1900).
    fn hist_properties(&self, st: &St) -> bool {
        self.hist_property_values(st, true)
    }

    /// `hist_properties` of a page over a stored table: no SourceTableTemporary.
    fn stored_hist_properties(&self, st: &St) -> bool {
        self.hist_property_values(st, false)
    }

    fn hist_property_values(&self, st: &St, temporary: bool) -> bool {
        let engine = self.engine();
        let object = &engine.program.objects[st.borrow().object as usize];
        let names = HIST_PROPERTIES.map(|(n, _)| n);
        let value = |name: &str| {
            let found = object.properties.iter().find(|(k, _)| k.eq_ignore_ascii_case(name));
            found.map(|(_, v)| v.trim().to_ascii_lowercase())
        };
        super::pinned_shape::properties_within(&engine, st.borrow().object as usize, &names)
            && value("sourcetabletemporary").is_some() == temporary
            && HIST_PROPERTIES
                .iter()
                .all(|(n, v)| value(n).is_none_or(|set| set == *v))
    }

    /// Whether page `st` with Rec `rec` is as the five `Hist*` pages of corpus:"WOE Tests" (WorksheetOpenEditTemp.al:1467-1900),
    /// which vary properties, controls, parts, actions and OnOpenPage:
    /// - no page trigger but OnOpenPage; no property but the plain ones, SourceTableTemporary = true, and of InsertAllowed,
    ///   ModifyAllowed, DeleteAllowed and SaveValues only the values of those pages; no extension, no subscriber;
    /// - nothing sees the reads after the filter (`rereads_unseen`), and no TestPage rule ran before (no `pinned_end`);
    /// - the source table a normal table without triggers, extensions or subscribers.
    fn eq_text_hist_page(&self, st: &St, rec: &Rec) -> bool {
        let names = HIST_PROPERTIES.map(|(n, _)| n);
        if st.borrow().pinned_end.is_some()
            || !self.hist_properties(st)
            || !self.page_declares_within(st, &["onopenpage"], &names)
            || !self.rereads_unseen(st)
        {
            return false;
        }
        let engine = self.engine();
        let table = rec.borrow().table as usize;
        let normal = matches!(
            engine.object_facts[table].table_type,
            None | Some(al_ir::TableType::Normal)
        );
        drop(engine);
        normal && self.table_runs_no_trigger(table)
    }

    /// Whether page `st` with Rec `rec` is a page of corpus:"WOE Tests", and `Some(true)` when it has the Fill action:
    /// - no page trigger and one action whose only trigger is OnAction (WEQ Temp Worksheet, WorksheetEnumEqFilter.al:79-125;
    ///   WOE Temp WS Act and WOE Temp WS Shown, :20-59, :90-129), or OnOpenPage and no action (WOE Temp WS Open, :61-88);
    /// - no property but the plain ones, SourceTableTemporary = true and Editable = false or not set (:24;
    ///   corpus:page:"WEQ Temp Worksheet"); no extension, no subscriber (`page_declares_within`);
    /// - controls that are repeaters, groups, fields of Rec without a trigger, and that action (`controls_are_rec_fields`);
    /// - no TestPage rule ran before (no `pinned_end`);
    /// - the source table a normal table (WEQ Row has no TableType) without triggers, extensions or subscribers.
    fn eq_text_open_edit_page(&self, st: &St, rec: &Rec) -> Option<bool> {
        if st.borrow().pinned_end.is_some()
            || !self.page_declares_within(st, &["onopenpage"], &["sourcetabletemporary", "editable"])
            || !self.controls_are_rec_fields(st, true)
        {
            return None;
        }
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        let actions = page
            .controls
            .iter()
            .filter(|c| c.kind == ir::ControlKind::Action)
            .count();
        let open_page = matches!(page.triggers.as_slice(), [(n, _)] if n == "onopenpage");
        let shape = match (page.triggers.is_empty(), open_page, actions) {
            (true, false, 1) => true,
            (false, true, 0) => false,
            _ => return None,
        };
        let prop = |name: &str| {
            engine.program.objects[object]
                .properties
                .iter()
                .find(|(k, _)| k.eq_ignore_ascii_case(name))
                .map(|(_, v)| v.trim().to_ascii_lowercase())
        };
        let props = prop("SourceTableTemporary").as_deref() == Some("true")
            && prop("Editable").as_deref().is_none_or(|v| v == "false");
        let table = rec.borrow().table as usize;
        let normal = matches!(
            engine.object_facts[table].table_type,
            None | Some(al_ir::TableType::Normal)
        );
        drop(engine);
        (props && normal && self.table_runs_no_trigger(table)).then_some(shape)
    }

    /// The test's calls on page `st` before this SetFilter, as WorksheetOpenEditTemp.al makes them, read with their outcomes
    /// (`test_calls_all_succeeded`): none (BeforeEq :198-203, and the page that fills in OnOpenPage), or one `Invoke` of the
    /// Fill action (`action`; AfterEq :179-184, GoToEq :219-225). `Some(true)`: the Invoke came before.
    fn eq_text_open_edit_calls(st: &St, action: bool) -> Option<bool> {
        // `P.Filter` is a call of the page, then `SetFilter` one of the filter.
        let filter_set = |filter: &TestCall, set: &TestCall| {
            *filter == TestCall::Page(PageMethod::Filter) && *set == TestCall::Other(PageMethod::SetFilter)
        };
        let calls = Self::test_calls_all_succeeded(st)?;
        match calls.as_slice() {
            [filter, set] if filter_set(filter, set) => Some(false),
            [TestCall::Other(PageMethod::Invoke), filter, set] if action && filter_set(filter, set) => Some(true),
            _ => None,
        }
    }

    /// Whether nothing sees the reads of page `st` after a filter: neither the page nor a part of it declares a record-read
    /// trigger, and none has an extension or an event subscriber (corpus:"WOE Tests"/HistPlain_EqText_OpenEdit; with a FactBox
    /// without a trigger, corpus:"WOE Tests"/HistCtls_EqText_OpenEdit).
    pub(super) fn rereads_unseen(&self, st: &St) -> bool {
        Self::reads_no_trigger(page_of(&self.engine(), st)) && self.only_page_triggers_see_reads(st)
    }

    /// Whether the only triggers that see the reads of page `st` after a filter are the page's own: no extension and no
    /// event subscriber on the page or a part of it, and no part declares a record-read trigger (corpus PR 2713 `G4_*`).
    pub(super) fn only_page_triggers_see_reads(&self, st: &St) -> bool {
        let engine = self.engine();
        let mut parts = page_of(&engine, st).controls.iter().filter_map(|c| c.part_page);
        self.unextended_unsubscribed(st)
            && parts.all(|p| {
                let page = engine.program.objects[p].page.as_ref();
                !engine.events.any_subscriber_of(p)
                    && page.is_some_and(|page| page.extensions.is_empty() && Self::reads_no_trigger(page))
            })
    }

    /// Whether `page` declares no record-read trigger of its own.
    pub(super) fn reads_no_trigger(page: &ir::Page) -> bool {
        page.triggers.iter().all(|(n, _)| !READS.contains(&n.as_str()))
    }

    /// The measured cells of a text `kind` on a List (`list`) or Worksheet over a temporary or database table, with no earlier
    /// filter on the field.
    fn eq_text_cell(list: bool, temporary: bool, kind: EqText) -> EqCell {
        const DATABASE_LIST: &str = "with a member name or ordinal (only the Boolean words are measured there)";
        const DATABASE_WORKSHEET: &str = "with a text other than the Enum members at the positions 0 and 1 (ordinals equal to \
                                          positions), the Option member at position 1, or the Boolean word 1";
        const CAPTIONS: &str =
            "with a member name of an Enum or Option that shows captions, or a name of more than one word";
        const SIZE: &str = "with a member of an Enum or Option that does not have the measured 3 members at the positions \
                            0-2 (Enum ordinals equal to positions, no enumextension member)";
        match (list, temporary, kind) {
            // corpus:"TP TmpFilter Tests"/TempList_Fill_FieldWithoutControl_BooleanTexts, corpus:"TP TmpFilter Tests"/TempList_Fill_FieldWithControl_BooleanTexts (temporary), corpus:"TP TmpFilter Tests"/DatabaseList_FieldWithoutControl_BooleanTexts, corpus:"TP TmpFilter Tests"/DatabaseList_FieldWithControl_BooleanTexts (database).
            (true, _, EqText::Boolean(w)) if LIST_BOOLEAN_WORDS.contains(&w) => EqCell::Pinned,
            // corpus:"TP TmpFilter Tests"/TempList_FillOne_FirstThenTwoFiltersThenFirst `'=Quote'`, the first of `Quote,"Order"` (corpus:table:"TP TmpFilter Row").
            (true, true, EqText::OptionName(0) | EqText::UnmeasuredOptionFirst) => EqCell::Pinned,
            // corpus:"WEQ Tests"/TempList_Enum_Texts (Enum names), corpus:"WEQ Tests"/TempList_Option_OtherValues (Option names), corpus:"WEQ Tests"/TempList_Option_OtherValues#'=1' (`=1`).
            (true, true, EqText::EnumName(_) | EqText::OptionName(_) | EqText::OptionOrdinal) => EqCell::Pinned,
            (true, true, EqText::EnumOrdinal) => {
                EqCell::Unmeasured("with an Enum ordinal (measured on the Worksheet only)")
            }
            (true, false, _) => EqCell::Unmeasured(DATABASE_LIST),
            // corpus:"WEQ Tests"/TempWorksheet_EnumWithControl_Texts (Enum), corpus:"WEQ Tests"/TempWorksheet_EnumWithoutControl_Texts (Enum without a control), corpus:"WEQ Tests"/TempWorksheet_Option_Texts (Option), corpus:"WEQ Tests"/TempWorksheet_BooleanWithoutControl_Texts (Boolean).
            (false, true, EqText::Boolean(w)) if TEMP_WORKSHEET_BOOLEAN_WORDS.contains(&w) => EqCell::Pinned,
            (
                false,
                true,
                EqText::EnumName(_) | EqText::EnumOrdinal | EqText::OptionName(_) | EqText::OptionOrdinal,
            ) => EqCell::Pinned,
            (_, true, EqText::Boolean(_)) => EqCell::Unmeasured("with a Boolean word not measured on this page"),
            // corpus:"WEQ Tests"/PhysWorksheet_Texts (Enum `=Quote`, `=Order`), corpus:"WEQ Tests"/PhysWorksheet_Texts (Option `=Order`), corpus:"WEQ Tests"/PhysWorksheet_Texts (`=1`).
            (false, false, EqText::Boolean(w)) if DATABASE_WORKSHEET_BOOLEAN_WORDS.contains(&w) => EqCell::Pinned,
            (false, false, EqText::EnumName(i)) if DATABASE_WORKSHEET_ENUM_POSITIONS.contains(&i) => EqCell::Pinned,
            (false, false, EqText::OptionName(i)) if i == DATABASE_WORKSHEET_OPTION_POSITION => EqCell::Pinned,
            (_, _, EqText::OtherName { .. }) => EqCell::Unmeasured(CAPTIONS),
            (_, true, EqText::UnmeasuredEnum | EqText::UnmeasuredOptionFirst) => EqCell::Unmeasured(SIZE),
            (false, false, _) => EqCell::Unmeasured(DATABASE_WORKSHEET),
        }
    }

    /// The text after the `=` (`rest`) on the field at `pos`, when it has the form of a measured one: a Boolean word; the name of
    /// a member of an Enum or Option that shows its names (no Caption, CaptionML, OptionCaption or OptionCaptionML; the corpus
    /// enum and option have none: WorksheetEnumEqFilter.al:25-46, corpus:table:"TP TmpFilter Row"), written as one word of
    /// letters and digits (Quote, Order, Invoice); or an ordinal of `ENUM_ORDINALS` or `OPTION_ORDINALS`. Another member's name
    /// is `OtherName`; a name or ordinal of an Enum whose ordinals are not its positions is `UnmeasuredEnum`.
    fn eq_text_kind<'a>(&self, table: &TableDef, pos: usize, rest: &'a str) -> Option<EqText<'a>> {
        let one_word = !rest.is_empty() && rest.chars().all(|c| c.is_ascii_alphanumeric());
        match &table.fields[pos].ty {
            RtType::Boolean => LIST_BOOLEAN_WORDS.contains(&rest).then_some(EqText::Boolean(rest)),
            RtType::Option(members) if self.option_without_captions(table, pos) => {
                let sized = members.len() == PROBE_MEMBER_COUNT;
                match members.iter().position(|m| m.as_str() == rest) {
                    Some(i) if one_word && sized => Some(EqText::OptionName(i)),
                    Some(0) if one_word => Some(EqText::UnmeasuredOptionFirst),
                    Some(_) if one_word => Some(EqText::UnmeasuredEnum),
                    Some(i) => Some(EqText::OtherName { option_first: i == 0 }),
                    None => OPTION_ORDINALS.contains(&rest).then_some(if sized {
                        EqText::OptionOrdinal
                    } else {
                        EqText::UnmeasuredEnum
                    }),
                }
            }
            RtType::Option(members) => members
                .iter()
                .position(|m| m.as_str() == rest)
                .map(|i| EqText::OtherName { option_first: i == 0 }),
            RtType::Enum(id) => {
                let object = &self.engine.program.objects[*id as usize];
                let names_shown = object.enum_captions.is_empty() && object.enum_captions_ml.is_empty();
                let extended = self.engine.program.objects.enum_extended(*id as usize);
                let positional = !extended
                    && object.enum_values.len() == PROBE_MEMBER_COUNT
                    && object
                        .enum_values
                        .iter()
                        .enumerate()
                        .all(|(i, (o, _))| usize::try_from(*o) == Ok(i));
                if let Some(i) = object.enum_values.iter().position(|(_, n)| n.as_str() == rest) {
                    Some(match (one_word && names_shown, positional) {
                        (true, true) => EqText::EnumName(i),
                        (true, false) => EqText::UnmeasuredEnum,
                        (false, _) => EqText::OtherName { option_first: false },
                    })
                } else if !names_shown {
                    None
                } else {
                    (ENUM_ORDINALS.contains(&rest) && object.enum_values.iter().any(|(o, _)| o.to_string() == rest))
                        .then_some(if positional {
                            EqText::EnumOrdinal
                        } else {
                            EqText::UnmeasuredEnum
                        })
                }
            }
            _ => None,
        }
    }
}

/// Whether control `c`, added by a page extension, is bound to a variable of that extension whose type a cell writes after
/// the Invoke: Boolean (corpus PR 2923 `ExtVal_Edit_EqZero_Boolean`, `All_Edit_EqOne_Boolean`), Text, Code, Integer, Decimal,
/// Date, Option and Enum (corpus PR 2919 "XA HXW Tests"). Any other type or binding keeps the refusal.
fn measured_extension_variable(program: &ir::Program, c: &ir::Control) -> bool {
    let (Some(owner), &ir::Binding::Var(global)) = (c.owner, &c.binding) else {
        return false;
    };
    program.objects[owner].globals.get(global).is_some_and(|slot| {
        matches!(
            slot.ty,
            RtType::Boolean
                | RtType::Text(_)
                | RtType::Code(_)
                | RtType::Integer
                | RtType::Decimal
                | RtType::Date
                | RtType::Option(_)
                | RtType::Enum(_)
        )
    })
}

/// Whether `value`, the Visible of control `c`, is a Boolean variable of a page extension or its negation, on a control that
/// the extension adds or modifies (`Visible = IsShown` and `not IsShown`: corpus PR 2870 `TestFilter_SetFilter_VisExt*`).
fn shown_by_extension_variable(program: &ir::Program, c: &ir::Control, value: &ir::PropVal) -> bool {
    let (object, routine) = match (value, c.owner) {
        (&ir::PropVal::Ext(object, routine), _) | (&ir::PropVal::Routine(routine), Some(object)) => (object, routine),
        _ => return false,
    };
    matches!(super::pinned_shape::code_stmts(program, object, routine).as_slice(), [ir::Stmt::Exit(Some(shown))] if {
        let variable = match shown {
            ir::Expr::Unary(ir::UnOp::Not, inner) => inner,
            _ => shown,
        };
        super::hidden_part_journal_code::boolean_global(program, object, variable).is_some()
    })
}

/// Whether page `object` has InsertAllowed = false (the hosts of corpus PR 2870 and 2919 `Sender*`, `Quiet_*`).
fn insert_denied(engine: &Engine, object: usize) -> bool {
    matches!(flag_denied(engine, object, "InsertAllowed"), Ok(true))
}
