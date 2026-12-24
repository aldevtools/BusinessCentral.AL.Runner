//! A text of one space, the Integer 0 or the blank member itself typed into an Enum control on the rows of a list, where the
//! enum's first member has the caption ' ' (al-runner issue 7380). It selects that member as on a card with a row
//! (`pinned_card` in `controls.rs`), and the control then shows ' ' (corpus:"ENB Enum Blank List Tests",
//! BC 27, 28 and 29):
//! - a ListPart on a Card the test opened with OpenEdit (corpus:"ENB Enum Blank List Tests"/EnumBlank_Part_ExistingRowWithReplace_Value, corpus:"ENB Enum Blank List Tests"/EnumBlank_Part_ExistingRowWithReplace_SetValue, corpus:"ENB Enum Blank List Tests"/EnumBlank_Part_ExistingRowWithBlank_Value, corpus:"ENB Enum Blank List Tests"/EnumBlank_Part_ExistingRowWithBlank_SetValue, corpus:"ENB Enum Blank List Tests"/EnumBlank_Part_NewRowLine_Value, corpus:"ENB Enum Blank List Tests"/EnumBlank_Part_NewRowLine_SetValue, corpus:"ENB Enum Blank List Tests"/EnumBlank_Part_NewRowLineAfterOtherField_Value, corpus:"ENB Enum Blank List Tests"/EnumBlank_Part_NewRowLineAfterOtherField_SetValue, corpus:"ENB Enum Blank List Tests"/EnumBlank_Part_NoRows_Value, corpus:"ENB Enum Blank List Tests"/EnumBlank_Part_NoRows_SetValue, corpus:"ENB Enum Blank List Tests"/EnumBlank_Part_New_Value, corpus:"ENB Enum Blank List Tests"/EnumBlank_Part_New_SetValue EnumBlank_Part_*), and a List the test opened with OpenEdit
//!   (corpus:"ENB Enum Blank List Tests"/EnumBlank_List_ExistingRowWithReplace_Value, corpus:"ENB Enum Blank List Tests"/EnumBlank_List_ExistingRowWithReplace_SetValue, corpus:"ENB Enum Blank List Tests"/EnumBlank_List_ExistingRowWithBlank_Value, corpus:"ENB Enum Blank List Tests"/EnumBlank_List_ExistingRowWithBlank_SetValue, corpus:"ENB Enum Blank List Tests"/EnumBlank_List_NewRowLine_Value, corpus:"ENB Enum Blank List Tests"/EnumBlank_List_NewRowLine_SetValue, corpus:"ENB Enum Blank List Tests"/EnumBlank_List_NewRowLineAfterOtherField_Value, corpus:"ENB Enum Blank List Tests"/EnumBlank_List_NewRowLineAfterOtherField_SetValue, corpus:"ENB Enum Blank List Tests"/EnumBlank_List_NoRows_Value, corpus:"ENB Enum Blank List Tests"/EnumBlank_List_NoRows_SetValue, corpus:"ENB Enum Blank List Tests"/EnumBlank_List_New_Value, corpus:"ENB Enum Blank List Tests"/EnumBlank_List_New_SetValue EnumBlank_List_*);
//! - on every position the file measured: an existing row holding another member (A) or the blank one (B), the new-row line after
//!   Last and Next (C), the same after another control of the line was set (D), no rows (E), and New() (F).
//!
//! On an existing row and on a new-row line that already holds a typed value (D) the input then goes the path every other value
//! takes on these pages: the row is stored with the blank member. On a new-row line that holds nothing typed yet (C, E, F) the
//! blank member is the value the line already holds, and the line stays unchanged: nothing is stored at the Close (`stored=2
//! rows` at :474, :488, :648, :662; `stored=0 rows` at :532, :546, :706, :720; :561, :575, :735, :749 after New()). In the cell
//! no control, field, table or extension trigger and no subscriber can run, so skipping the write skips no validation. Every
//! other shape keeps the refusals of `controls.rs`.
//!
//! The second file, corpus:"EBN Enum Blank OpenNew Tests" (EnumBlankCaptionOpenNew.al, BC 27, 28 and 29), widens it to an enum
//! with three members and to a Card the test opened with OpenNew after it typed the header's key, for the text and the member
//! (not the Integer 0): the cells of `new_cell_pinned`, which also lists those served under an assumption. Only the pinned pages, control, enum and a table that runs no code
//! for the field. An empty text typed into a Text control of that ListPart's clean new-row line leaves it clean, so nothing is
//! stored for it (assumption `blank-enum-new-line-empty-values`). Entry points, all by `control_set_value_now` in
//! `controls.rs`: `blank_enum_list_rows_pinned`, `blank_enum_new_line_unchanged` and `blank_text_leaves_new_line`.

