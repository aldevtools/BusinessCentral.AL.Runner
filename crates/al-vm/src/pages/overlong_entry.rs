//! A TestPage SetValue of a text longer than the control's Text or Code field (al-runner issue 11383). Entry points:
//! `overlong_entry` (the length message), `entry_is_validated` (who checks it at SetValue) and `HeldEntries`
//! (the entries nothing validates, which fail the page's save).
//! Measured, not yet pinned: corpus-pr2633:"LT OVL Tests" (corpus PR 2633, BC 28.5).

use super::first_last_stays::RowBefore;
use super::parts::Sync;
use super::*;
use crate::pages::array_element_editable::NewLineEntry;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::{PageMethod, PageOp, PageRecv};

/// What made the save of a page fail that holds an entry longer than its field.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum FailedBy {
    /// A step the client saves for: a move, New(), a Find, a filter, an action.
    Step,
    /// A SetValue on a control something validates.
    Validation,
    /// Close().
    Close,
}

/// An entry longer than its field: the text the control shows and the error the page's save raises; none for a FlowFilter field,
/// which no save writes (corpus-pr2633:"LT OVN Row Tests"/T1_Row_FT_Txt).
#[derive(Debug, Clone)]
struct HeldEntry {
    text: String,
    message: Option<String>,
}

/// A step of the client that takes a page off its row.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum ClientStep {
    /// To the first row: First(), and the start of a GoToKey or GoToRecord.
    ToFirst,
    /// One row on or back: Next(), Previous(), and each further row of a GoToKey or GoToRecord.
    Along,
    /// Last() called by the test.
    ToLast,
    /// From the last row to the line for a new row. The save fails there, and the page stays on its last row.
    OntoNewLine,
}

/// What decides the steps of a call on a page: its view, the row the call starts from and the row it looks for.
#[derive(Debug, Clone, Copy)]
struct Walk {
    /// First, Last, Next or Previous ends on another row than it starts from.
    other_row: bool,
    /// The place of the start row in the view: 0, 1, or 2 for any later row.
    start: usize,
    /// The place of the row a GoToKey or GoToRecord finds, likewise; `None` when it finds none.
    target: Option<usize>,
    /// The rows of the view, 3 for any more: after two of [`ClientStep::Along`] a third changes nothing.
    rows: usize,
    /// The page has a repeater.
    list: bool,
    /// The page has the line for a new row below its last row.
    new_line: bool,
}

impl Walk {
    /// The steps of the call `name` that leave a row, in order; none when the call stays on its row. GoToKey and GoToRecord go to
    /// the first row and then on, one row at a time, also from the row they look for. A missed key walks to the last row; a list
    /// then steps onto the line for a new row when it has one, a Card or Document walks back the same way
    /// (corpus:"W1 Nav Tests", GoToKey_Card_WhichRowsAreRead `goto_99_miss`; corpus-pr2633:"LT OVN Walk Tests", "LT OVN Last Row Tests").
    fn steps(self, name: PageMethod) -> Vec<ClientStep> {
        let along = |rows| std::iter::repeat_n(ClientStep::Along, rows);
        let to_first = |from: usize| (from > 0).then_some(ClientStep::ToFirst);
        let one = |step| self.other_row.then_some(step).into_iter().collect();
        match (name, self.target) {
            (PageMethod::First, _) => one(ClientStep::ToFirst),
            (PageMethod::Last, _) => one(ClientStep::ToLast),
            (PageMethod::Previous, _) => one(ClientStep::Along),
            (PageMethod::Next, _) if !self.other_row && self.new_line => vec![ClientStep::OntoNewLine],
            (PageMethod::Next, _) => one(ClientStep::Along),
            (_, Some(target)) => to_first(self.start).into_iter().chain(along(target)).collect(),
            (_, None) => {
                let last = self.rows.saturating_sub(1);
                let there = to_first(self.start).into_iter().chain(along(last));
                if self.list {
                    there.chain(self.new_line.then_some(ClientStep::OntoNewLine)).collect()
                } else {
                    there.chain(to_first(last)).chain(along(self.start)).collect()
                }
            }
        }
    }
}

/// The keys of the rows a list has read from the first row it serves on, and whether those are `all` rows it serves.
struct RowsHeld {
    keys: Vec<Vec<Value>>,
    all: bool,
}

/// The entries longer than their field that the controls of a page show and its row does not hold, by control index, and
/// whether a save has failed on them. A failed save clears nothing: the page keeps every entry, stores nothing any more and its
/// next Close succeeds (corpus-pr2633:"LT OVH Row Tests"). Only the methods below change it.
#[derive(Debug, Clone, Default)]
pub struct HeldEntries {
    entries: std::collections::BTreeMap<usize, HeldEntry>,
    failed: Option<FailedBy>,
    /// The key of the host's row while a part holds the entry.
    host_row: Option<Vec<Value>>,
}

/// What [`overlong_set_value`] knows of one SetValue: how it raises a length message (`bound` for the control's own entry,
/// `held` for one the page holds) and `measured`, the answer of `measured_position` for the entry.
pub(super) struct Refusals<'a> {
    pub measured: bool,
    pub bound: &'a dyn Fn(String) -> Signal,
    pub held: &'a dyn Fn(String) -> Signal,
}

impl HeldEntries {
    fn put(&mut self, idx: usize, text: String, message: Option<String>) {
        self.entries.insert(idx, HeldEntry { text, message });
    }

    /// The next SetValue of control `idx` replaces its entry.
    pub(super) fn remove(&mut self, idx: usize) {
        self.entries.remove(&idx);
    }

    /// A save failed; the first reason stays.
    fn fail(&mut self, by: FailedBy) {
        self.failed.get_or_insert(by);
    }

    /// The error of the save: the entry of the first control in page order (corpus-pr2633:"LT OVH Row Tests"/D_Two_Rev_Close).
    fn first_message(&self) -> Option<&str> {
        self.entries.values().find_map(|e| e.message.as_deref())
    }

    /// The error the next save fails with; `None` when nothing is held or a save has failed already.
    pub(super) fn unsaved(&self) -> Option<String> {
        self.failed
            .map_or_else(|| self.first_message().map(str::to_string), |_| None)
    }

    pub(super) fn failed(&self) -> Option<FailedBy> {
        self.failed
    }

    /// The text control `idx` shows instead of the row's value.
    pub(super) fn text(&self, idx: usize) -> Option<&str> {
        self.entries.get(&idx).map(|e| e.text.as_str())
    }

    /// No entry a save fails on and no failed save: the page saves and closes as any page.
    pub fn is_untouched(&self) -> bool {
        self.first_message().is_none() && self.failed.is_none()
    }
}

/// The message of a text longer than the `max` characters of its field.
pub(super) fn length_message(text: &str, max: usize) -> String {
    let len = Value::text_len(text);
    format!("The length of the string is {len}, but it must be less than or equal to {max} characters. Value: {text}")
}

/// The message of a Numeric control or field about an entry with another character.
pub(super) fn not_numeric_message(text: &str, caption: &str) -> String {
    format!(
        "Your entry of '{text}' is not an acceptable value for '{caption}'. Only numeric characters are allowed in field."
    )
}

