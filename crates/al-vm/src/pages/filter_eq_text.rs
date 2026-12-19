//! A `TestPage.Filter.SetFilter` text that starts with `=` (`'=1'`, `'=Yes'`, `'=Quote'`) on a Boolean, Enum or Option field of a
//! List or Worksheet: Business Central sets no filter. The filter reads back as it was (empty, or the test's earlier filter on the
//! field) and the rows stay, whether the field has a control on the page or not (corpus:"TP TmpFilter Tests" and
//! corpus:"WEQ Tests"; al-runner issues 6924 and 8230). Only the measured cells take this path (`eq_text_sets_no_filter`,
//! `eq_text_cell`); any other `=` text on those fields refuses (`eq_text_measured` names the missed fact); other page and field
//! types keep the filter `filter.rs` parses.
//!
//! On a temporary Worksheet the test opened with OpenEdit the drop is one step (`eq_text_open_edit_cell`, assumption
//! `testfilter-eq-text-open-edit`, corpus PR 1946 corpus:"WOE Tests"): the page, its properties, controls, triggers and the calls
//! before it are not part of it. On a Worksheet opened with OpenView or OpenEdit a Boolean `0` or `No`, and on a temporary
//! source an Enum text of every form (name, caption, ordinal, a word of a longer name, quoted, `|` lists) is the same step
//! (`eq_text_landing_cell`, probe 8230 cells L and M, same assumption); a filter the test typed on the field stays. The page then
//! reads like after `SetFilter('')` (`filter_changed`, `FilterStep::Landing`): the modify of a changed row first, a re-read of
//! all rows, the landing on the first row, the record-read triggers of the host. A Worksheet that shows a part keeps main's answer
//! (`host_shows_part`). The calls after the drop are each their own step; only the page of corpus:"WOE Tests" keeps main's limit on
//! them (`OPEN_EDIT_END`).

use super::filter::FilterStep;
use super::pinned_shape::{NextEnd, PinnedEnd, Reads, TestCall};
use super::*;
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
    part_moves: false,
    no_writes: false,
    next: NextEnd::Refused,
    close: true,
    ok: false,
    walk: true,
};

/// The Boolean words after the `=` the corpus measured on a List, as written: corpus:"TP TmpFilter Tests"/TempList_Fill_FieldWithoutControl_BooleanTexts
/// (Hidden, no control), corpus:"TP TmpFilter Tests"/TempList_Fill_FieldWithControl_BooleanTexts (Shown, a control), corpus:"TP TmpFilter Tests"/DatabaseList_FieldWithoutControl_BooleanTexts (database list), corpus:"TP TmpFilter Tests"/DatabaseList_FieldWithControl_BooleanTexts.
const LIST_BOOLEAN_WORDS: [&str; 6] = ["1", "0", "Yes", "No", "true", "false"];

/// The Boolean words corpus:"WEQ Tests" measured on the temporary Worksheet (corpus:"WEQ Tests"/TempWorksheet_BooleanWithoutControl_Texts).
const TEMP_WORKSHEET_BOOLEAN_WORDS: [&str; 2] = ["1", "0"];

/// The Boolean word corpus:"WEQ Tests" measured on the database Worksheet (corpus:"WEQ Tests"/PhysWorksheet_Texts).
const DATABASE_WORKSHEET_BOOLEAN_WORDS: [&str; 1] = ["1"];

/// The position of the Option member corpus:"WEQ Tests" measured on the database Worksheet: Order (corpus:"WEQ Tests"/PhysWorksheet_Texts).
const DATABASE_WORKSHEET_OPTION_POSITION: usize = 1;

/// The member count of the Option WorksheetEnumEqFilter.al measured (:25-46: Quote, Order, Invoice). An Option of another size is
/// not measured. (An Enum of any size is `filter_enum_text.rs`.)
const PINNED_OPTION_MEMBER_COUNT: usize = 3;

/// The ordinal after the `=` corpus:"WEQ Tests" measured on an Option, on the temporary Worksheet and List (corpus:"WEQ Tests"/TempWorksheet_Option_Texts, corpus:"WEQ Tests"/TempList_Option_OtherValues).
const OPTION_ORDINALS: [&str; 1] = ["1"];

