//! A `TestPage.Filter.SetFilter` text that starts with `=` (`'=1'`, `'=Yes'`, `'=Quote'`) on a Boolean, Enum or Option field of a
//! List or Worksheet: Business Central sets no filter. The filter reads back as it was (empty, or the test's earlier filter on the
//! field) and the rows stay, whether the field has a control on the page or not (corpus:"TP TmpFilter Tests" and
//! corpus:"WEQ Tests"; al-runner issues 6924 and 8230). Only the measured cells take this path (`eq_text_sets_no_filter`,
//! `eq_text_cell`); any other `=` text on those fields refuses (`eq_text_measured` names the missed fact); other page and field
//! types keep the filter `filter.rs` parses.
//!
//! On a temporary Worksheet the test opened with OpenEdit the drop is one step (`eq_text_open_edit_cell`, assumption
//! `testfilter-eq-text-open-edit`, corpus PR 1946 corpus:"WOE Tests"): the page, its properties, controls, triggers and the
//! calls before it are not part of it. It needs a Boolean `0`/`1` or an Enum member name, no filter on the field, and a landing
//! that cannot show (`drop_landing_unobservable`: where the page stands after the drop is measured only from the first row).
//! The calls after the drop are each their own step.

use super::*;
use al_builtins::value::RtType;
use al_data::TableDef;
use super::shown::shown_tree;

/// The Boolean words after the `=` the corpus measured on a List, as written: corpus:"TP TmpFilter Tests"/TempList_Fill_FieldWithoutControl_BooleanTexts
/// (Hidden, no control), corpus:"TP TmpFilter Tests"/TempList_Fill_FieldWithControl_BooleanTexts (Shown, a control), corpus:"TP TmpFilter Tests"/DatabaseList_FieldWithoutControl_BooleanTexts (database list), corpus:"TP TmpFilter Tests"/DatabaseList_FieldWithControl_BooleanTexts.
const LIST_BOOLEAN_WORDS: [&str; 6] = ["1", "0", "Yes", "No", "true", "false"];