impl Session {
    /// The validation message of an entry longer than the control's Text or Code field allows, with the entry as the field
    /// would hold it, if it is one: a Text variable given too many characters (corpus:"Probe Page Variable MinMax"/DecimalVariable_OutsideTheBounds_RaisesATestValidationError),
    /// a table field's overlong text (corpus:"LT P81 Page Validate"/TestPage_SetValue_NameTooLong). A Code entry is
    /// upper-cased and trimmed before the check (corpus-pr2633:"LT OVL Tests"). A Code control of a request page, and
    /// one where `measured` (`measured_position`) is false, is not measured and is checked by the conversion that follows.
    fn overlong_entry(
        &self,
        st: &St,
        idx: usize,
        ty: &RtType,
        parsed: &Value,
        measured: bool,
    ) -> Option<(String, String)> {
        let (max, t) = match (ty, parsed) {
            (RtType::Text(Some(max)), Value::Text(t)) => (*max as usize, t.to_string()),
            (RtType::Code(Some(max)), Value::Text(t) | Value::Code(t))
                if self.global_record_code(st, idx, ty) || (!self.is_request_page(st) && measured) =>
            {
                (*max as usize, t.trim().to_uppercase())
            }
            _ => return None,
        };
        let len = Value::text_len(&t);
        (len > max).then(|| (length_message(&t, max), t))
    }

    /// A control bound to a field of the page's record.
    fn record_field_control(&self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        let ctl = &page_of(&engine, st).controls[idx];
        matches!(ctl.binding, ir::Binding::Field(_)) && ctl.var_field.is_none()
    }

    /// A control bound to a field of a global record, on a page with no source table.
    pub(super) fn global_record_control(&self, st: &St, idx: usize) -> bool {
        page_of(&self.engine(), st).controls[idx].var_field.is_some() && !self.has_source(st)
    }

    /// A Code control of one (corpus:"TP NoSource GlobalRec SetValue").
    fn global_record_code(&self, st: &St, idx: usize, ty: &RtType) -> bool {
        matches!(ty, RtType::Code(_)) && self.global_record_control(st, idx)
    }

    /// A control bound to a field of the primary key of the page's source table.
    fn key_field_control(&self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        let ir::Binding::Field(pos) = page_of(&engine, st).controls[idx].binding else {
            return false;
        };
        if !self.has_source(st) {
            return false;
        }
        let table = self.page_rec(st).borrow().table as usize;
        engine.program.objects[table]
            .table
            .as_ref()
            .is_some_and(|t| t.keys.first().is_some_and(|k| k.contains(&pos)))
    }

    /// Whether page `st` stands where it holds an overlong entry: a page with no source table, a row, a new line, the line below the
    /// rows of a list and the blank line of an empty list, and of a list or list part a filter or the part link left empty.
    /// A page without a repeater opened over an empty view raises instead (T1_Empty_PT_Txt).
    /// corpus-pr2633:"LT OVN List Tests"/T1_LEmpty_PT_Txt, T1_LEmpty_No_Txt, T1_LNext_No_Txt
    /// corpus-pr2633:"LT OVN View Tests"/T4_LEditF_T_Long, T4_LNewF_C_Int, T4_PLink_T_Long, T4_PFilt_C_Long
    /// `false` also while `text` fits the field: the view is counted for a too long entry only.
    pub(super) fn measured_position(&mut self, st: &St, ty: &RtType, text: &str) -> Result<bool, Signal> {
        let (RtType::Text(Some(max)) | RtType::Code(Some(max))) = ty else {
            return Ok(false);
        };
        let upper = matches!(ty, RtType::Code(_)).then(|| text.to_uppercase());
        if Value::text_len(upper.as_deref().unwrap_or(text)) <= *max as usize {
            return Ok(false);
        }
        if !self.has_source(st) {
            return Ok(true);
        }
        let (cursor, draft) = {
            let s = st.borrow();
            (s.cursor, s.draft)
        };
        Ok(match cursor {
            Cursor::Row => true,
            Cursor::NewLine => draft || self.is_list(st) || self.view_row_count(st)? > 0,
            Cursor::None => self.is_list(st) && self.view_row_count(st)? == 0,
        })
    }

    /// Whether something validates an entry of control `idx`, so that BC raises its length at SetValue (corpus-pr2633:"LT OVL Tests"):
    /// a variable or global-record control; an OnValidate of the control or the table field; an OnBeforeValidate or
    /// OnAfterValidate of `modify` in a table or page extension; a subscriber to a validate event of the table's or the page's
    /// field, a manual one that is not bound too; a TableRelation of the field or the control; a FlowField, editable or not
    /// (corpus-pr2633:"LT OVH Shape Tests"/E_FlowField, E_FlowFieldEditable).
    pub(super) fn entry_is_validated(&self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let ctl = &page.controls[idx];
        if !matches!(ctl.binding, ir::Binding::Field(_)) || ctl.var_field.is_some() {
            return true;
        }
        let Some(field) = self.control_field(st, idx) else {
            return true;
        };
        if ctl.trigger("onvalidate").is_some()
            || ctl
                .ext_triggers
                .iter()
                .any(|(n, _, _)| n == "onbeforevalidate" || n == "onaftervalidate")
            || ctl.prop("tablerelation").is_some()
            || field.on_validate.is_some()
            || !field.ext_before_validate.is_empty()
            || !field.ext_after_validate.is_empty()
            || field.relation
            || (!field.stored && !field.flow_filter)
        {
            return true;
        }
        let page_object = st.borrow().object as usize;
        let table = self.page_rec(st).borrow().table as usize;
        let listens = |object: usize, names: &[&str]| {
            ["onbeforevalidateevent", "onaftervalidateevent"].iter().any(|ev| {
                engine
                    .events
                    .subscribers
                    .get(&(object, ev.to_string()))
                    .is_some_and(|v| {
                        v.iter()
                            .any(|s| s.element.is_empty() || names.iter().any(|n| s.element.eq_ignore_ascii_case(n)))
                    })
                    || names
                        .iter()
                        .any(|n| engine.events.missing_for(object, ev, Some(n)).is_some())
            })
        };
        listens(table, &[&field.name]) || listens(page_object, &[&ctl.name, &field.name])
    }

    /// Whether page `st` stands on a row not stored yet and holds an entry in its primary key, in another control than `idx`: the
    /// row has no key, so nothing is inserted (corpus-pr2633:"LT OVH Shape Tests"/E_Key_New, E_Key_Delay).
    fn holds_key_of_new_row(&self, st: &St, idx: Option<usize>) -> bool {
        if !st.borrow().draft || !Self::holds_unsaved(st) {
            return false;
        }
        let held: Vec<usize> = st.borrow().held_entries.entries.keys().copied().collect();
        held.into_iter()
            .any(|i| Some(i) != idx && self.key_field_control(st, i))
    }

    /// Closes ConfirmationDialog `st`, whose entry its close raises (corpus-pr2633:"LT OVH Shape Tests"/E_Conf_Close).
    fn closed_with_entry(&mut self, st: &St, message: &str) -> Signal {
        self.mark_closed(st);
        error_code(
            format!("{}\\\\{message}", super::relation_lookup_close::CLOSING_ERRORS),
            "TestWrapped",
        )
    }

    /// Yes and No on a ConfirmationDialog that holds an entry: Yes leaves it open, No closes it and raises the entry
    /// (corpus-pr2633:"LT OVH Shape Tests"/E_Conf_Yes, E_Conf_No, "LT OVH Modal Tests"/G_Conf_Yes, G_Conf_No).
    fn dialog_action_with_entry(&mut self, st: &St, name: &str) -> Option<Result<Value, Signal>> {
        let message = st.borrow().held_entries.unsaved()?;
        match name {
            "Yes" => {
                assume(Assumption::OverlongEntryHeldForSave);
                Some(Ok(Value::Null))
            }
            "No" => {
                assume(Assumption::OverlongEntryHeldForSave);
                let raised = self.closed_with_entry(st, &message);
                st.borrow_mut().result = Some("No".into());
                Some(Err(raised))
            }
            _ => None,
        }
    }

