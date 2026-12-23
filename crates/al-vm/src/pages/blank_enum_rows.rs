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
//! (not the Integer 0): the cells of `new_cell_pinned`. Only the pinned pages, control, enum and a table that runs no code
//! for the field. Entry points: `blank_enum_list_rows_pinned` and `blank_enum_new_line_unchanged` (by `control_set_value_now`
//! in `controls.rs`).

use super::pinned_shape::{PartStep, PinnedPart, TestCall};
use super::*;
use al_builtins::page_op::PageMethod;
use al_builtins::value::RtType;

/// The ListPart and its Card of the pin (corpus:page:"ENB Line Part" ListPart 62431 with AutoSplitKey and DelayedInsert,
/// no trigger, controls over fields of Rec; corpus:page:"ENB Head Card" Card 62432 with a field and the part, `SubPageLink = "Head No." =
/// field("No.")`).
const PART_PAGES: PinnedPart = PinnedPart {
    host_type: ir::PageType::Card,
    host_triggers: &[],
    part_triggers: &[],
    part_properties: &["autosplitkey", "delayedinsert"],
    part_variable_controls: false,
    part_variable_validate: false,
    part_field_validate_update: false,
    part_expression_controls: false,
    unlinked: false,
    card_part: false,
    view_filter: false,
    sibling_parts: false,
    user_filter: false,
    host_temporary: false,
    part_temporary: false,
};

/// How the test opened the Card of a ListPart (`Session::host_open`).
#[derive(Clone, Copy, PartialEq, Eq)]
enum HostOpen {
    Edit,
    NewHeader,
}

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

