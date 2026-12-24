//! A TestPage SetValue of a text longer than the control's Text or Code field (al-runner issue 11383). Entry points:
//! `overlong_entry` (the length message), `entry_is_validated` (who checks it at SetValue) and `HeldEntries`
//! (the entries nothing validates, which fail the page's save).
//! Measured, not yet pinned: corpus-pr2633:"LT OVL Tests" (corpus PR 2633, BC 28.5).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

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

/// An entry longer than its field: the text the control shows and the error the page's save raises.
#[derive(Debug, Clone)]
struct HeldEntry {
    text: String,
    message: String,
}

/// The entries longer than their field that the controls of a page show and its row does not hold, by control index, and
/// whether a save has failed on them. A failed save clears nothing: the page keeps every entry, stores nothing any more and its
/// next Close succeeds (corpus-pr2633:"LT OVH Row Tests"). Only the methods below change it.
#[derive(Debug, Clone, Default)]
pub struct HeldEntries {
    entries: std::collections::BTreeMap<usize, HeldEntry>,
    failed: Option<FailedBy>,
}

impl HeldEntries {
    fn put(&mut self, idx: usize, text: String, message: String) {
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
        self.entries.values().next().map(|e| e.message.as_str())
    }

    /// The error the next save fails with; `None` when nothing is held or a save has failed already.
    pub(super) fn unsaved(&self) -> Option<String> {
        self.failed.map_or_else(|| self.first_message().map(str::to_string), |_| None)
    }

    pub(super) fn failed(&self) -> Option<FailedBy> {
        self.failed
    }

    /// The text control `idx` shows instead of the row's value.
    pub(super) fn text(&self, idx: usize) -> Option<&str> {
        self.entries.get(&idx).map(|e| e.text.as_str())
    }

    /// Nothing held and nothing failed: the state of a page that just opened.
    pub fn is_untouched(&self) -> bool {
        self.entries.is_empty() && self.failed.is_none()
    }
}

/// The message of a text longer than the `max` characters of its field.
pub(super) fn length_message(text: &str, max: usize) -> String {
    let len = Value::text_len(text);
    format!("The length of the string is {len}, but it must be less than or equal to {max} characters. Value: {text}")
}

impl Session {
    /// The validation message of an entry longer than the control's Text or Code field allows, with the entry as the field
    /// would hold it, if it is one: a Text variable given too many characters (corpus:"Probe Page Variable MinMax"/DecimalVariable_OutsideTheBounds_RaisesATestValidationError),
    /// a table field's overlong text (corpus:"LT P81 Page Validate"/TestPage_SetValue_NameTooLong). A Code entry is
    /// upper-cased and trimmed before the check (corpus-pr2633:"LT OVL Tests"). A Code control of a key field or of a request page
    /// is not measured and is checked by the conversion that follows.
    pub(super) fn overlong_entry(&self, st: &St, idx: usize, ty: &RtType, parsed: &Value) -> Option<(String, String)> {
        let (max, t) = match (ty, parsed) {
            (RtType::Text(Some(max)), Value::Text(t)) => (*max as usize, t.to_string()),
            (RtType::Code(Some(max)), Value::Text(t) | Value::Code(t))
                if self.global_record_code(st, idx, ty) || !self.overlong_unmeasured(st, idx) =>
            {
                (*max as usize, t.trim().to_uppercase())
            }
            _ => return None,
        };
        let len = Value::text_len(&t);
        (len > max).then(|| {
            // Every Code entry but an already upper-cased, trimmed one of a global record is this rule's own.
            if matches!(ty, RtType::Code(_))
                && !(self.global_record_code(st, idx, ty)
                    && matches!(parsed, Value::Text(raw) | Value::Code(raw) if **raw == *t))
            {
                assume(Assumption::OverlongEntryHeldForSave);
            }
            (length_message(&t, max), t)
        })
    }

    /// A control bound to a field of a global record, on a page with no source table.
    pub(super) fn global_record_control(&self, st: &St, idx: usize) -> bool {
        page_of(&self.engine(), st).controls[idx].var_field.is_some() && !self.has_source(st)
    }

    /// A Code control of one (corpus:"TP NoSource GlobalRec SetValue").
    fn global_record_code(&self, st: &St, idx: usize, ty: &RtType) -> bool {
        matches!(ty, RtType::Code(_)) && self.global_record_control(st, idx)
    }