    /// RunModal answers None for a page tree that held an entry to its end, but LookupCancel after a Cancel in the handler
    /// (corpus-pr2633:"LT OVH Modal Tests"/G_Card_OK, G_CardLookup_Cancel, G_CardLookup_Close, G_Host_Part_OK). A ConfirmationDialog keeps its action.
    pub(super) fn modal_result_with_entry(&self, st: &St, left_open: bool) {
        let cancelled = !left_open && st.borrow().result.as_deref() == Some("LookupCancel");
        if !cancelled && !self.is_confirmation_dialog(st) && self.closes_without_triggers(st) {
            st.borrow_mut().result = Some("None".into());
        }
    }

    /// Whether the errors about an entry longer than its field leave out the hint to refresh the page: on a row that is not stored
    /// yet (corpus-pr2633:"LT OVH Row Tests"/A_Delay_ValidLong_Trig, corpus-pr2633:"LT OVH Shape Tests"/E_NumKey_New_Letters) and
    /// on a ConfirmationDialog or a StandardDialog that holds one (K_Trig, corpus-pr2633:"LT OVN Step Tests"/T2_Std_h_Trig).
    pub(super) fn held_error_without_hint(&self, st: &St) -> bool {
        st.borrow().draft
            || (Self::holds_unsaved(st) && (self.is_confirmation_dialog(st) || self.is_standard_dialog(st)))
    }

    fn is_navigate_page(&self, st: &St) -> bool {
        self.engine.object_facts[st.borrow().object as usize].page_type == Some(al_ir::PageType::NavigatePage)
    }

    fn is_standard_dialog(&self, st: &St) -> bool {
        self.engine().object_facts[st.borrow().object as usize].page_type_lower() == "standarddialog"
    }

    /// Whether page `st` closes without OnQueryClosePage and OnClosePage: it or an open part of it holds an entry or has failed to
    /// save one, however it closes (corpus-pr2633:"LT OVN Step Tests"/T2_Card_h_Close, T2_Card_s_Close,
    /// corpus-pr2633:"LT OVN Modal Tests"/M_Card_h_OK, M_Card_v_Open, corpus-pr2633:"LT OVN StepPart Tests"/SH_h_Close).
    pub(super) fn closes_without_triggers(&self, st: &St) -> bool {
        let touched = |p: &St| !p.borrow().held_entries.is_untouched();
        let held = {
            let s = st.borrow();
            touched(st) || s.parts.iter().chain(&s.closed_parts).any(|(_, p)| touched(p))
        };
        if held {
            assume(Assumption::OverlongEntryHeldForSave);
        }
        held
    }

    /// `CurrPage.Update` on a host: its parts read their rows again and an entry one holds, failed or not, is gone
    /// (corpus-pr2633:"LT OVN StepPart Tests"/SH_h_HUpd, SH_s_HUpd, NS_h_HUpd).
    pub(super) fn drop_held_parts(&mut self, host: &St) {
        for part in Self::parts_that_are_open(host) {
            if part.borrow().held_entries.is_untouched() {
                continue;
            }
            assume(Assumption::OverlongEntryHeldForSave);
            if !part.borrow().draft {
                self.page_rec(&part).borrow_mut().fields = self.page_xrec_fields(&part).into();
            }
            let mut s = part.borrow_mut();
            s.dirty = false;
            s.held_entries = HeldEntries::default();
        }
    }

    /// Whether page `st` holds an entry its next save fails with.
    pub(super) fn holds_unsaved(st: &St) -> bool {
        let s = st.borrow();
        s.open && s.held_entries.unsaved().is_some()
    }

    /// The open parts of page `st`.
    pub(super) fn parts_that_are_open(st: &St) -> Vec<St> {
        let s = st.borrow();
        s.parts
            .iter()
            .map(|(_, p)| p.clone())
            .filter(|p| p.borrow().open)
            .collect()
    }

    /// The save of page `st` fails on its entry at a step: nothing is stored, no error reaches the test, GetLastErrorText holds
    /// it and the page counts one error (corpus-pr2633:"LT OVH Row Tests"/D_Two_Next). A page that holds nothing is left alone.
    fn fail_at_step(&mut self, st: &St) -> Result<(), Signal> {
        let Some(message) = st.borrow().held_entries.unsaved() else {
            return Ok(());
        };
        assume(Assumption::OverlongEntryHeldForSave);
        // The parts take no new line any more, New() on them is refused: Next() on a part's last row answers No
        // (corpus-pr2633:"LT OVN Own Row Tests", "LT OVN Part Call Tests"). Those of a NavigatePage keep it.
        let parts = if self.is_navigate_page(st) {
            Vec::new()
        } else {
            Self::parts_that_are_open(st)
        };
        for part in parts {
            let mut p = part.borrow_mut();
            if p.cursor == Cursor::Row && !p.draft {
                p.new_line = false;
            } else if p.draft && !p.dirty && !p.new_by_call && p.window.is_empty() {
                // A part without rows stood on that line: it has no row now and its fields read ''
                // (corpus-pr2633:"LT OVN First Call Tests"/Draft_FldC_Val_long, Draft_FldC_Next_long).
                p.new_line = false;
                p.draft = false;
                p.cursor = Cursor::None;
            }
        }
        {
            let mut s = st.borrow_mut();
            s.held_entries.fail(FailedBy::Step);
            s.dirty = false;
            s.errors.push((usize::MAX, message.clone()));
        }
        match error_code(message, "StringLengthExceeded") {
            Signal::Error(e) => self.hold_error(*e),
            other => Err(other),
        }
    }

    /// The other pages of the tree a SetValue or an action on part `st` saves first: its host and the host's other parts
    /// (corpus-pr2633:"LT OVH Part Tests"/C_HostHeld_PartSet, D_PartB_Valid).
    fn fail_tree_of_part(&mut self, st: &St) -> Result<(), Signal> {
        let host = Self::top_page(st);
        if Rc::ptr_eq(&host, st) {
            return Ok(());
        }
        self.fail_at_step(&host)?;
        for part in Self::parts_that_are_open(&host)
            .into_iter()
            .filter(|p| !Rc::ptr_eq(p, st))
        {
            self.fail_at_step(&part)?;
        }
        Ok(())
    }

    /// What a page whose save fails, or has failed, on an entry answers to a step the client saves for: nothing moves, nothing
    /// is stored (corpus-pr2633:"LT OVH Row Tests"/B_FindFirst, B_SetFilter). `None`: no such step.
    fn failed_page_answer(&self, st: &St, name: PageMethod) -> Option<Value> {
        Some(match name {
            PageMethod::Next
            | PageMethod::Previous
            | PageMethod::GoToKey
            | PageMethod::GoToRecord
            | PageMethod::FindFirstField
            | PageMethod::FindNextField
            | PageMethod::FindPreviousField => Value::Boolean(false),
            PageMethod::First => Value::Boolean(!self.is_list(st)),
            PageMethod::Last => Value::Boolean(true),
            PageMethod::New => Value::Null,
            _ => return None,
        })
    }