/// The cells of corpus:"EBN Enum Blank OpenNew Tests" (EnumBlankCaptionOpenNew.al, BC 27, 28 and 29) the text and the member
/// are typed in, by members of the enum, how the Card was opened and where the cursor stands:
/// - three members: OpenEdit at the new-row line and at an existing row (`EnumBlankOpenNew_Three_OpenEdit_NewRow`,
///   `EnumBlankOpenNew_Three_OpenEdit_ExistingRow`); OpenNew with the header's key typed at the new-row line, clean or after
///   Descr was typed (`EnumBlankOpenNew_Three_NewHeader_NewRow`, `..._NewHeader_NewRowAfterDescr`);
/// - two members: OpenNew with the key typed, clean and after Descr (`EnumBlankOpenNew_Two_NewHeader_NewRow`,
///   `..._NewHeader_NewRowAfterDescr`).
///
/// The two-member OpenEdit cells are the first file's (`blank_enum_list_rows_pinned`). OpenNew with no header field typed
/// (`..._NewBare_*`) is not served: it stores the host with its blank key, which `new_host_on_part_access` does not do for
/// Last and Next of a part.
fn new_cell_pinned(members: usize, open: HostOpen, line: LinePosition) -> bool {
    use HostOpen::{Edit, NewHeader};
    use LinePosition::{Existing, NewClean, NewTyped};
    matches!(
        (members, open, line),
        (3, Edit, NewClean | Existing) | (3, NewHeader, NewClean | NewTyped) | (2, NewHeader, NewClean | NewTyped)
    )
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
    ///   (:36-:46) and which brought the part there by the steps of `new_cell_steps`;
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
                let (host, _) = Self::tree_root(st);
                if !self.has_source(&host)
                    || !self.part_pages_are(st, &PART_PAGES)?
                    || !self.page_property_true(st, "AutoSplitKey")
                    || !self.page_property_true(st, "DelayedInsert")
                {
                    return Ok(false);
                }
                let Some(open) = self.host_open(&host)? else {
                    return Ok(false);
                };
                // A ListPart on a Card opened with OpenEdit, a two-member enum, every position and every input (the first
                // file); every other cell is the second file's, with the inputs it types (the text and the member).
                let cell_ok = if members == 2 && open == HostOpen::Edit {
                    true
                } else {
                    let line = line_position(st);
                    text_or_member
                        && new_cell_pinned(members, open, line)
                        && self.new_cell_steps(st, &host, idx, enum_id, field, open, line)?
                };
                let host_table = self.table(&self.page_rec(&host))?.object as usize;
                Ok(cell_ok && self.table_code_is(host_table, &[]) && self.table_runs_no_code_for(table, field))
            }
            _ => Ok(false),
        }
    }

    /// How the test opened the Card that hosts the part, `None` when it opened it any other way: OpenEdit; OpenNew (the
    /// probe's `NewHeader` when the steps of `new_cell_steps` follow: the key typed, nothing else on the header).
    fn host_open(&self, host: &St) -> Result<Option<HostOpen>, Signal> {
        if host.borrow().test_open_edit() {
            return Ok(Some(HostOpen::Edit));
        }
        let new_by_test = {
            let h = host.borrow();
            h.opened_new_by_test() && h.host.is_none() && !h.modal
        };
        if !new_by_test {
            return Ok(None);
        }
        Ok(Some(HostOpen::NewHeader))
    }

    /// Whether the test brought the part to the second file's cell the way the probe does (`RunCase`, EnumBlankCaptionOpenNew.al:221-:258
    /// of corpus:"EBN Enum Blank OpenNew Tests"), every fact required by equality:
    /// - the calls (`part_steps`), none raised an error: OpenEdit: `First` (existing row) or `Last` and `Next` (new-row line);
    ///   OpenNew: one value typed into the host control of the key, then `Last` and `Next` (both answer No: no line), with the new-row line made dirty by one
    ///   value typed into a Text control of the line (D); then the value typed into the enum control, the running call;
    /// - the host: the key one Code field without property, InitValue, TableRelation or AutoIncrement (:67-:69 `Code[20]`), and
    ///   the part's only link entry reads that field (:127 `SubPageLink = "Head No." = field("No.")`);
    /// - the lines stored under the link: one under OpenEdit (:161-:170 `Seed`), none under OpenNew; the control holds the
    ///   Replace member on the existing row (:324 `before=[Replace]`) and the blank member on the new-row line (:313).
    #[allow(clippy::too_many_arguments)]
    fn new_cell_steps(
        &mut self,
        st: &St,
        host: &St,
        idx: usize,
        enum_id: u32,
        field: usize,
        open: HostOpen,
        line: LinePosition,
    ) -> Result<bool, Signal> {
        use PageMethod as M;
        use PartStep::{Host, Own, OwnNo};
        use TestCall::{Page, Write};
        let Some(steps) = Self::part_steps(st) else {
            return Ok(false);
        };
        if host.borrow().tree_calls.iter().any(|c| c.failed) {
            return Ok(false);
        }
        let (key_ctl, typed_ctl, moves) = match (open, line, steps.as_slice()) {
            (HostOpen::Edit, LinePosition::Existing, [Own(Page(M::First)), Own(Write(w))]) if *w == idx => {
                (None, None, 1_i32)
            }
            (HostOpen::Edit, LinePosition::NewClean, [Own(Page(M::Last)), Own(Page(M::Next)), Own(Write(w))])
                if *w == idx =>
            {
                (None, None, 1_i32)
            }
            (
                HostOpen::NewHeader,
                LinePosition::NewClean,
                [
                    Host(Write(k)),
                    OwnNo(Page(M::Last)),
                    OwnNo(Page(M::Next)),
                    Own(Write(w)),
                ],
            ) if *w == idx => (Some(*k), None, 0),
            (
                HostOpen::NewHeader,
                LinePosition::NewTyped,
                [
                    Host(Write(k)),
                    OwnNo(Page(M::Last)),
                    OwnNo(Page(M::Next)),
                    Own(Write(d)),
                    Own(Write(w)),
                ],
            ) if *w == idx => (Some(*k), Some(*d), 0),
            _ => return Ok(false),
        };
        let engine = self.engine();
        let host_page = page_of(&engine, host);
        let part_page = page_of(&engine, st);
        let (_, Some(part_ctl)) = Self::tree_root(st) else {
            return Ok(false);
        };
        let host_table = self.table(&self.page_rec(host))?;
        // The host's key: one Code field, no property, InitValue, TableRelation or AutoIncrement.
        let [key] = host_table.keys[0].as_slice() else {
            return Ok(false);
        };
        let key_field = &engine.program.objects[host_table.object as usize]
            .table
            .as_ref()
            .map(|t| t.fields[*key].clone());
        let key_pinned = key_field.as_ref().is_some_and(|f| {
            matches!(f.ty, RtType::Code(_))
                && f.properties.is_empty()
                && f.init.is_none()
                && f.init_text.is_none()
                && !f.auto_increment
                && !f.relation
        });
        let key_typed = key_ctl.is_none_or(|k| host_page.controls[k].binding == ir::Binding::Field(*key));
        let linked = matches!(host_page.controls[part_ctl].part_link.as_ref().map(|l| l.entries.as_slice()),
            Some([ir::LinkEntry::Field(_, h)]) if h == key);
        let descr_typed = typed_ctl.is_none_or(|d| {
            matches!(part_page.controls[d].binding, ir::Binding::Field(f)
                if f != field && self.control_field(st, d).is_some_and(|c| matches!(c.ty, RtType::Text(_))))
        });
        drop(engine);
        if !(key_pinned && key_typed && linked && descr_typed) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let held = rec.borrow().fields[field].clone();
        let held_ok = matches!(held, Value::Enum(id, v) if id == enum_id
            && v == if line == LinePosition::Existing { 1 } else { 0 });
        let filters = rec.borrow().filters.clone();
        Ok(held_ok && self.stored_rows_passing(&rec, filters)? == moves)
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