use super::part_line_cursor::{Header, HostOpen};
use super::pinned_shape::{PartStep, TestCall};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;
use al_builtins::value::RtType;

/// Where the cursor of the part stands (the probe's positions).
#[derive(Clone, Copy, PartialEq, Eq)]
enum LinePosition {
    /// An existing row (the probe's E).
    Existing,
    /// The new-row line that holds nothing typed, after Last and Next (N).
    NewClean,
    /// The new-row line after another control of the line was set (D).
    NewTyped,
    /// No position the probe measured.
    Other,
}

fn line_position(st: &St) -> LinePosition {
    let s = st.borrow();
    match (s.cursor, s.dirty) {
        (Cursor::Row, false) => LinePosition::Existing,
        (Cursor::NewLine, false) => LinePosition::NewClean,
        (Cursor::NewLine, true) => LinePosition::NewTyped,
        _ => LinePosition::Other,
    }
}

/// The calls of `blank_text_leaves_new_line`: at most one write into a host control, Last and Next of the part, then only
/// writes into controls of the part, one or more, the running one last. Returns the host control and the written part controls;
/// `None` for any other calls.
fn writes_after_last_next(steps: &[PartStep]) -> Option<(Option<usize>, Vec<usize>)> {
    use PageMethod as M;
    use PartStep::{Host, Own, OwnNo};
    use TestCall::{Page, Write};
    let (host_write, part_steps) = match steps {
        [Host(Write(k)), rest @ ..] => (Some(*k), rest),
        _ => (None, steps),
    };
    let [
        Own(Page(M::Last)) | OwnNo(Page(M::Last)),
        Own(Page(M::Next)) | OwnNo(Page(M::Next)),
        writes @ ..,
    ] = part_steps
    else {
        return None;
    };
    let writes = writes
        .iter()
        .map(|s| match s {
            Own(Write(w)) => Some(*w),
            _ => None,
        })
        .collect::<Option<Vec<_>>>()?;
    (!writes.is_empty()).then_some((host_write, writes))
}

impl Session {
    /// Whether `arg` typed into control `idx` of `st`, over a field of Rec of Enum `enum_id`, is in the pinned cell, every fact
    /// required:
    /// - the input: a Text of one space (:299-:302 `TextInput := ' '`, :305 `Format` of the member, which is ' ' by :401), the
    ///   Integer 0 (:316-:319; the first file's cells only) or the member itself (:322), none handed in through a Variant
    ///   (`from_variant`);
    /// - the enum: two members (ordinals 0 and 1) or, in the cells of `new_cell_pinned`, three (0, 1 and 2); the caption of 0 is
    ///   ' ' (one space), the others have a caption that is not blank; no
    ///   CaptionML; no enumextension extends it (:20-:26); the session language is 1033, the corpus run's default, so no
    ///   translation applies (the IR does not keep `Locked`, which only stops a translation);
    /// - the control: a field of Rec inside the repeater, declared by the page, whose only property is `ApplicationArea = All`
    ///   and which has no trigger (:76-:78, :97-:99); the field declares no property (:54-:58);
    /// - the page: a List opened by the test with OpenEdit (:341 `List.OpenEdit()`) in its plain view (primary key, no filter,
    ///   no marks), with no trigger, no property but the plain ones, no extension or subscriber, and only a repeater of fields
    ///   of Rec without a trigger (:64-:82 page 62430); or the
    ///   ListPart of `PART_PAGES` with exactly AutoSplitKey = true and DelayedInsert = true (:84-:89) on a Card the test opened
    ///   with OpenEdit (:239 `Host.OpenEdit()`) or, in the cells of `new_cell_pinned`, with OpenNew, whose table runs no code
    ///   (:36-:46) and which brought the part there by the steps of `new_cell_steps` (OpenView too, under the assumption);
    /// - the table: writing the field and storing the row run no code: no table trigger, no trigger on the field, no table
    ///   extension and no subscriber (:48-:62).
    pub(super) fn blank_enum_list_rows_pinned(
        &mut self,
        st: &St,
        idx: usize,
        enum_id: u32,
        arg: &Value,
        from_variant: bool,
    ) -> Result<bool, Signal> {
        let text_or_member = !from_variant
            && match arg {
                Value::Text(t) => t.as_str() == " ",
                Value::Enum(id, v) => *id == enum_id && *v == 0,
                _ => false,
            };
        let integer_zero = !from_variant && matches!(arg, Value::Integer(0));
        let Some(members) = self.blank_enum_members(enum_id) else {
            return Ok(false);
        };
        if !(text_or_member || integer_zero) || !self.has_source(st) || !self.blank_enum_control_pinned(st, idx) {
            return Ok(false);
        }
        let ir::Binding::Field(field) = page_of(&self.engine(), st).controls[idx].binding else {
            return Ok(false);
        };
        let table = self.table(&self.page_rec(st))?.object as usize;
        let page_type = self.engine().object_facts[st.borrow().object as usize]
            .page_type
            .clone();
        match page_type {
            Some(ir::PageType::List) => {
                let list_ok = members == 2
                    && st.borrow().test_open_edit()
                    && self.rec_view_is(st, 0)
                    && self.page_declares_within(st, &[], &[])
                    && self.controls_are_rec_fields(st, false);
                Ok(list_ok && self.table_runs_no_code_for(table, field))
            }
            Some(ir::PageType::Other(t)) if t == "listpart" => {
                let Some((_, open)) = self.measured_part_pages(st)? else {
                    return Ok(false);
                };
                if !self.table_runs_no_code_for(table, field) {
                    return Ok(false);
                }
                // The first file's cells: every line and every input, whatever the link and the headers.
                if members == 2 && open == HostOpen::Edit {
                    return Ok(true);
                }
                if !text_or_member {
                    return Ok(false);
                }
                let Some(clean) = self.blank_member_line(st, enum_id, field)? else {
                    return Ok(false);
                };
                if !clean {
                    assume(Assumption::BlankEnumNewLineEmptyValues);
                }
                Ok(true)
            }
            _ => Ok(false),
        }
    }