    /// `TestPage.*` on a page that holds an entry or whose save failed on one; `None` when the method goes on as on any page.
    pub(super) fn held_entry_page_step(
        &mut self,
        st: &St,
        name: PageMethod,
        args: &[Value],
    ) -> Option<Result<Value, Signal>> {
        if !st.borrow().open {
            return None;
        }
        if let Err(e) = self.first_part_call_fails_host(st, name) {
            return Some(Err(e));
        }
        let failed = st.borrow().held_entries.failed();
        if let Some(answer) = self.call_on_part_of_failed_host(st, name, false) {
            return Some(answer);
        }
        if failed.is_none() && !Self::holds_unsaved(st) {
            return None;
        }
        // New() where the page denies it saves nothing: it raises that denial, and the entry stays as it was, held or failed, on
        // every page type (corpus-pr2633:"LT OVN New Denied Tests"/L3_New_long, CD3_New_long, NP3_New_long) and on a part
        // (standalone-r9-new-on-closed-lists-11383: PartOwn).
        if name == PageMethod::New {
            match self.insert_denied(st) {
                Ok(false) => {}
                Ok(true) => {
                    assume(Assumption::OverlongEntryHeldForSave);
                    return None;
                }
                Err(e) => return Some(Err(e)),
            }
        }
        let answer = self.failed_page_answer(st, name)?;
        if failed.is_none() && self.is_confirmation_dialog(st) {
            if name == PageMethod::New && (!st.borrow().draft || self.dialog_on_opened_line(st)) {
                // New() raises the entry of a stored row, or of the line OpenNew() opened, and closes the dialog (K_New,
                // corpus-pr2633:"LT OVN Dialog Tests"/D_K_New); on a later new row it goes on (K_New_New).
                assume(Assumption::OverlongEntryHeldForSave);
                let message = st.borrow().held_entries.unsaved()?;
                self.mark_closed(st);
                return Some(Err(error_code(message, "StringLengthExceeded")));
            }
            // Every other step goes on and drops the entry with the edit (`save_left_row`).
            return None;
        }
        let result_used = self.ret_used;
        Some(
            self.step_with_own_entry(st, name, args, answer)
                .and_then(|(fails, answer)| {
                    if fails {
                        self.fail_at_step(st)?;
                    }
                    // A call that finds nothing raises when its result is not used, whether the save failed or not;
                    // FindNextField and FindPreviousField raise nothing (corpus-pr2633:"LT OVN Miss Tests").
                    match (name, &answer) {
                        (
                            PageMethod::FindFirstField | PageMethod::GoToKey | PageMethod::GoToRecord,
                            Value::Boolean(false),
                        ) => Self::find_field_miss(result_used),
                        _ => Ok(answer),
                    }
                }),
        )
    }

    /// Whether the call `name` fails the save of page `st`, which holds an entry itself, and what it answers; `answer` is that of
    /// a call that looks for another row. A page without a repeater saves at every call, one that stays on its row too. A list
    /// saves at the first step that leaves its row ([`Walk::steps`]), and at Last() on its last row when it has the line for a new
    /// row; else the entry stays held. A call that looks for the row the page stands on answers Yes in both cases
    /// (corpus-pr2633:"LT OVN Own Row Tests").
    fn step_with_own_entry(
        &mut self,
        st: &St,
        name: PageMethod,
        args: &[Value],
        answer: Value,
    ) -> Result<(bool, Value), Signal> {
        let on_row = {
            let s = st.borrow();
            s.cursor == Cursor::Row && !s.draft
        };
        // A search from the row on starts with the step Next() or Previous() takes; that one decides.
        let step = match name {
            PageMethod::FindNextField => PageMethod::Next,
            PageMethod::FindPreviousField => PageMethod::Previous,
            other => other,
        };
        let looks_for_row = matches!(
            step,
            PageMethod::GoToKey | PageMethod::GoToRecord | PageMethod::FindFirstField
        );
        let one_step = matches!(
            step,
            PageMethod::First | PageMethod::Last | PageMethod::Next | PageMethod::Previous
        );
        if !on_row || !(looks_for_row || one_step) || !self.has_source(st) {
            return Ok((true, answer));
        }
        let rec = self.page_rec(st);
        let own = self.row_key(&rec)?;
        let found = match args.first() {
            _ if !looks_for_row => false,
            Some(Value::Record(r)) => Self::same_key(&self.row_key(r)?, &own),
            _ if name == PageMethod::FindFirstField => self.own_row_shows(st, args)?,
            _ => Self::same_key(args, &own),
        };
        if !self.is_list(st) {
            return Ok((true, if found { Value::Boolean(true) } else { answer }));
        }
        let back = matches!(step, PageMethod::First | PageMethod::Previous);
        let other_row = one_step && self.serves_row_beyond(st, &own, back)?;
        let walk = self.walk(st, step, &own, found.then_some(&own), other_row)?;
        let answer = if found || (name == PageMethod::First && !other_row) {
            Value::Boolean(true)
        } else {
            answer
        };
        if !walk.steps(step).is_empty() || (name == PageMethod::Last && walk.new_line) {
            return Ok((true, answer));
        }
        assume(Assumption::OverlongEntryHeldForSave);
        Ok((false, answer))
    }

    /// Whether list `st` serves a row before (`back`) or after the row with key `own` it stands on. The rows its OnFindRecord and
    /// OnNextRecord serve decide, not the table (corpus-pr2633:"LT OVN Row Trigger Tests"/EndNNI_Next_long,
    /// Buf1NI_Next_long, BufMNI_Next_long).
    /// A row before it is one before it in the rows from the first one on, also where OnNextRecord answers 0 backwards
    /// (TrgMid EndP_Prev).
    fn serves_row_beyond(&mut self, st: &St, own: &[Value], back: bool) -> Result<bool, Signal> {
        if !self.serves_rows_from_triggers(st) {
            let rec = self.page_rec(st);
            return self.gate_read(|s| s.host_row_beyond(&rec, if back { -1 } else { 1 }));
        }
        if back {
            let first = self.served_row_keys(st, 1)?;
            return Ok(first.first().is_some_and(|key| !Self::same_values(key, own)));
        }
        if let Some(held) = Self::rows_held_from_the_first(st)
            && let Some(at) = held.keys.iter().position(|key| Self::same_values(key, own))
            && (held.all || at + 1 < held.keys.len())
        {
            return Ok(at + 1 < held.keys.len());
        }
        self.keeping_row(st, |s| s.nav_next(st, 1))
    }

    fn serves_rows_from_triggers(&self, st: &St) -> bool {
        ["onfindrecord", "onnextrecord"].iter().any(|t| self.declares(st, t))
    }

    /// The rows list `st` has read from the first row it serves on. BC does not run OnFindRecord or OnNextRecord again for them
    /// (corpus-pr2633:"LT OVN Own Row Tests").
    fn rows_held_from_the_first(st: &St) -> Option<RowsHeld> {
        let s = st.borrow();
        (s.window.from_start && !s.window.is_empty()).then(|| RowsHeld {
            keys: s.window.iter().map(|row| row.key.clone()).collect(),
            all: s.window.short_or_whole(),
        })
    }

    /// The keys of the first rows page `st` serves, `most` at the most.
    fn served_row_keys(&mut self, st: &St, most: usize) -> Result<Vec<Vec<Value>>, Signal> {
        let rec = self.page_rec(st);
        let mut keys = Vec::new();
        if !self.serves_rows_from_triggers(st) {
            for fields in self.gate_read(|s| s.view_rows(&rec, most))? {
                let row = Rc::new(RefCell::new(rec.borrow().clone()));
                row.borrow_mut().fields = fields.into();
                keys.push(self.row_key(&row)?);
            }
            return Ok(keys);
        }
        if let Some(mut held) = Self::rows_held_from_the_first(st).filter(|h| h.all || h.keys.len() >= most) {
            held.keys.truncate(most);
            return Ok(held.keys);
        }
        self.keeping_row(st, |s| {
            let mut more = s.nav_find(st, "-")?;
            while more {
                keys.push(s.row_key(&rec)?);
                more = keys.len() < most && s.nav_next(st, 1)?;
            }
            Ok(keys)
        })
    }

    /// Runs `f`, which moves the record of page `st`, and puts the record back.
    fn keeping_row<T>(&mut self, st: &St, f: impl FnOnce(&mut Self) -> Result<T, Signal>) -> Result<T, Signal> {
        let rec = self.page_rec(st);
        let before = rec.borrow().clone();
        let result = self.gate_read(f);
        *rec.borrow_mut() = before;
        result
    }

