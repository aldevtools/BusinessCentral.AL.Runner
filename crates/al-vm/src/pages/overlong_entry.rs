//! A TestPage SetValue of a text longer than the control's Text or Code field (al-runner issue 11383). Entry points:
//! `overlong_entry` (the length message), `entry_is_validated` (who checks it at SetValue) and `keep_pending_entry` (the
//! entry nothing validates, which fails at the page's save).
//! Pinned by corpus:"LT OVL Tests" (corpus PR 2633, BC 28.5).

use super::part_reads_again::ValidateStart;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;

/// The entry longer than its field that a control shows and the page's row does not hold (`PageState::deferred_overlong`).
#[derive(Debug, Clone)]
pub struct PendingEntry {
    pub idx: usize,
    pub text: String,
    pub message: String,
    /// The test typed a Text or Code value. `false`: a value of another type (`text_control_value`).
    pub typed: bool,
}

impl Session {
    /// The validation message of an entry longer than the control's Text or Code field allows, with the entry as the field
    /// would hold it, if it is one: a Text variable given too many characters (corpus:"Probe Page Variable MinMax"/DecimalVariable_OutsideTheBounds_RaisesATestValidationError),
    /// a table field's overlong text (corpus:"LT P81 Page Validate"/TestPage_SetValue_NameTooLong). A Code entry is
    /// upper-cased and trimmed before the check (corpus:"LT OVL Tests"). A Code control of a key field or of a request page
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
            let message = format!(
                "The length of the string is {len}, but it must be less than or equal to {max} characters. Value: {t}"
            );
            (message, t)
        })
    }

    /// A Code control of a global record on a page with no source table (corpus:"TP NoSource GlobalRec SetValue").
    fn global_record_code(&self, st: &St, idx: usize, ty: &RtType) -> bool {
        matches!(ty, RtType::Code(_))
            && page_of(&self.engine(), st).controls[idx].var_field.is_some()
            && !self.has_source(st)
    }

    /// A shape corpus:"LT OVL Tests" does not measure: a request page, or a field of the primary key.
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

    /// Whether something validates an entry of control `idx`, so that BC raises its length at SetValue (corpus:"LT OVL Tests"):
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

    /// Keeps the entry `text` of control `idx`, which nothing validates: the SetValue succeeds, the control shows the text, the
    /// row does not get it, and the page's next save fails with `message` (corpus:"LT OVL Tests"). `false`, the entry is not
    /// kept: another control already holds one, which is not measured.
    pub(super) fn keep_pending_entry(&mut self, st: &St, idx: usize, text: String, message: String) -> bool {
        let mut s = st.borrow_mut();
        if s.deferred_overlong.as_ref().is_some_and(|p| p.idx != idx) {
            return false;
        }
        s.deferred_overlong = Some(PendingEntry {
            idx,
            text,
            message,
            typed: true,
        });
        s.dirty = true;
        assume(Assumption::OverlongEntryHeldForSave);
        true
    }

    /// What a Close does before it raises the error of a pending entry: a new row of a page without DelayedInsert is stored
    /// without the entry (corpus:"LT OVL Tests"), and the row is then saved as far as it can be, so a second Close succeeds.
    pub(super) fn before_pending_entry_close(&mut self, st: &St) -> Result<(), Signal> {
        let delayed = self.page_property_true(st, "DelayedInsert");
        let draft = st.borrow().draft;
        if draft && !delayed {
            self.save_row(st)?;
        }
        let mut s = st.borrow_mut();
        s.dirty = false;
        if delayed {
            s.draft = false;
        }
        Ok(())
    }

    /// A save of a page that holds a typed entry nothing validates fails with its length error, before anything is stored
    /// and before the OnModify triggers (corpus:"LT OVL Tests").
    pub(super) fn fail_save_of_pending_entry(&mut self, st: &St) -> Result<(), Signal> {
        let Some(message) = Self::typed_pending_message(st) else {
            return Ok(());
        };
        st.borrow_mut().save_failure_depth = Some(self.frames.len());
        Err(error_code(message, "StringLengthExceeded"))
    }

    /// The message of the typed entry page `st` holds.
    pub(super) fn typed_pending_message(st: &St) -> Option<String> {
        let s = st.borrow();
        s.deferred_overlong
            .as_ref()
            .filter(|p| p.typed)
            .map(|p| p.message.clone())
    }

    /// A move or `New()` while the page holds a typed entry nothing validates: its save fails and is held, the page stays on
    /// its row (corpus:"LT OVL Tests"). `New()` returns nothing, `First()` of a page that is no list and `Last()` answer true,
    /// the other moves false.
    pub(super) fn pending_entry_step(&mut self, st: &St, name: PageMethod) -> Option<Result<Value, Signal>> {
        let answer = match name {
            PageMethod::Next | PageMethod::Previous | PageMethod::GoToKey | PageMethod::GoToRecord => {
                Value::Boolean(false)
            }
            PageMethod::First => Value::Boolean(!self.is_list(st)),
            PageMethod::Last => Value::Boolean(true),
            PageMethod::New => Value::Null,
            _ => return None,
        };
        if !st.borrow().open || !st.borrow().dirty {
            return None;
        }
        let message = Self::typed_pending_message(st)?;
        let depth = self.frames.len();
        st.borrow_mut().save_failure_depth = Some(depth);
        let held = self.hold_failed_save(st, depth, Err(error_code(message, "StringLengthExceeded")));
        if st.borrow().host.is_some() {
            st.borrow_mut().dirty = false;
        }
        Some(held.map(|()| answer))
    }

    /// The typed entry another control of page `st` holds, dropped because control `idx` is validated: its message is what
    /// the SetValue of `idx` raises (corpus:"LT OVL Tests").
    pub(super) fn drop_pending_entry_at_validation(&self, st: &St, idx: usize) -> Option<String> {
        let held = st
            .borrow()
            .deferred_overlong
            .as_ref()
            .filter(|p| p.typed)
            .map(|p| p.idx)?;
        if held == idx || !self.entry_is_validated(st, idx) {
            return None;
        }
        let mut s = st.borrow_mut();
        s.dirty = false;
        s.deferred_overlong.take().map(|p| p.message)
    }

    /// An entry longer than the field on a control whose table field is Numeric: its characters are checked at SetValue, as
    /// on a Numeric control (corpus:"LT OVL Tests").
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

    /// A SetValue on a host while one of its parts holds a typed entry nothing validates: the entry is dropped and the
    /// SetValue fails with its message, naming no field (corpus:"LT OVL Tests").
    pub(super) fn drop_part_pending_entry(&self, st: &St) -> Option<Signal> {
        let part = Self::part_with_pending_entry(st)?;
        let mut p = part.borrow_mut();
        p.dirty = false;
        let message = p.deferred_overlong.take()?.message;
        Some(error_code(
            format!("Validation error for Field: ,  Message = '{message}'"),
            "TestValidation",
        ))
    }

    /// The open part of page `st` that holds a typed entry nothing validates.
    fn part_with_pending_entry(st: &St) -> Option<St> {
        let parts: Vec<St> = st.borrow().parts.iter().map(|(_, p)| p.clone()).collect();
        parts.into_iter().find(|p| {
            let failed = p.borrow().save_failed;
            p.borrow().open && !failed && Self::typed_pending_message(p).is_some()
        })
    }

    /// The error a Close of page `st` raises for the entry it or one of its parts holds (corpus:"LT OVL Tests",
    /// corpus:"LT Y80 ST Tests"): the page stays open, and a second Close succeeds.
    pub(super) fn close_pending_entry(&mut self, st: &St) -> Result<(), Signal> {
        let holder = if st.borrow().deferred_overlong.is_some() {
            st.clone()
        } else {
            match Self::part_with_pending_entry(st) {
                Some(p) => p,
                None => return Ok(()),
            }
        };
        let Some(pending) = holder.borrow_mut().deferred_overlong.take() else {
            return Ok(());
        };
        if pending.typed {
            self.before_pending_entry_close(&holder)?;
        }
        Err(error_code(pending.message, "TestWrapped"))
    }

    /// A modal page's handler closes it with a built-in action while it holds a typed entry nothing validates: the entry is
    /// dropped, not saved and no error is raised (corpus:"LT OVL Tests").
    pub(super) fn drop_pending_entry_at_modal_action(st: &St) {
        if !st.borrow().modal || Self::typed_pending_message(st).is_none() {
            return;
        }
        let mut s = st.borrow_mut();
        s.deferred_overlong = None;
        s.dirty = false;
    }

    /// What a SetValue of `parsed` on control `idx` does about an overlong entry, `None` when it goes on: an entry another
    /// control holds fails here if something validates this one; an overlong one fails here if something validates it, else
    /// it is kept for the page's save (corpus:"LT OVL Tests").
    pub(super) fn overlong_set_value(
        &mut self,
        st: &St,
        idx: usize,
        ty: &RtType,
        parsed: &Value,
        refuse: &dyn Fn(String) -> Signal,
    ) -> Option<Result<Value, Signal>> {
        if let Some(msg) = self.drop_pending_entry_at_validation(st, idx) {
            return Some(Err(refuse(msg)));
        }
        let (message, text) = self.overlong_entry(st, idx, ty, parsed)?;
        // How a request page shows a lower-case entry in the message is not pinned.
        if self.is_request_page(st)
            && self.global_record_code(st, idx, ty)
            && matches!(parsed, Value::Text(t) | Value::Code(t) if t.chars().any(char::is_lowercase))
        {
            return Some(unsupported(
                "SetValue of an overlong lower-case text on a Code control (the message is not pinned)",
            ));
        }
        let kept = !self.entry_is_validated(st, idx)
            && !self.overlong_unmeasured(st, idx)
            && self.keep_pending_entry(st, idx, text, message.clone());
        Some(if kept { Ok(Value::Null) } else { Err(refuse(message)) })
    }

    /// The save a SetValue on a host makes first (`save_before_host_edit`), after the entry a part holds has failed it.
    pub(super) fn save_before_host_entry(&mut self, st: &St) -> Result<ValidateStart, Signal> {
        match self.drop_part_pending_entry(st) {
            Some(e) => Err(e),
            None => self.save_before_host_edit(st),
        }
    }

    /// The parts' save of a close, after a modal page's built-in action has dropped the entry the page holds.
    pub(super) fn save_parts_at_close(&mut self, st: &St, via_action: bool) -> Result<(), Signal> {
        if via_action {
            Self::drop_pending_entry_at_modal_action(st);
        }
        self.save_parts(st)
    }
}