    /// A shape corpus-pr2633:"LT OVL Tests" does not measure: a request page, or a field of the primary key.
    pub(super) fn overlong_unmeasured(&self, st: &St, idx: usize) -> bool {
        if self.is_request_page(st) {
            return true;
        }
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

    /// Whether something validates an entry of control `idx`, so that BC raises its length at SetValue (corpus-pr2633:"LT OVL Tests"):
    /// a variable or global-record control; an OnValidate of the control or the table field; an OnBeforeValidate or
    /// OnAfterValidate of `modify` in a table or page extension; a subscriber to a validate event of the table's or the page's
    /// field, a manual one that is not bound too; a TableRelation of the field or the control.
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

    /// Whether page `st` holds an entry its next save fails with.
    fn holds_unsaved(st: &St) -> bool {
        let s = st.borrow();
        s.open && s.held_entries.unsaved().is_some()
    }

    /// The open parts of page `st`.
    fn parts_that_are_open(st: &St) -> Vec<St> {
        let s = st.borrow();
        s.parts.iter().map(|(_, p)| p.clone()).filter(|p| p.borrow().open).collect()
    }

    /// The save of page `st` fails on its entry at a step: nothing is stored, no error reaches the test, GetLastErrorText holds
    /// it and the page counts one error (corpus-pr2633:"LT OVH Row Tests"/D_Two_Next). A page that holds nothing is left alone.
    fn fail_at_step(&mut self, st: &St) -> Result<(), Signal> {
        let Some(message) = st.borrow().held_entries.unsaved() else {
            return Ok(());
        };
        assume(Assumption::OverlongEntryHeldForSave);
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
        for part in Self::parts_that_are_open(&host).into_iter().filter(|p| !Rc::ptr_eq(p, st)) {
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
    pub(super) fn held_entry_page_step(&mut self, st: &St, name: PageMethod) -> Option<Result<Value, Signal>> {
        if !st.borrow().open {
            return None;
        }
        let failed = st.borrow().held_entries.failed();
        if let Some(refused) = self.refuse_part_of_failed_host(st, name) {
            return Some(refused);
        }
        if failed.is_none() && !Self::holds_unsaved(st) {
            return None;
        }
        if name == PageMethod::Close && matches!(failed, Some(FailedBy::Step | FailedBy::Validation)) {
            self.mark_closed(st);
            return Some(Ok(Value::Null));
        }
        let answer = self.failed_page_answer(st, name)?;
        Some(self.fail_at_step(st).map(|()| answer))
    }

    /// A call on a part whose host's save failed on an entry: only reads are measured (corpus-pr2633:"LT OVH Part Tests"/C_HostHeld_PartSet).
    fn refuse_part_of_failed_host(&self, st: &St, name: PageMethod) -> Option<Result<Value, Signal>> {
        let host = Self::top_page(st);
        let own = Rc::ptr_eq(&host, st);
        if own || host.borrow().held_entries.failed().is_none() || matches!(name, PageMethod::Value | PageMethod::ValidationErrorCount) {
            return None;
        }
        Some(unsupported(format!("{name} on a part of a page whose save failed on an entry longer than its field (not pinned)")))
    }

    /// `TestField.*`, `TestAction.*` and `TestFilter.*` in a page tree that holds an entry or whose save failed on one; `None`
    /// when the method goes on as on any page (corpus-pr2633:"LT OVH Row Tests", "LT OVH Part Tests").
    pub(super) fn held_entry_control_step(&mut self, c: &ControlRef, m: PageMethod, args: usize) -> Option<Result<Value, Signal>> {
        let st = &c.page;
        if !st.borrow().open {
            return None;
        }
        if let Some(refused) = self.refuse_part_of_failed_host(st, m) {
            return Some(refused);
        }
        let unsaved = Self::holds_unsaved(st);
        let failed = st.borrow().held_entries.failed();
        let nothing = |s: &mut Self| Some(s.fail_at_step(st).map(|()| Value::Null));
        match m {
            PageMethod::SetValue => {
                if let Err(e) = self.fail_tree_of_part(st) {
                    return Some(Err(e));
                }
                let ControlTarget::Control(idx) = c.target else { return None };
                match failed.filter(|_| self.entry_is_validated(st, idx))? {
                    FailedBy::Step => {
                        let name = page_of(&self.engine(), st).controls[idx].name.clone();
                        Some(Err(super::dirty_step::key_fields_not_valid(&name, !self.is_list(st))))
                    }
                    FailedBy::Validation => None,
                    FailedBy::Close => Some(unsupported(
                        "SetValue on a validated control of a page whose Close failed on an entry longer than its field (not pinned)",
                    )),
                }
            }
            // Edit() saves nothing (B_Edit); a modal page's built-in action closes it (`save_parts_at_close`).
            PageMethod::Invoke
                if matches!(&c.target, ControlTarget::BuiltIn(n) if n.eq_ignore_ascii_case("Edit") || st.borrow().modal) =>
            {
                None
            }
            PageMethod::Invoke if unsaved || failed.is_some() => nothing(self),
            PageMethod::Invoke => {
                // A host's action does nothing when a part's save fails (C_Host_Action, C_Host_ActionAction); a part's runs after the
                // save of the host failed (C_HostHeld_PartAction).
                let parts = Self::parts_that_are_open(st);
                let held = |p: &St| !p.borrow().held_entries.is_untouched();
                if parts.iter().any(held) {
                    return Some(parts.iter().try_for_each(|p| self.fail_at_step(p)).map(|()| Value::Null));
                }
                self.fail_tree_of_part(st).err().map(Err)
            }
            PageMethod::SetFilter | PageMethod::SetCurrentKey if unsaved || failed.is_some() => nothing(self),
            PageMethod::Ascending if args > 0 && (unsaved || failed.is_some()) => nothing(self),
            PageMethod::Lookup | PageMethod::DrillDown | PageMethod::AssistEdit => match failed {
                Some(_) => Some(unsupported(format!("{m} on a page whose save failed on an entry longer than its field (not pinned)"))),
                None => {
                    let message = st.borrow().held_entries.unsaved()?;
                    Some(Err(error_code(message, "TestWrapped:StringLengthExceeded")))
                }
            },
            _ => None,
        }
    }

    /// The host of parts moved or its parts read their rows again: a part that holds an entry keeps its row and what it shows; its
    /// save fails when the host left the row, but not at New() (corpus-pr2633:"LT OVH Part Tests"/C_Host_Next, C_Host_First, C_Host_New).
    pub(super) fn keeps_held_part(&mut self, child: &St, host_left_row: bool) -> Result<bool, Signal> {
        if child.borrow().held_entries.is_untouched() {
            return Ok(false);
        }
        if host_left_row {
            self.fail_at_step(child)?;
        }
        Ok(true)
    }

    /// The error of a SetValue on host `st` after its parts' entries failed the save it makes: the value is taken, the error names no
    /// field and holds the message of every part (corpus-pr2633:"LT OVH Part Tests"/C_Host_Set, D_TwoParts_HostSet).
    pub(super) fn host_edit_with_held_parts(
        &mut self,
        st: &St,
        set: impl FnOnce(&mut Self) -> Result<Value, Signal>,
    ) -> Result<Value, Signal> {
        let held: Vec<(St, String)> = Self::parts_that_are_open(st)
            .into_iter()
            .filter_map(|p| p.borrow().held_entries.unsaved().map(|m| (p.clone(), m)))
            .collect();
        for (part, _) in &held {
            self.fail_at_step(part)?;
        }
        let value = set(self)?;
        if held.is_empty() {
            return Ok(value);
        }
        // The host's own entry fails with them: its Close raises nothing (D_PartHost).
        self.fail_at_step(st)?;
        let messages: Vec<String> = held.into_iter().map(|(_, m)| m).collect();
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
        if failed(st) || parts.iter().any(failed) {
            for p in &parts {
                p.borrow_mut().held_entries.fail(FailedBy::Close);
            }
            return Ok(());
        }
        let Some(holder) = std::iter::once(st.clone()).chain(parts).find(Self::holds_unsaved) else {
            return Ok(());
        };
        let Some(message) = holder.borrow().held_entries.unsaved() else {
            return Ok(());
        };
        if holder.borrow().draft {
            if self.page_property_true(&holder, "DelayedInsert") {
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
        refuse: &dyn Fn(String) -> Signal,
    ) -> Option<Result<Value, Signal>> {
        let validated = self.entry_is_validated(st, idx);
        if validated {
            let mut s = st.borrow_mut();
            if let Some(message) = s.held_entries.first_message().map(str::to_string) {
                assume(Assumption::OverlongEntryHeldForSave);
                s.held_entries.fail(FailedBy::Validation);
                s.dirty = false;
                drop(s);
                return Some(Err(refuse(message)));
            }
        }
        let (message, text) = self.overlong_entry(st, idx, ty, parsed)?;
        if validated || self.overlong_unmeasured(st, idx) {
            return Some(Err(refuse(message)));
        }
        if from_text {
            assume(Assumption::OverlongEntryHeldForSave);
        }
        let mut s = st.borrow_mut();
        s.held_entries.put(idx, text, message);
        s.dirty = true;
        Some(Ok(Value::Null))
    }

    /// An entry longer than the field on a control whose table field is Numeric: its characters are checked at SetValue, as
    /// on a Numeric control (corpus-pr2633:"LT OVL Tests").
    pub(super) fn overlong_numeric_field(&self, st: &St, idx: usize, ty: &RtType, text: &str) -> bool {
        let max = match ty {
            RtType::Text(Some(n)) => *n as usize,
            RtType::Code(Some(n)) => *n as usize,
            _ => return false,
        };
        let numeric = Value::text_len(text) > max
            && self.control_field(st, idx).is_some_and(|f| {
                f.properties
                    .iter()
                    .any(|(k, v)| k.eq_ignore_ascii_case("Numeric") && v.trim().eq_ignore_ascii_case("true"))
            });
        if numeric {
            assume(Assumption::OverlongEntryHeldForSave);
        }
        numeric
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