    /// Whether FindFirstField(`args`) stops on the row page `st` stands on: its control shows the value there, the text of an entry
    /// it holds too. An earlier row that shows the value too changes nothing: the step to the first row fails, so the search starts
    /// on the row the page stays on (corpus-pr2633:"LT OVN Own Find Tests").
    fn own_row_shows(&mut self, st: &St, args: &[Value]) -> Result<bool, Signal> {
        let (Some(Value::TestControl(c)), Some(wanted)) = (args.first(), args.get(1)) else {
            return Ok(false);
        };
        let ControlTarget::Control(idx) = control_of(c).target else {
            return Ok(false);
        };
        Ok(Self::variant_matches(&self.control_value(st, idx)?, wanted))
    }

    /// The first call on part `part` since its host opened saves the host, whatever the call `name` is, however the part is linked
    /// and whichever other part was called before. On an entry the host holds for its row, stored or temporary, the save fails,
    /// nothing is raised and the call goes on (corpus-pr2633:"LT OVN Part Call Tests"); a later call on the part saves nothing
    /// (corpus-pr2633:"LT OVH Part Tests"/C_HostHeld_PartNext). A ConfirmationDialog keeps the entry for its Close. A SetValue saves the whole tree
    /// (`fail_tree_of_part`).
    fn first_part_call_fails_host(&mut self, part: &St, name: PageMethod) -> Result<(), Signal> {
        let host = Self::top_page(part);
        if name == PageMethod::SetValue
            || part.borrow().part_accessed
            || Rc::ptr_eq(&host, part)
            || !Self::holds_unsaved(&host)
            || !self.has_source(part)
            || self.is_confirmation_dialog(&host)
            || !self.edits_saved_row(&host)?
        {
            return Ok(());
        }
        self.fail_at_step(&host)
    }

    /// Whether page `host` is a ConfirmationDialog that holds an entry: a first call on a part, a field read too, saves nothing and
    /// raises nothing, the entry stays for Close (corpus-pr2633:"LT OVN First Call Tests"/FldCD_Val_long, NoLCD_Val_long,
    /// Two_CD_V1SV2_long).
    pub(super) fn keeps_entry_at_part_call(&self, host: &St) -> bool {
        let keeps = self.is_confirmation_dialog(host) && Self::holds_unsaved(host);
        if keeps {
            assume(Assumption::OverlongEntryHeldForSave);
        }
        keeps
    }

    /// The parts of `st` that [`Self::sync_parts_with`] reads for `how`: a part that holds an entry keeps what it shows.
    pub(super) fn parts_without_held_entry(
        &mut self,
        st: &St,
        how: Sync,
        parts: Vec<(usize, St)>,
    ) -> Result<Vec<(usize, St)>, Signal> {
        // Whether the call can leave the row a part's held entry belongs to. Every kind chooses.
        let left_row = match how {
            Sync::Move { .. } | Sync::GoToKeyMoved | Sync::Plain => !st.borrow().draft,
            // Only New() keeps the part's save: a filter that leaves no row also stands on a new line, and fails it
            // (corpus-pr2633:"LT OVN Move Tests"/Card_FiltNone, List_FiltNone).
            Sync::HostRows => {
                let s = st.borrow();
                !(s.draft && s.draft_from_new)
            }
            Sync::Open | Sync::Stayed | Sync::PassedRow | Sync::PlainPassedRow => false,
        };
        let mut reading = Vec::with_capacity(parts.len());
        for (i, child) in parts {
            if !self.keeps_held_part(st, &child, left_row)? {
                reading.push((i, child));
            }
        }
        Ok(reading)
    }

    /// The [`Walk`] of the call `name` on page `st` from the row with key `start`. Only a GoToKey or GoToRecord, which finds the
    /// row `target`, reads the view.
    fn walk(
        &mut self,
        st: &St,
        name: PageMethod,
        start: &[Value],
        target: Option<&Vec<Value>>,
        other_row: bool,
    ) -> Result<Walk, Signal> {
        let rows = if matches!(
            name,
            PageMethod::First | PageMethod::Last | PageMethod::Next | PageMethod::Previous
        ) {
            Vec::new()
        } else {
            self.served_row_keys(st, 3)?
        };
        let place = |key: &[Value]| rows.iter().position(|r| Self::same_values(r, key)).unwrap_or(2);
        Ok(Walk {
            other_row,
            start: place(start),
            target: target.map(|key| place(key)),
            rows: rows.len(),
            list: self.is_list(st),
            new_line: st.borrow().new_line,
        })
    }

    /// The call `name` on part `st`, or on a control of it (`on_control`), after the host's save failed on an entry; `None` when it
    /// goes on as on any page. After a failure at a step the part takes no new line and its fields say they are not editable, but a
    /// SetValue still writes them (corpus-pr2633:"LT OVN Part Call Tests"). After one at Close or at a validated SetValue only reads
    /// are measured (corpus-pr2633:"LT OVH Part Tests"/C_HostHeld_PartSet).
    fn call_on_part_of_failed_host(
        &mut self,
        st: &St,
        name: PageMethod,
        on_control: bool,
    ) -> Option<Result<Value, Signal>> {
        let host = Self::top_page(st);
        if Rc::ptr_eq(&host, st) {
            return None;
        }
        let failed = host.borrow().held_entries.failed()?;
        match name {
            PageMethod::Value | PageMethod::ValidationErrorCount => None,
            // The part of a NavigatePage goes on as before: New(), Next() to its new line, Editable()
            // (corpus-pr2633:"LT OVN First Call Tests"/FldNP_PNewPNext_long, NoLNP_PNewPNext_long).
            _ if failed == FailedBy::Step && self.is_navigate_page(&host) => None,
            PageMethod::New if failed == FailedBy::Step => {
                assume(Assumption::OverlongEntryHeldForSave);
                Some(Err(self.new_denied_error(st).unwrap_or_else(|refused| refused)))
            }
            PageMethod::Editable if failed == FailedBy::Step && on_control => {
                assume(Assumption::OverlongEntryHeldForSave);
                Some(Ok(Value::Boolean(false)))
            }
            _ if failed == FailedBy::Step => None,
            _ => Some(unsupported(format!(
                "{name} on a part of a page whose save failed on an entry longer than its field (not pinned)"
            ))),
        }
    }