    /// Whether the line that part `st` stands on takes the blank member of enum `enum_id` typed over `field`: `None` when
    /// it is no line of the matrix, else whether the pins measured it (`true`) or only the assumption did.
    ///
    /// The line alone decides (`part_line_cursor.rs` owns how the part got there): a stored line that holds the Replace member,
    /// the new line that holds nothing typed, and under OpenNew the new line on which only Text fields or blank members were
    /// typed. How many members the enum has, how many lines and headers are stored and which calls brought the part to the line
    /// are no facts of the result. The merged pins (corpus:"EBN Enum Blank OpenNew Tests") measured one header with a key that is not blank,
    /// a line New() did not start, and one stored line under OpenEdit or none under OpenNew.
    fn blank_member_line(&mut self, st: &St, enum_id: u32, field: usize) -> Result<Option<bool>, Signal> {
        let Some(part) = self.key_linked_part(st)? else {
            return Ok(None);
        };
        let line = line_position(st);
        let on_line = match line {
            LinePosition::Existing => part.header == Header::Stored,
            LinePosition::NewClean => part.open != HostOpen::View,
            LinePosition::NewTyped => part.open == HostOpen::NewHeader && self.typed_text_or_blank_only(st),
            LinePosition::Other => false,
        };
        let held = if line == LinePosition::Existing { 1 } else { 0 };
        let held_ok =
            matches!(self.page_rec(st).borrow().fields[field], Value::Enum(id, v) if id == enum_id && v == held);
        // What the part shows after a call that raised an error was not measured.
        let failed = Self::part_steps(st).is_none() || part.host.borrow().tree_calls.iter().any(|c| c.failed);
        if !on_line || !held_ok || failed {
            return Ok(None);
        }
        let (one_header, lines) = self.header_and_lines(st, &part)?;
        let pinned_lines = match part.open {
            HostOpen::Edit => lines == 1,
            HostOpen::NewHeader => lines == 0,
            HostOpen::View => false,
        };
        Ok(Some(one_header && pinned_lines && !st.borrow().draft_from_new))
    }

    /// Every write the test made on part `st` before the running one went into a Text field control, or into a control whose
    /// field now holds ordinal 0 of an enum: what was typed, and how often, is no fact.
    fn typed_text_or_blank_only(&self, st: &St) -> bool {
        let Some(steps) = Self::part_steps(st) else {
            return false;
        };
        let engine = self.engine();
        let rec = self.page_rec(st);
        let earlier = steps.len().saturating_sub(1);
        steps[..earlier].iter().all(|s| {
            let PartStep::Own(TestCall::Write(c)) = s else {
                return true;
            };
            let ir::Binding::Field(f) = page_of(&engine, st).controls[*c].binding else {
                return false;
            };
            matches!(self.control_field(st, *c), Some(d) if matches!(d.ty, RtType::Text(_)))
                || matches!(rec.borrow().fields[f], Value::Enum(_, 0))
        })
    }

