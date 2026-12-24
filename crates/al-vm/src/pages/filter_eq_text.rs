//! A `TestPage.Filter.SetFilter` text that starts with `=` on a Boolean or Option field (`'=1'`, `'=Yes'`, `'=Quote'`):
//! Business Central sets no filter. The filter reads back as it was and the rows stay, whether the field has a control on the
//! page or not (corpus:"TP TmpFilter Tests"; al-runner issue 6924). Enum fields are `filter_enum_text.rs`'s.
//!
//! Only the measured cells take this path: a List or Worksheet the test opened with OpenView, or a temporary Worksheet it opened
//! with OpenEdit with `=0` or `=1` on a Boolean field (corpus:"WOE Tests") whose reads after the filter nothing observes
//! (`rereads_unseen`); a Boolean word, an Option member or a measured ordinal after the `=` (corpus:"TP TmpFilter Tests" and
//! corpus:"WEQ Tests"), with no filter on the field. Another `=` text on a Boolean, Enum or Option field of a List or
//! Worksheet refuses; other page and field types keep the parsed filter. Entry point: `eq_text_sets_no_filter` (by
//! `filter.rs`).

use super::*;
use al_builtins::value::RtType;
use al_data::TableDef;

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
/// not measured.
pub(super) const PROBE_MEMBER_COUNT: usize = 3;

/// The ordinal after the `=` corpus:"WEQ Tests" measured on an Option, on the temporary Worksheet and List (corpus:"WEQ Tests"/TempWorksheet_Option_Texts, corpus:"WEQ Tests"/TempList_Option_OtherValues).
const OPTION_ORDINALS: [&str; 1] = ["1"];

/// The text after the `=`, when it has the form of a measured one (`Session::eq_text_kind`).
#[derive(Clone, Copy, PartialEq, Eq)]
enum EqText<'a> {
    Boolean(&'a str),
    /// The name of the Option member at this index.
    OptionName(usize),
    OptionOrdinal,
    /// A member's name of an Option that shows captions, or a name that is not one word; `option_first`: the first member.
    OtherName {
        option_first: bool,
    },
    /// A member's name or the ordinal 1 of an Option that does not have `PROBE_MEMBER_COUNT` members.
    UnmeasuredOption,
    /// The first member's name of an Option that does not have `PROBE_MEMBER_COUNT` members: only the pinned cell of the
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
    /// - no filter of group 0 on the field yet.
    fn eq_text_measured(&self, st: &St, rec: &Rec, table: &TableDef, pos: usize, rest: &str, list: bool) -> EqCell {
        let (open_view, open_edit) = {
            let s = st.borrow();
            (s.test_open_view(), s.test_open_edit())
        };
        if !open_view && !open_edit {
            return EqCell::Unmeasured(
                "that the test did not open with its own OpenView or OpenEdit (only those are measured)",
            );
        }
        let Some(kind) = self.eq_text_kind(table, pos, rest) else {
            return EqCell::Unmeasured(
                "whose text after the '=' is not a measured Boolean word, member name or ordinal",
            );
        };
        let temporary = rec.borrow().temporary;
        let unfiltered = rec.borrow().filters.iter().all(|f| !(f.field == pos && f.group == 0));
        if open_edit {
            return self.eq_text_open_edit_cell(st, list, temporary, unfiltered, kind);
        }
        if unfiltered {
            return Self::eq_text_cell(list, temporary, kind);
        }
        EqCell::Unmeasured("after a filter on the field (measured for an Enum member name only, `filter_enum_text.rs`)")
    }

    /// The cell corpus:"WOE Tests" measured on a page the test opened with its own `OpenEdit`: a Worksheet over a temporary table,
    /// the Boolean field IsHist, no earlier filter on the field, the text `=0` or `=1`, and reads after the filter that nothing
    /// observes (`rereads_unseen`). The pins vary the page's properties, controls, parts, OnOpenPage and the calls before the filter.
    fn eq_text_open_edit_cell(&self, st: &St, list: bool, temporary: bool, unfiltered: bool, kind: EqText) -> EqCell {
        let word = matches!(kind, EqText::Boolean(w) if TEMP_WORKSHEET_BOOLEAN_WORDS.contains(&w));
        if list || !temporary || !unfiltered || !word {
            return EqCell::Unmeasured(
                "that the test opened with OpenEdit (only the Boolean words 0 and 1 on a temporary Worksheet, with no earlier \
                 filter on the field, are measured there)",
            );
        }
        if !self.rereads_unseen(st) {
            return EqCell::Unmeasured(
                "that the test opened with OpenEdit, on a page that reads its rows again where a trigger, a subscriber or an \
                 extension sees it (not measured)",
            );
        }
        EqCell::Pinned
    }

    /// Whether nothing sees the reads of page `st` after a filter: neither the page nor a part of it declares a record-read
    /// trigger, and none has an extension or an event subscriber (corpus:"WOE Tests"/HistPlain_EqText_OpenEdit; with a FactBox
    /// without a trigger, corpus:"WOE Tests"/HistCtls_EqText_OpenEdit).
    pub(super) fn rereads_unseen(&self, st: &St) -> bool {
        const READS: [&str; 4] = [
            "onfindrecord",
            "onnextrecord",
            "onaftergetrecord",
            "onaftergetcurrrecord",
        ];
        if !self.unextended_unsubscribed(st) || READS.iter().any(|t| self.declares(st, t)) {
            return false;
        }
        let engine = self.engine();
        let mut parts = page_of(&engine, st).controls.iter().filter_map(|c| c.part_page);
        parts.all(|p| {
            !engine.events.any_subscriber_of(p)
                && engine.program.objects[p].page.as_ref().is_some_and(|page| {
                    page.extensions.is_empty() && page.triggers.iter().all(|(n, _)| !READS.contains(&n.as_str()))
                })
        })
    }

    /// The measured cells of a text `kind` on a List (`list`) or Worksheet over a temporary or database table, with no earlier
    /// filter on the field.
    fn eq_text_cell(list: bool, temporary: bool, kind: EqText) -> EqCell {
        const DATABASE_LIST: &str = "with a member name or ordinal (only the Boolean words are measured there)";
        const DATABASE_WORKSHEET: &str = "with a text other than the Option member at position 1 or the Boolean word 1";
        const CAPTIONS: &str = "with a member name of an Option that shows captions, or a name of more than one word";
        const SIZE: &str = "with a member of an Option that does not have the measured 3 members";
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
    /// corpus:table:"TP TmpFilter Row"), written as one word of letters and digits, or an ordinal of `OPTION_ORDINALS`. Another
    /// member's name is `OtherName`.
    fn eq_text_kind<'a>(&self, table: &TableDef, pos: usize, rest: &'a str) -> Option<EqText<'a>> {
        let one_word = !rest.is_empty() && rest.chars().all(|c| c.is_ascii_alphanumeric());
        match &table.fields[pos].ty {
            RtType::Boolean => LIST_BOOLEAN_WORDS.contains(&rest).then_some(EqText::Boolean(rest)),
            RtType::Option(members) if self.option_without_captions(table, pos) => {
                let sized = members.len() == PROBE_MEMBER_COUNT;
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