    /// `TestField.*`, `TestAction.*` and `TestFilter.*` in a page tree that holds an entry or whose save failed on one; `None`
    /// when the method goes on as on any page (corpus-pr2633:"LT OVH Row Tests", "LT OVH Part Tests").
    pub(super) fn held_entry_control_step(
        &mut self,
        c: &ControlRef,
        m: PageMethod,
        args: usize,
    ) -> Option<Result<Value, Signal>> {
        let st = &c.page;
        if !st.borrow().open {
            return None;
        }
        if let Err(e) = self.first_part_call_fails_host(st, m) {
            return Some(Err(e));
        }
        if let Some(answer) = self.call_on_part_of_failed_host(st, m, true) {
            return Some(answer);
        }
        let unsaved = Self::holds_unsaved(st);
        let failed = st.borrow().held_entries.failed();
        let nothing = |s: &mut Self| Some(s.fail_at_step(st).map(|()| Value::Null));
        match m {
            PageMethod::SetValue => {
                if let Err(e) = self.fail_tree_of_part(st) {
                    return Some(Err(e));
                }
                let ControlTarget::Control(idx) = c.target else {
                    return None;
                };
                // A control without a table field raises the entry itself (corpus-pr2633:"LT OVN Step Tests"/T2_Card_s_Upd, T2_Card_c_Upd).
                self.control_field(st, idx)?;
                match failed.filter(|_| self.entry_is_validated(st, idx))? {
                    FailedBy::Step | FailedBy::Close => {
                        let name = page_of(&self.engine(), st).controls[idx].name.clone();
                        Some(Err(super::dirty_step::key_fields_not_valid(
                            &name,
                            !self.is_list(st) && !self.is_standard_dialog(st),
                        )))
                    }
                    FailedBy::Validation => None,
                }
            }
            PageMethod::Invoke
                if unsaved && matches!(c.target, ControlTarget::BuiltIn(_)) && self.is_confirmation_dialog(st) =>
            {
                let ControlTarget::BuiltIn(name) = &c.target else {
                    return None;
                };
                self.dialog_action_with_entry(st, name)
            }
            // Edit() on a host saves its parts, whose entries fail (corpus-pr2633:"LT OVN StepPart Tests"/SH_h_HEdit).
            PageMethod::Invoke
                if !unsaved
                    && !st.borrow().modal
                    && matches!(&c.target, ControlTarget::BuiltIn(n) if n.eq_ignore_ascii_case("Edit"))
                    && self.has_source(st) =>
            {
                Self::parts_that_are_open(st)
                    .iter()
                    .find_map(|part| self.fail_at_step(part).err())
                    .map(Err)
            }
            // Edit() saves nothing (B_Edit); a modal page's built-in action closes it (`save_parts_at_close`).
            PageMethod::Invoke if matches!(&c.target, ControlTarget::BuiltIn(n) if n.eq_ignore_ascii_case("Edit") || st.borrow().modal) => {
                None
            }
            PageMethod::Invoke if unsaved || failed.is_some() => nothing(self),
            PageMethod::Invoke => {
                // A host's action does nothing when a part's save fails (C_Host_Action, C_Host_ActionAction); a part's runs after the
                // save of the host failed (C_HostHeld_PartAction).
                let parts = Self::parts_that_are_open(st);
                let held = |p: &St| !p.borrow().held_entries.is_untouched();
                if parts.iter().any(held) {
                    return Some(
                        parts
                            .iter()
                            .try_for_each(|p| self.fail_at_step(p))
                            .map(|()| Value::Null),
                    );
                }
                self.fail_tree_of_part(st).err().map(Err)
            }
            // They drop the entry with the edit (`save_left_row`; K_SetFilter, K_Key, K_Asc).
            PageMethod::SetFilter | PageMethod::SetCurrentKey | PageMethod::Ascending
                if unsaved && self.is_confirmation_dialog(st) =>
            {
                None
            }
            PageMethod::SetFilter | PageMethod::SetCurrentKey if unsaved || failed.is_some() => nothing(self),
            PageMethod::Ascending if args > 0 && (unsaved || failed.is_some()) => nothing(self),
            PageMethod::Lookup | PageMethod::DrillDown | PageMethod::AssistEdit => match failed {
                Some(_) => Some(unsupported(format!(
                    "{m} on a page whose save failed on an entry longer than its field (not pinned)"
                ))),
                None => {
                    let message = st.borrow().held_entries.unsaved()?;
                    Some(Err(error_code(message, "TestWrapped:StringLengthExceeded")))
                }
            },
            _ => None,
        }
    }

    /// The client's call `method` on page `st`, and what it does to the parts of `st` that hold an entry too long for its field.
    /// The client moves a host in steps ([`Walk::steps`]). They are taken here once, when the walk has ended
    /// (corpus-pr2633:"LT OVN Walk Tests"); a row the walk passes decides nothing (`Sync::PassedRow`).
    pub(super) fn move_with_held_parts(
        &mut self,
        method: PageOp,
        st: &St,
        args: &mut [Value],
        before: Option<&RowBefore>,
        waiting: &[(usize, St)],
    ) -> Result<Value, Signal> {
        let name = method.method();
        let moves = matches!(
            name,
            PageMethod::First
                | PageMethod::Last
                | PageMethod::Next
                | PageMethod::Previous
                | PageMethod::GoToKey
                | PageMethod::GoToRecord
                | PageMethod::FindFirstField
                | PageMethod::FindNextField
                | PageMethod::FindPreviousField
        );
        let held: Vec<St> = Self::parts_that_are_open(st)
            .into_iter()
            .filter(|p| !p.borrow().held_entries.is_untouched())
            .collect();
        if !moves || held.is_empty() || method.recv() == PageRecv::Page || !self.has_source(st) {
            return self.stay_answer_or_move(method, st, args, before, waiting);
        }
        assume(Assumption::OverlongEntryHeldForSave);
        let on_row = {
            let s = st.borrow();
            s.cursor == Cursor::Row && !s.draft
        };
        if name == PageMethod::Next && on_row {
            let rec = self.page_rec(st);
            let more = self.gate_read(|s| s.host_row_beyond(&rec, 1))?;
            let onto_new_line = self.walk(st, name, &[], None, more)?.steps(name) == [ClientStep::OntoNewLine];
            if onto_new_line {
                if ["onfindrecord", "onnextrecord"].iter().any(|t| self.declares(st, t)) {
                    return unsupported(
                        "Next() off the last row of a host with OnFindRecord or OnNextRecord while a part holds an entry longer than its field (not pinned)",
                    );
                }
                // The step to the line for a new row fails the save and the list stays on its last row; once it has failed the
                // step answers No (corpus-pr2633:"LT OVN Walk Tests"/L_S3Next, "LT OVN Last Row Tests").
                if held.iter().all(|p| p.borrow().held_entries.failed().is_some()) {
                    return Ok(Value::Boolean(false));
                }
                held.iter().try_for_each(|p| self.fail_at_step(p))?;
                return Ok(Value::Boolean(true));
            }
        }
        if matches!(name, PageMethod::Next | PageMethod::Previous) && {
            let s = st.borrow();
            s.draft || s.cursor == Cursor::NewLine
        } {
            return unsupported(format!(
                "TestPage.{}() of a host on its new line while a part holds an entry longer than its field (not pinned)",
                name.name()
            ));
        }
        let result = self.stay_answer_or_move(method, st, args, before, waiting);
        let found = match &result {
            Ok(v) => !matches!(v, Value::Boolean(false)),
            Err(Signal::Error(e)) if e.code == "TestRowNotFound" => false,
            Err(_) => return result,
        };
        let end = self.row_key(&self.page_rec(st))?;
        for part in held {
            let Some(start) = part.borrow().held_entries.host_row.clone() else {
                continue;
            };
            for step in self.host_steps(st, name, &start, &end, found)? {
                self.part_at_host_step(st, &part, step)?;
            }
            part.borrow_mut().held_entries.host_row = Some(end.clone());
        }
        result
    }

    /// The steps of the call `name` that leave a row of host `st`, which moved from its row `start` to its row `end`.
    fn host_steps(
        &mut self,
        st: &St,
        name: PageMethod,
        start: &[Value],
        end: &[Value],
        found: bool,
    ) -> Result<Vec<ClientStep>, Signal> {
        let moved = !Self::same_values(start, end);
        if matches!(
            name,
            PageMethod::First | PageMethod::Last | PageMethod::Next | PageMethod::Previous
        ) {
            let mut walk = self.walk(st, name, start, None, moved)?;
            // The step onto the line for a new row is taken before the move (`move_with_held_parts`).
            walk.new_line = false;
            return Ok(walk.steps(name));
        }
        if ["onfindrecord", "onnextrecord"].iter().any(|t| self.declares(st, t)) {
            return unsupported(format!(
                "TestPage.{}() of a host with OnFindRecord or OnNextRecord while a part holds an entry longer than its field (not pinned)",
                name.name()
            ));
        }
        let end = end.to_vec();
        let walk = self.walk(st, name, start, found.then_some(&end), moved)?;
        match name {
            PageMethod::GoToKey | PageMethod::GoToRecord if !found && walk.rows == 0 => unsupported(
                "GoToKey() on a host without rows while a part holds an entry longer than its field (not pinned)",
            ),
            PageMethod::GoToKey | PageMethod::GoToRecord => Ok(walk.steps(name)),
            // Measured from the first row to the second one only (corpus-pr2633:"LT OVH Part Tests"/C_Host_FindFirst).
            PageMethod::FindFirstField if walk.start == 0 && walk.target == Some(1) => Ok(walk.steps(name)),
            _ => unsupported(format!(
                "TestPage.{}() of a host while a part holds an entry longer than its field (not pinned)",
                name.name()
            )),
        }
    }