    /// Whether the empty text typed into control `idx` leaves the new-row line clean, so nothing is stored for it (BC 28.5
    /// gives no stored line after the Close, also when the blank enum member is typed next; assumption
    /// `blank-enum-new-line-empty-values`, corpus PR 2561). Pinned cell, every fact required: the ListPart of `PART_PAGES`
    /// with AutoSplitKey and DelayedInsert on a Card the test opened with OpenEdit, or with OpenNew after it typed the
    /// header's key, no stored row holding that key (`unsaved_host_key_free`); Last and Next and the writes of `line_writes`, none failed, the running write last (how many writes came before
    /// is no fact: the line is clean); the control is a Text field control of the line (`blank_enum_control_pinned`) over an
    /// empty value; neither table runs code; under OpenNew no row is stored under the link. A text from a Variant too.
    pub(super) fn blank_text_leaves_new_line(&mut self, st: &St, idx: usize, arg: &Value) -> Result<bool, Signal> {
        if !matches!(arg, Value::Text(t) if t.is_empty()) || line_position(st) != LinePosition::NewClean {
            return Ok(false);
        }
        let Some((key_ctl, writes)) = Self::part_steps(st).as_deref().and_then(writes_after_last_next) else {
            return Ok(false);
        };
        let Some(part) = self.key_linked_part(st)? else {
            return Ok(false);
        };
        if part.open == HostOpen::View
            || writes.last() != Some(&idx)
            || key_ctl.is_some() != (part.open == HostOpen::NewHeader)
            || part.host.borrow().tree_calls.iter().any(|c| c.failed)
            || !self.blank_enum_control_pinned(st, idx)
        {
            return Ok(false);
        }
        let ir::Binding::Field(field) = page_of(&self.engine(), st).controls[idx].binding else {
            return Ok(false);
        };
        if key_ctl
            .is_some_and(|k| page_of(&self.engine(), &part.host).controls[k].binding != ir::Binding::Field(part.key))
        {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let table = self.table(&rec)?.object as usize;
        let empty = matches!(&rec.borrow().fields[field], Value::Text(t) if t.is_empty());
        let cell = empty
            && self.table_runs_no_code_for(table, field)
            && (part.open == HostOpen::Edit || self.header_and_lines(st, &part)?.1 == 0);
        if cell {
            assume(Assumption::BlankEnumNewLineEmptyValues);
        }
        Ok(cell)
    }

    /// The enum facts of `blank_enum_list_rows_pinned`: the number of members (2: ordinals 0 and 1; 3: ordinals 0, 1 and 2),
    /// `None` for any other enum.
    fn blank_enum_members(&self, enum_id: u32) -> Option<usize> {
        let engine = self.engine();
        let e = &engine.program.objects[enum_id as usize];
        let caption = |v: i32| e.enum_captions.iter().find(|(w, _)| *w == v).map(|(_, c)| c.as_str());
        let extended = engine.program.objects.enum_extended(enum_id as usize);
        let members = match e.enum_values.as_slice() {
            [(0, _), (1, _)] => 2,
            [(0, _), (1, _), (2, _)] => 3,
            _ => return None,
        };
        let others_shown = (1..members as i32).all(|v| caption(v).is_some_and(|c| !c.trim().is_empty()));
        (caption(0) == Some(" ")
            && others_shown
            && e.enum_captions.len() == members
            && e.enum_captions_ml.is_empty()
            && !extended
            && al_builtins::format::FormatCtx::language(self) == 1033)
            .then_some(members)
    }

    /// The control facts of `blank_enum_list_rows_pinned`.
    fn blank_enum_control_pinned(&self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let control = &page.controls[idx];
        let in_repeater = control
            .parent
            .is_some_and(|p| page.controls[p].kind == ir::ControlKind::Repeater);
        let only_application_area = matches!(control.props.as_slice(), [(k, ir::PropVal::Lit(v))]
            if k == "applicationarea" && v.trim().eq_ignore_ascii_case("All"));
        let control_ok = control.kind == ir::ControlKind::Field
            && matches!(control.binding, ir::Binding::Field(_))
            && in_repeater
            && only_application_area
            && control.triggers.is_empty()
            && control.ext_triggers.is_empty()
            && control.owner.is_none();
        drop(engine);
        control_ok && self.control_field(st, idx).is_some_and(|f| f.properties.is_empty())
    }

    /// Whether the input in the pinned cell (`pinned`: `blank_enum_list_rows_pinned`) leaves the new-row line unchanged: the
    /// line holds nothing typed (cursor on the new-row line, not dirty) and `selected` is the value the control holds. The cell
    /// runs no validation code (no control, field, table or extension trigger and no subscriber), so nothing else would run.
    pub(super) fn blank_enum_new_line_unchanged(
        &self,
        st: &St,
        pinned: bool,
        selected: Option<&Value>,
        held: &Value,
    ) -> bool {
        let clean_line = {
            let s = st.borrow();
            s.cursor == Cursor::NewLine && !s.dirty
        };
        pinned
            && clean_line
            && matches!((selected, held), (Some(Value::Enum(a, x)), Value::Enum(b, y)) if a == b && x == y)
    }
}

/// The field declares `NotBlank = true`.
pub(super) fn field_not_blank(f: &ir::Field) -> bool {
    f.properties
        .iter()
        .any(|(k, v)| k.eq_ignore_ascii_case("NotBlank") && v.trim().eq_ignore_ascii_case("true"))
}