/// The text after the `=`, when it has the form of a measured one (`Session::eq_text_kind`).
#[derive(Clone, Copy, PartialEq, Eq)]
enum EqText<'a> {
    Boolean(&'a str),
    /// The name of the Option member at this index.
    OptionName(usize),
    OptionOrdinal,
    /// A member's name of an Option that shows captions, or a name that is not one word; `option_first`: the first member of an
    /// Option.
    OtherName {
        option_first: bool,
    },
    /// A member's name or the ordinal 1 of an Option that does not have `PINNED_OPTION_MEMBER_COUNT` members.
    UnmeasuredOption,
    /// The first member's name of an Option that does not have `PINNED_OPTION_MEMBER_COUNT` members: only the pinned cell of the
    /// temporary List (corpus:"TP TmpFilter Tests"/TempList_FillOne_FirstThenTwoFiltersThenFirst) covers it.
    UnmeasuredOptionFirst,
}

/// What a shape of the rule does on its page (`Session::eq_text_cell`).
#[derive(Clone, Copy, PartialEq, Eq)]
enum EqCell {
    /// Measured: the text sets no filter. corpus:"TP TmpFilter Tests"; tests/al-language/testpage/filters/
    /// corpus:"WEQ Tests"/TempWorksheet_EnumWithControl_Texts, corpus:"WEQ Tests"/TempWorksheet_EnumWithoutControl_Texts, corpus:"WEQ Tests"/TempWorksheet_Option_Texts, corpus:"WEQ Tests"/TempWorksheet_BooleanWithoutControl_Texts, corpus:"WEQ Tests"/TempWorksheet_ReportedSequence_FirstValue, corpus:"WEQ Tests"/TempWorksheet_ReportedSequence_OtherValue, corpus:"WEQ Tests"/TempWorksheet_BareFilterThenEqFilter, corpus:"WEQ Tests"/TempList_Enum_Texts, corpus:"WEQ Tests"/TempList_Option_OtherValues, corpus:"WEQ Tests"/PhysWorksheet_Texts; on a page the test opened with
    /// OpenEdit, corpus:"WOE Tests"/AfterFill_Eq_OpenEdit, corpus:"WOE Tests"/BeforeFill_Eq_OpenEdit, corpus:"WOE Tests"/GoToKey_Eq_OpenEdit, corpus:"WOE Tests"/AfterFill_Act_OpenEdit, corpus:"WOE Tests"/BeforeFill_Act_OpenEdit, corpus:"WOE Tests"/GoToKey_Act_OpenEdit, corpus:"WOE Tests"/AfterFill_Shown_OpenEdit, corpus:"WOE Tests"/BeforeFill_Shown_OpenEdit,
    /// corpus:"WOE Tests"/GoToKey_Shown_OpenEdit, corpus:"WOE Tests"/AfterFill_Open_OpenEdit, corpus:"WOE Tests"/GoToKey_Open_OpenEdit.
    Pinned,
    /// The text sets no filter and the page reads its view again, lands on the first row and runs the record-read triggers of the
    /// host and its parts (`FilterStep::Landing`; assumption `testfilter-eq-text-open-edit`, probe 8230 cell L).
    Landing,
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
        &mut self,
        st: &St,
        rec: &Rec,
        table: &TableDef,
        pos: usize,
        text: &str,
    ) -> Result<Option<FilterStep>, Signal> {
        if !text.trim_start().starts_with('=') {
            return Ok(None);
        }
        let list = self.is_list_page(st);
        let worksheet =
            self.engine.object_facts[st.borrow().object as usize].page_type == Some(al_ir::PageType::Worksheet);
        let measured_field = matches!(
            table.fields[pos].ty,
            RtType::Boolean | RtType::Option(_) | RtType::Enum(_)
        );
        if !((list || worksheet) && measured_field) {
            return Ok(None);
        }
        // The probes wrote every text with the `=` first (corpus:"WEQ Tests"/TempWorksheet_EnumWithControl_Texts, corpus:"WEQ Tests"/PhysWorksheet_Texts;
        // corpus:"TP TmpFilter Tests"/TempList_Fill_FieldWithoutControl_BooleanTexts, corpus:"TP TmpFilter Tests"/TempList_Fill_FieldWithControl_BooleanTexts): a blank before it is in the neighborhood and not measured.
        let cell = match text.strip_prefix('=') {
            Some(rest) => self.eq_text_measured(st, rec, table, pos, rest, list)?,
            None => EqCell::Unmeasured("with a blank before the '=' (only a text with the '=' first is measured)"),
        };
        match cell {
            EqCell::Pinned => Ok(Some(FilterStep::Text)),
            EqCell::Landing => Ok(Some(FilterStep::Landing)),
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

    /// The cell of the text after the `=` (`rest`): the pinned cells, else the Worksheet landing of cells L and M.
    fn eq_text_measured(
        &mut self,
        st: &St,
        rec: &Rec,
        table: &TableDef,
        pos: usize,
        rest: &str,
        list: bool,
    ) -> Result<EqCell, Signal> {
        let cell = self.eq_text_pinned_cell(st, rec, table, pos, rest, list)?;
        // A Boolean `=0` or `=No` on a Worksheet the test opened (cell L) is the landing; a filter already on the field stays only
        // when it is the test's own (cell M sequences), a filter page code wrote is not measured.
        let own_or_no_filter = {
            let r = rec.borrow();
            let on_field = r.filters.iter().any(|f| f.field == pos && f.group == 0);
            !on_field || st.borrow().test_typed_filter(&r, pos).is_some()
        };
        let (view, edit) = {
            let s = st.borrow();
            (s.test_open_view(), s.test_open_edit())
        };
        if own_or_no_filter && (view || edit) && !list && self.eq_text_landing_text(table, pos, rest) {
            return Ok(self.eq_text_landing_cell(st, cell));
        }
        Ok(cell)
    }

    /// The cell of the text after the `=` (`rest`) on a List (`list`) or Worksheet `st`. Every fact is required as the corpus
    /// measured it:
    /// - the page opened by the test's own `OpenView` (corpus:"TP TmpFilter Tests"/TempCase, corpus:"TP TmpFilter Tests"/PhysCase, corpus:"TP TmpFilter Tests"/TempList_FillOne_FirstThenTwoFiltersThenFirst, corpus:"TP TmpFilter Tests"/TempList_Fill_FirstThenTwoFiltersThenFirst;
    ///   corpus:"WEQ Tests"/WsCase, corpus:"WEQ Tests"/ListCase, corpus:"WEQ Tests"/PhysCase), at the top level (not a part, not a page AL code ran); or by its own
    ///   `OpenEdit` in the one cell `eq_text_open_edit_cell` covers;
    /// - the text after the `=`, exactly as written (`eq_text_kind`), and the page and source table it was measured on
    ///   (`eq_text_cell`);
    /// - no filter of group 0 on the field yet.
    fn eq_text_pinned_cell(
        &mut self,
        st: &St,
        rec: &Rec,
        table: &TableDef,
        pos: usize,
        rest: &str,
        list: bool,
    ) -> Result<EqCell, Signal> {
        let (open_view, open_edit) = {
            let s = st.borrow();
            (s.test_open_view(), s.test_open_edit())
        };
        if !open_view && !open_edit {
            return Ok(EqCell::Unmeasured(
                "that the test did not open with its own OpenView or OpenEdit (only those are measured)",
            ));
        }
        let Some(kind) = self.eq_text_kind(table, pos, rest) else {
            return Ok(EqCell::Unmeasured(
                "whose text after the '=' is not a measured Boolean word, member name or ordinal",
            ));
        };
        let temporary = rec.borrow().temporary;
        let unfiltered = rec.borrow().filters.iter().all(|f| !(f.field == pos && f.group == 0));
        if open_edit {
            return self.eq_text_open_edit_cell(st, rec, list, temporary, unfiltered, kind);
        }
        if unfiltered {
            return Ok(Self::eq_text_cell(list, temporary, kind));
        }
        Ok(EqCell::Unmeasured("after a filter on the field (not measured)"))
    }

    /// The drop on a page the test opened with its own `OpenEdit` (corpus PR 1946, corpus:"WOE Tests", WorksheetOpenEditTemp.al,
    /// assumption `testfilter-eq-text-open-edit`). Every fact is required as the cells have it:
    /// - a Worksheet over a temporary table, no filter of group 0 on the field (:497, :514, :591, :685, :779);
    /// - the text `=0` or `=1` on a Boolean field (the same cells);
    /// - not on a new row the test started with New() or typed into.
    ///
    /// The page's properties, controls, triggers and the calls before the filter are not facts of the step: the drop writes nothing
    /// and reads nothing, and the cells vary them (:1249, :1266, :1285, :1361). The calls after it are each main's own step.
    fn eq_text_open_edit_cell(
        &mut self,
        st: &St,
        rec: &Rec,
        list: bool,
        temporary: bool,
        unfiltered: bool,
        kind: EqText,
    ) -> Result<EqCell, Signal> {
        let word = matches!(kind, EqText::Boolean(w) if TEMP_WORKSHEET_BOOLEAN_WORDS.contains(&w));
        if list || !temporary || !unfiltered || !word {
            return Ok(EqCell::Unmeasured(
                "that the test opened with OpenEdit (only the Boolean words 0 and 1 on a temporary Worksheet, with no earlier \
                 filter on the field, are measured there)",
            ));
        }
        if new_row_unmeasured(st) {
            return Ok(EqCell::Unmeasured(
                "that the test opened with OpenEdit, on a new row the test started with New() or typed into (not measured)",
            ));
        }
        // The page and the calls of corpus:"WOE Tests" are pinned; any other page or call sequence is the probe's rule.
        let pinned = self
            .eq_text_open_edit_page(st, rec)
            .and_then(|action| Self::eq_text_open_edit_calls(st, action).map(|before| action && !before));
        match pinned {
            // The page of corpus:"WOE Tests" keeps main's limit on the calls after the drop: only the walks the corpus made.
            Some(one_action) => {
                st.borrow_mut().pinned_end = Some(PinnedEnd {
                    one_action,
                    ..OPEN_EDIT_END
                });
            }
            None => al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TestfilterEqTextOpenEdit),
        }
        Ok(EqCell::Pinned)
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

    /// Whether `rest` (the text after the `=`) is the Boolean word `0` or `No` on a Boolean field: cell L of probe 8230 measured
    /// the landing after it on a Worksheet over a temporary or a database table.
    fn eq_text_landing_text(&self, table: &TableDef, pos: usize, rest: &str) -> bool {
        matches!(table.fields[pos].ty, RtType::Boolean) && ["0", "No"].contains(&rest)
    }

    /// The landing of a dropped Boolean `=0` or `=No` on a Worksheet (cell L, assumption `testfilter-eq-text-open-edit`): the cell
    /// stays main's (`cell`) on a new row the test started with New() or typed into, and after a write into the row of a page with
    /// a part (BC runs the part's OnAfterGetCurrRecord at the SetValue; the runner logs none).
    fn eq_text_landing_cell(&self, st: &St, cell: EqCell) -> EqCell {
        if new_row_unmeasured(st) || !self.landing_measured(st) {
            return cell;
        }
        // A cell the corpus pins (`Pinned`: its drop sets no filter) is no assumption; the reads of the landing note their own
        // (`assume_landing_reads`). Only a text that main did not answer rests on probe 8230.
        if cell != EqCell::Pinned {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TestfilterEqTextOpenEdit);
        }
        EqCell::Landing
    }

    /// The measured cells of a text `kind` on a List (`list`) or Worksheet over a temporary or database table, with no earlier
    /// filter on the field.
    fn eq_text_cell(list: bool, temporary: bool, kind: EqText) -> EqCell {
        const DATABASE_LIST: &str = "with a member name or ordinal (only the Boolean words are measured there)";
        const DATABASE_WORKSHEET: &str = "with a text other than the Option member at position 1 or the Boolean word 1";
        const CAPTIONS: &str = "with a member name of an Option that shows captions, or a name of more than one word";
        const SIZE: &str = "with a member of an Option that is not measured (an Option other than 3 members)";
        match (list, temporary, kind) {
            // corpus:"TP TmpFilter Tests"/TempList_Fill_FieldWithoutControl_BooleanTexts, corpus:"TP TmpFilter Tests"/TempList_Fill_FieldWithControl_BooleanTexts (temporary), corpus:"TP TmpFilter Tests"/DatabaseList_FieldWithoutControl_BooleanTexts, corpus:"TP TmpFilter Tests"/DatabaseList_FieldWithControl_BooleanTexts (database).
            (true, _, EqText::Boolean(w)) if LIST_BOOLEAN_WORDS.contains(&w) => EqCell::Pinned,
            // corpus:"TP TmpFilter Tests"/TempList_FillOne_FirstThenTwoFiltersThenFirst `'=Quote'`, the first of `Quote,"Order"` (corpus:table:"TP TmpFilter Row").
            (true, true, EqText::OptionName(0) | EqText::UnmeasuredOptionFirst) => EqCell::Pinned,
            // corpus:"WEQ Tests"/TempList_Option_OtherValues (Option names), corpus:"WEQ Tests"/TempList_Option_OtherValues#'=1' (`=1`).
            (true, true, EqText::OptionName(_) | EqText::OptionOrdinal) => EqCell::Pinned,
            (true, false, _) => EqCell::Unmeasured(DATABASE_LIST),
            // corpus:"WEQ Tests"/TempWorksheet_EnumWithControl_Texts (Enum), corpus:"WEQ Tests"/TempWorksheet_EnumWithoutControl_Texts (Enum without a control), corpus:"WEQ Tests"/TempWorksheet_Option_Texts (Option), corpus:"WEQ Tests"/TempWorksheet_BooleanWithoutControl_Texts (Boolean).
            (false, true, EqText::Boolean(w)) if TEMP_WORKSHEET_BOOLEAN_WORDS.contains(&w) => EqCell::Pinned,
            (false, true, EqText::OptionName(_) | EqText::OptionOrdinal) => EqCell::Pinned,
            (_, true, EqText::Boolean(_)) => EqCell::Unmeasured("with a Boolean word not measured on this page"),
            // corpus:"WEQ Tests"/PhysWorksheet_Texts (Option `=Order`), corpus:"WEQ Tests"/PhysWorksheet_Texts (`=1`).
            (false, false, EqText::Boolean(w)) if DATABASE_WORKSHEET_BOOLEAN_WORDS.contains(&w) => EqCell::Pinned,
            (false, false, EqText::OptionName(i)) if i == DATABASE_WORKSHEET_OPTION_POSITION => EqCell::Pinned,
            (_, _, EqText::OtherName { .. }) => EqCell::Unmeasured(CAPTIONS),
            (_, true, EqText::UnmeasuredOption | EqText::UnmeasuredOptionFirst) => EqCell::Unmeasured(SIZE),
            (false, false, _) => EqCell::Unmeasured(DATABASE_WORKSHEET),
        }
    }

    /// The text after the `=` (`rest`) on the field at `pos`, when it has the form of a measured one: a Boolean word; the name of
    /// a member of an Option that shows its names (no OptionCaption or OptionCaptionML; the corpus option has none:
    /// corpus:table:"TP TmpFilter Row"), written as one word of letters and digits (Quote, Order, Invoice); or the ordinal of
    /// `OPTION_ORDINALS`. Another member's name is `OtherName`; a name or ordinal of an Option that is not the pinned size is
    /// `UnmeasuredOption`. An Enum field is `filter_enum_text.rs`.
    fn eq_text_kind<'a>(&self, table: &TableDef, pos: usize, rest: &'a str) -> Option<EqText<'a>> {
        let one_word = !rest.is_empty() && rest.chars().all(|c| c.is_ascii_alphanumeric());
        match &table.fields[pos].ty {
            RtType::Boolean => LIST_BOOLEAN_WORDS.contains(&rest).then_some(EqText::Boolean(rest)),
            RtType::Option(members) if self.option_without_captions(table, pos) => {
                let sized = members.len() == PINNED_OPTION_MEMBER_COUNT;
                match members.iter().position(|m| m.as_str() == rest) {
                    Some(i) if one_word && sized => Some(EqText::OptionName(i)),
                    Some(0) if one_word => Some(EqText::UnmeasuredOptionFirst),
                    Some(_) if one_word => Some(EqText::UnmeasuredOption),
                    Some(i) => Some(EqText::OtherName { option_first: i == 0 }),
                    None => OPTION_ORDINALS.contains(&rest).then_some(if sized {
                        EqText::OptionOrdinal
                    } else {
                        EqText::UnmeasuredOption
                    }),
                }
            }
            RtType::Option(members) => members
                .iter()
                .position(|m| m.as_str() == rest)
                .map(|i| EqText::OtherName { option_first: i == 0 }),
            _ => None,
        }
    }
}

/// Whether the page is on a new row the test started with New() or typed into: the landing after a dropped text is not measured there.
pub(super) fn new_row_unmeasured(st: &St) -> bool {
    let s = st.borrow();
    s.draft && (s.draft_from_new || s.dirty)
}