    /// The host of `part` takes `step` and leaves its row: the save of the part fails. Once it has failed a List goes on with nothing
    /// raised, and so does a step to the first row on every host, First() or the first of a GoToKey (corpus-pr2633:"LT OVN Walk Tests"/C_TwoKey1, "LT OVN Last Row Tests"/C_D3First). A Card or Document
    /// that goes on to another row ends the test with an exception of the client that asserterror does not catch, so no corpus case can hold it
    /// (assumption overlong-entry-held-for-save, corpus PR 2633).
    fn part_at_host_step(&mut self, host: &St, part: &St, step: ClientStep) -> Result<(), Signal> {
        if part.borrow().held_entries.failed().is_none() {
            return self.fail_at_step(part);
        }
        match step {
            ClientStep::ToFirst | ClientStep::OntoNewLine => Ok(()),
            ClientStep::Along if self.is_list_page(host) => Ok(()),
            ClientStep::Along => unsupported(
                "a Card or Document that moves past another row after the save of its part failed on an entry longer than its field (Business Central ends the test with RowEntryCollectionException)",
            ),
            ClientStep::ToLast => unsupported(
                "Last() of a host after the save of its part failed on an entry longer than its field (not pinned)",
            ),
        }
    }

    /// The host of parts moved or its parts read their rows again: a part that holds an entry keeps its row and what it shows; its
    /// save fails when the host left the row, but not at New() (corpus-pr2633:"LT OVH Part Tests"/C_Host_Next, C_Host_First, C_Host_New).
    /// First() on the first row leaves it held. Once the part has failed, a parts read that finds the host on another row is refused;
    /// a move of the host is decided in `part_at_host_step`.
    fn keeps_held_part(&mut self, host: &St, child: &St, saves_parts: bool) -> Result<bool, Signal> {
        if child.borrow().held_entries.is_untouched() {
            return Ok(false);
        }
        // A host without a source table has no row to leave.
        if !saves_parts || !self.has_source(host) {
            return Ok(true);
        }
        let row = self.row_key(&self.page_rec(host))?;
        let stayed = child
            .borrow()
            .held_entries
            .host_row
            .as_ref()
            .is_some_and(|r| Self::same_values(r, &row));
        if stayed {
            return Ok(true);
        }
        if child.borrow().held_entries.failed().is_some() {
            return unsupported(
                "a host move while a part of it has failed to save an entry longer than its field (not pinned)",
            );
        }
        self.fail_at_step(child)?;
        child.borrow_mut().held_entries.host_row = Some(row);
        Ok(true)
    }

    /// The error of a SetValue on host `st` after its parts' entries failed the save it makes: the value is taken, the error names no
    /// field and holds the message of every part (corpus-pr2633:"LT OVH Part Tests"/C_Host_Set, D_TwoParts_HostSet). The host's
    /// OnValidate runs before that save: a `CurrPage.Update` in it has dropped the entries (`drop_held_parts`).
    pub(super) fn host_edit_with_held_parts(
        &mut self,
        st: &St,
        idx: Option<usize>,
        set: impl FnOnce(&mut Self) -> Result<Value, Signal>,
    ) -> Result<Value, Signal> {
        let mut pages = Self::parts_that_are_open(st);
        let mut fails = false;
        if self.holds_key_of_new_row(st, idx) {
            // The SetValue inserts the row first (corpus-pr2633:"LT OVH Shape Tests"/E_Key_New_Other).
            fails = true;
            self.fail_at_step(st)?;
            pages.insert(0, st.clone());
        }
        let value = set(self);
        fails |= pages.iter().any(Self::holds_unsaved);
        for part in &pages {
            self.fail_at_step(part)?;
        }
        let value = value?;
        if !fails {
            return Ok(value);
        }
        // The host's own entry fails with them: its Close raises nothing (D_PartHost).
        self.fail_at_step(st)?;
        let messages: Vec<String> = pages
            .iter()
            .filter_map(|p| p.borrow().held_entries.first_message().map(str::to_string))
            .collect();
        Err(error_code(
            format!("Validation error for Field: ,  Message = '{}'", messages.join("\\")),
            "TestValidation",
        ))
    }

    /// The error a Close of page `st` raises for the entry it or one of its parts holds (corpus-pr2633:"LT OVH Row Tests",
    /// corpus:"LT Y80 ST Tests"): the page stays open with every entry, and a second Close succeeds. A new row of a page without
    /// DelayedInsert is stored without the entry (corpus-pr2633:"LT OVL Tests"). A save that failed before in the page tree ends the
    /// close's save there: no part stores its row and nothing is raised (D_PartB_Valid, D_TwoPartsRev_Close).
    pub(super) fn close_held_entries(&mut self, st: &St) -> Result<(), Signal> {
        let parts = Self::parts_that_are_open(st);
        let failed = |p: &St| p.borrow().held_entries.failed().is_some();
        let order: Vec<St> = std::iter::once(st.clone()).chain(parts.iter().cloned()).collect();
        if let Some(first) = order.iter().position(failed) {
            // The test's end raises the entry of a page after the failed one (D_TwoParts_Close, D_HostPart_Close); a modal
            // page's end does not (G_Host_HostPart_Open).
            if !st.borrow().modal && order[first..].iter().any(Self::holds_unsaved) {
                return unsupported(
                    "Close of a page whose save failed on an entry longer than its field while a later part holds another one (Business Central raises it when the test ends)",
                );
            }
            return Ok(());
        }
        let Some(holder) = std::iter::once(st.clone()).chain(parts).find(Self::holds_unsaved) else {
            return Ok(());
        };
        let Some(message) = holder.borrow().held_entries.unsaved() else {
            return Ok(());
        };
        if self.is_confirmation_dialog(st) {
            assume(Assumption::OverlongEntryHeldForSave);
            let closed = self.closed_with_entry(st, &message);
            // An entry of its part is raised as it is (corpus-pr2633:"LT OVN Dialog Part Tests"/Direct5).
            return Err(if Rc::ptr_eq(&holder, st) {
                closed
            } else {
                error_code(message, "TestWrapped")
            });
        }
        if holder.borrow().draft {
            if self.page_property_true(&holder, "DelayedInsert") || self.holds_key_of_new_row(&holder, None) {
                holder.borrow_mut().draft = false;
            } else {
                self.insert_draft(&holder)?;
            }
        }
        let mut s = holder.borrow_mut();
        s.held_entries.fail(FailedBy::Close);
        s.dirty = false;
        s.errors.push((usize::MAX, message.clone()));
        Err(error_code(message, "TestWrapped"))
    }