/// The Boolean words corpus:"WEQ Tests" measured on the temporary Worksheet (corpus:"WEQ Tests"/TempWorksheet_BooleanWithoutControl_Texts).
const TEMP_WORKSHEET_BOOLEAN_WORDS: [&str; 2] = ["1", "0"];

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
    /// A member's name of an Enum whose ordinals are not its positions (0, 1, 2, ...), or that
    /// has an enumextension member, or an ordinal of `ENUM_ORDINALS` of an Enum that does not have `PROBE_MEMBER_COUNT` members;
    /// or a member's name or the ordinal 1 of an Option that does not have `PROBE_MEMBER_COUNT` members.
    UnmeasuredEnum,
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
        &mut self,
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
            Some(rest) => self.eq_text_measured(st, rec, table, pos, rest, list)?,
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
    fn eq_text_measured(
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
        // An Enum member's name on an Enum that is not the probe's (members other than 3, a caption equal to the name) rests on
        // corpus PR 1946 (WOE:1232, :1304, :1317, :1331, :1348, :1383), not on the pinned cells.
        if matches!(kind, EqText::EnumName(_)) && !self.enum_as_probed(table, pos) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TestfilterEqTextOpenEdit);
        }
        let temporary = rec.borrow().temporary;
        let unfiltered = rec.borrow().filters.iter().all(|f| !(f.field == pos && f.group == 0));
        if open_edit {
            return self.eq_text_open_edit_cell(st, rec, list, temporary, unfiltered, kind);
        }
        if unfiltered {
            return Ok(Self::eq_text_cell(list, temporary, kind));
        }
        let earlier_name = {
            let s = st.borrow();
            let r = rec.borrow();
            s.test_typed_filter(&r, pos)
                .is_some_and(|t| matches!(self.eq_text_kind(table, pos, t), Some(EqText::EnumName(_))))
        };
        if !list && temporary && matches!(kind, EqText::EnumName(_)) && earlier_name {
            return Ok(EqCell::Pinned);
        }
        Ok(EqCell::Unmeasured(
            "after a filter on the field (only the test's own Enum member name, then an Enum member name, on a temporary \
             Worksheet is measured)",
        ))
    }

    /// The drop on a page the test opened with its own `OpenEdit` (corpus PR 1946, corpus:"WOE Tests", WorksheetOpenEditTemp.al,
    /// assumption `testfilter-eq-text-open-edit`). Every fact is required as the cells have it:
    /// - a Worksheet over a temporary table, no filter of group 0 on the field (:497, :514, :591, :685, :779, :1232-1361);
    /// - the text `=0` or `=1` on a Boolean field (the same cells), or `=` and an Enum member's name (:1232-1361, `eq=`);
    /// - a landing that cannot show (`drop_landing_unobservable`).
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
        if list || !temporary || !unfiltered || !(word || matches!(kind, EqText::EnumName(_))) {
            return Ok(EqCell::Unmeasured(
                "that the test opened with OpenEdit (only the Boolean words 0 and 1 and an Enum member's name on a temporary \
                 Worksheet, with no earlier filter on the field, are measured there)",
            ));
        }
        if let Some(why) = self.drop_landing_unobservable(st, rec)? {
            return Ok(EqCell::Unmeasured(why));
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TestfilterEqTextOpenEdit);
        Ok(EqCell::Pinned)
    }

    /// `None` when the page stands where no cell of corpus:"WOE Tests" could tell the drop's landing from main's: the cursor on the
    /// first stored row of the view with nothing typed and no draft, or the view empty (every cell starts so: First or GoToKey
    /// follows), and no page of the tree (the host and its parts) reads its rows again (OnFindRecord, OnNextRecord,
    /// OnAfterGetRecord, OnAfterGetCurrRecord in the page or a page extension, or a subscriber of OnAfterGetRecordEvent or
    /// OnAfterGetCurrRecordEvent). Else the refusal: where the page stands after the dropped text, and whether it reads again, is
    /// not measured (cell L of al-runner issue 8230).
    fn drop_landing_unobservable(&mut self, st: &St, rec: &Rec) -> Result<Option<&'static str>, Signal> {
        const READS: [&str; 4] = ["onfindrecord", "onnextrecord", "onaftergetrecord", "onaftergetcurrrecord"];
        const READ_EVENTS: [&str; 2] = ["onaftergetrecordevent", "onaftergetcurrrecordevent"];
        let (cursor, typed) = {
            let s = st.borrow();
            (s.cursor, s.draft || s.dirty)
        };
        let on_first = match cursor {
            Cursor::None => true,
            Cursor::Row => !typed && self.on_first_row_of_view(rec)?,
            Cursor::NewLine => false,
        };
        if !on_first {
            return Ok(Some(
                "that the test opened with OpenEdit, with the cursor not on the first row of the view or a row typed and not saved \
                 (where the page stands after the dropped text is not measured there)",
            ));
        }
        let reads = shown_tree(st).iter().any(|p| {
            let object = p.borrow().object as usize;
            READS.iter().any(|t| self.declares_or_ext_declares(p, t))
                || READ_EVENTS.iter().any(|e| self.engine().events.is_subscribed(object, e))
        });
        Ok(reads.then_some(
            "that the test opened with OpenEdit, on a page whose tree reads its rows again (OnFindRecord, OnNextRecord, \
             OnAfterGetRecord, OnAfterGetCurrRecord or a subscriber of the two record events; where the page stands after the \
             dropped text is not measured there)",
        ))
    }

    /// The measured cells of a text `kind` on a List (`list`) or Worksheet over a temporary or database table, with no earlier
    /// filter on the field.
    fn eq_text_cell(list: bool, temporary: bool, kind: EqText) -> EqCell {
        const DATABASE_LIST: &str = "with a member name or ordinal (only the Boolean words are measured there)";
        const DATABASE_WORKSHEET: &str = "with a text other than the Enum members at the positions 0 and 1 (ordinals equal to \
                                          positions), the Option member at position 1, or the Boolean word 1";
        const CAPTIONS: &str =
            "with a member name of an Enum or Option that shows captions, or a name of more than one word";
        const SIZE: &str = "with a member of an Enum or Option that is not measured (Enum ordinals not equal to positions, an \
                            enumextension member, an ordinal on other than 3 members; an Option other than 3 members)";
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
                // A caption equal to the member's name shows the name, as no caption does (the 1946 enums, WOE:1232-1331).
                let names_shown = object.enum_captions_ml.is_empty()
                    && object
                        .enum_captions
                        .iter()
                        .all(|(o, c)| object.enum_values.iter().any(|(vo, n)| vo == o && n == c));
                let extended = self.engine.program.objects.enum_extended(*id as usize);
                let positional = !extended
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
                    // The ordinals are measured on the 3 members of WorksheetEnumEqFilter.al only.
                    (ENUM_ORDINALS.contains(&rest) && object.enum_values.iter().any(|(o, _)| o.to_string() == rest))
                        .then_some(if positional && object.enum_values.len() == PROBE_MEMBER_COUNT {
                            EqText::EnumOrdinal
                        } else {
                            EqText::UnmeasuredEnum
                        })
                }
            }
            _ => None,
        }
    }

    /// Whether the Enum of the field at `pos` is the probe's: no caption and the 3 members of WorksheetEnumEqFilter.al:25-46.
    fn enum_as_probed(&self, table: &TableDef, pos: usize) -> bool {
        let RtType::Enum(id) = &table.fields[pos].ty else {
            return false;
        };
        let object = &self.engine.program.objects[*id as usize];
        object.enum_captions.is_empty() && object.enum_captions_ml.is_empty() && object.enum_values.len() == PROBE_MEMBER_COUNT
    }
}
