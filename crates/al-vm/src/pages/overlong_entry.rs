//! A TestPage SetValue of a text longer than the control's Text or Code field (al-runner issue 11383). Entry points:
//! `overlong_entry` (the length message), `entry_is_validated` (who checks it at SetValue) and `keep_pending_entry` (the
//! entry nothing validates, which fails at the page's save).
//! Pinned by corpus:"LT OVL Tests" (corpus PR 2633, BC 28.5).

use super::*;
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
            (RtType::Code(Some(max)), Value::Text(t) | Value::Code(t)) if !self.overlong_unmeasured(st, idx) => {
                (*max as usize, t.trim().to_uppercase())
            }
            _ => return None,
        };
        let len = Value::text_len(&t);
        (len > max).then(|| {
            let message = format!(
                "The length of the string is {len}, but it must be less than or equal to {max} characters. Value: {t}"
            );
            (message, t)
        })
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
            || ctl.ext_triggers.iter().any(|(n, _, _)| n == "onbeforevalidate" || n == "onaftervalidate")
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
                engine.events.subscribers.get(&(object, ev.to_string())).is_some_and(|v| {
                    v.iter()
                        .any(|s| s.element.is_empty() || names.iter().any(|n| s.element.eq_ignore_ascii_case(n)))
                }) || names.iter().any(|n| engine.events.missing_for(object, ev, Some(n)).is_some())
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
        s.deferred_overlong.as_ref().filter(|p| p.typed).map(|p| p.message.clone())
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
        let held = st.borrow().deferred_overlong.as_ref().filter(|p| p.typed).map(|p| p.idx)?;
        if held == idx || !self.entry_is_validated(st, idx) {
            return None;
        }
        let mut s = st.borrow_mut();
        s.dirty = false;
        s.deferred_overlong.take().map(|p| p.message)
    }
}