    /// What a SetValue of `parsed` on control `idx` does about an overlong entry, `None` when it goes on. A control something
    /// validates: the entry another control holds fails the save, then its own. Else the entry is held for the page's save: the
    /// SetValue succeeds, the control shows the text and the row does not get it (corpus-pr2633:"LT OVL Tests"). `from_text`: the test handed a Text
    /// or Code; the hold of another type is pinned (corpus:"LT Y80 ST Tests").
    pub(super) fn overlong_set_value(
        &mut self,
        st: &St,
        idx: usize,
        ty: &RtType,
        parsed: &Value,
        from_text: bool,
        refusals: &Refusals<'_>,
    ) -> Option<Result<Value, Signal>> {
        let validated = self.entry_is_validated(st, idx);
        if validated {
            // A ConfirmationDialog raises the entry each time and goes on holding it (K_Trig, K_TrigTrig).
            let held = st.borrow().held_entries.unsaved();
            if let Some(message) = held.filter(|_| self.is_confirmation_dialog(st)) {
                assume(Assumption::OverlongEntryHeldForSave);
                return Some(Err((refusals.held)(message)));
            }
            let mut s = st.borrow_mut();
            if let Some(message) = s.held_entries.first_message().map(str::to_string) {
                assume(Assumption::OverlongEntryHeldForSave);
                s.held_entries.fail(FailedBy::Validation);
                s.dirty = false;
                drop(s);
                return Some(Err((refusals.held)(message)));
            }
        }
        let flow_filter = self.control_field(st, idx).is_some_and(|f| f.flow_filter);
        let (message, text) = self.overlong_entry(st, idx, ty, parsed, refusals.measured)?;
        if validated || !refusals.measured || (from_text && self.is_request_page(st)) {
            // Main held an entry that is no Text or Code on a record field, and raised a Code entry's length at SetValue for
            // an upper-cased one of a global record only.
            if (!from_text && self.record_field_control(st, idx))
                || (matches!(ty, RtType::Code(_))
                    && !(self.global_record_code(st, idx, ty)
                        && matches!(parsed, Value::Text(raw) | Value::Code(raw) if **raw == *text)))
            {
                assume(Assumption::OverlongEntryHeldForSave);
            }
            return Some(Err((refusals.bound)(message)));
        }
        // The hold of an argument that is no Text or Code, outside the key, is pinned and carries no assumption
        // (corpus:"LT Y80 ST Tests"/Y80_ST_Card_CdCtl_Others), but not on a list or list part over a view without rows
        // (corpus-pr2633:"LT OVN View Tests"/T4_LNewF_C_Int, T4_PFilt_C_Long).
        let key = self.key_field_control(st, idx);
        let off_row = st.borrow().cursor != Cursor::Row;
        let empty_list = off_row
            && self.is_list(st)
            && match self.view_row_count(st) {
                Ok(rows) => rows == 0,
                Err(e) => return Some(Err(e)),
            };
        if from_text || key || flow_filter || empty_list {
            assume(Assumption::OverlongEntryHeldForSave);
        }
        // The key of a stored row stays, without an error (corpus-pr2633:"LT OVH Shape Tests"/E_Key_Close, E_TextKey).
        if key && !st.borrow().draft && st.borrow().cursor == Cursor::Row {
            return Some(Ok(Value::Null));
        }
        let host = Self::top_page(st);
        let host_row = if Rc::ptr_eq(&host, st) || !self.has_source(&host) {
            None
        } else {
            match self.row_key(&self.page_rec(&host)) {
                Ok(key) => Some(key),
                Err(e) => return Some(Err(e)),
            }
        };
        let mut s = st.borrow_mut();
        s.held_entries.host_row = host_row;
        s.held_entries.put(idx, text, (!flow_filter).then_some(message));
        drop(s);
        let flow_filter_only = self.flow_filter_on_list_new_line(st, idx);
        st.borrow_mut().dirty |= !flow_filter_only;
        self.pages.held_at_test_end.pages.push(Rc::downgrade(&host));
        Some(Ok(Value::Null))
    }

    /// Whether a SetValue on control `idx` leaves a list's new line untouched: a FlowFilter nothing validates, on the line a move or
    /// New() brought on a list the test opened. It stores no row, however long the entry is. The line of a list opened over
    /// an empty table is stored. Cells of codeunit "LT OVN Line Tests":
    /// corpus-pr2633:"LT OVN Line Tests"/Z_LNext_FT_Ok
    /// corpus-pr2633:"LT OVN Line Tests"/Z_LNew_FT_Long
    /// corpus-pr2633:"LT OVN Line Tests"/Z_LEmptyNew_FT_Ok
    /// corpus-pr2633:"LT OVN Line Tests"/Z_LEmpty_FT_Ok
    pub(super) fn flow_filter_on_list_new_line(&self, st: &St, idx: usize) -> bool {
        let brought_line = {
            let s = st.borrow();
            s.open
                && s.opened_by_test
                && !s.modal
                && s.host.is_none()
                && s.draft
                && !s.draft_from_open
                && matches!(s.new_line_entry, NewLineEntry::Started | NewLineEntry::Moved)
        };
        let untouched = brought_line
            && self.is_list_page(st)
            && self.control_field(st, idx).is_some_and(|f| f.flow_filter)
            && !self.entry_is_validated(st, idx);
        if untouched {
            assume(Assumption::OverlongEntryHeldForSave);
        }
        untouched
    }

    /// An entry longer than its field on a control whose table field is Numeric: `None` when this rule does not apply, `Some(None)` for
    /// an entry with a character that is neither a digit nor a space, else the entry without its trailing spaces, which do not count
    /// (corpus-pr2633:"LT OVH Shape Tests"/E_Numr_Dash, E_Numr_Space, E_Numr_Trail). The length of a Code entry is the trimmed one's. A
    /// request page is not measured to the end and keeps the length error.
    fn overlong_numeric_entry(
        &self,
        st: &St,
        idx: usize,
        ty: &RtType,
        text: &str,
        measured: bool,
    ) -> Option<Option<String>> {
        let (max, len) = match ty {
            RtType::Text(Some(n)) => (*n as usize, Value::text_len(text)),
            RtType::Code(Some(n)) => (*n as usize, Value::text_len(text.trim())),
            _ => return None,
        };
        let numeric = len > max
            && !self.is_request_page(st)
            && measured
            && self.control_field(st, idx).is_some_and(|f| {
                f.properties
                    .iter()
                    .any(|(k, v)| k.eq_ignore_ascii_case("Numeric") && v.trim().eq_ignore_ascii_case("true"))
            });
        numeric.then(|| {
            assume(Assumption::OverlongEntryHeldForSave);
            text.chars()
                .all(|c| c.is_ascii_digit() || c == ' ')
                .then(|| text.trim_end_matches(' ').to_string())
        })
    }

    /// The check of a text on a Numeric page field: `Some` is the entry to go on with in place of `text`. A Numeric page field
    /// takes digits only (corpus:"LT P119 PgProps Tests"/P119_PageNumericSetValue: letters are refused with a TestValidation
    /// error). Other non-digits are not pinned.
    pub(super) fn numeric_entry(
        &self,
        st: &St,
        idx: usize,
        ty: &RtType,
        text: &str,
        caption: &str,
        refusals: &Refusals<'_>,
    ) -> Result<Option<String>, Signal> {
        if matches!(ty, RtType::Text(_) | RtType::Code(_))
            && matches!(page_of(&self.engine(), st).controls[idx].prop("numeric"), Some(ir::PropVal::Lit(v)) if v.trim().eq_ignore_ascii_case("true"))
            && !text.chars().all(|c| c.is_ascii_digit())
        {
            if !text.chars().any(|c| c.is_ascii_alphabetic()) {
                return unsupported(
                    "SetValue on a Numeric field with a character that is neither a digit nor a letter (not pinned)",
                );
            }
            return Err((refusals.bound)(not_numeric_message(text, caption)));
        }
        match self.overlong_numeric_entry(st, idx, ty, text, refusals.measured) {
            Some(None) => Err((refusals.held)(not_numeric_message(text, caption))),
            Some(cut) => Ok(cut),
            None => Ok(None),
        }
    }

    /// The parts' save of a close, after a modal page's built-in action: an entry the page holds is not saved and raises nothing
    /// (corpus-pr2633:"LT OVL Tests").
    pub(super) fn save_parts_at_close(&mut self, st: &St, via_action: bool) -> Result<(), Signal> {
        if via_action && st.borrow().modal && Self::holds_unsaved(st) {
            let mut s = st.borrow_mut();
            s.held_entries.fail(FailedBy::Close);
            s.dirty = false;
        }
        self.save_parts(st)
    }
}
