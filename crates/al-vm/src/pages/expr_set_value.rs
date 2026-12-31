//! `TestField.SetValue` on a control bound to an expression (`Buf.Amount`) after a call whose refresh of the page is not
//! pinned (al-runner issue 11887). A test's own read of such a control is refused (`shown.rs` `shown_value`). SetValue
//! replaces the value, so it needs no pinned read: it runs in the shapes the probe measured (`expr_set_value_case`, assumption
//! `page-expression-control-set-value-after-unpinned-call`), and every other shape keeps the refusal of the read.
//!
//! - After `New()` the new row is inserted before the control's OnValidate when the key was typed, also with DelayedInsert,
//!   and with no key typed only on a Card without DelayedInsert (`activate` in `draft.rs`).
//! - An insert that fails there does not stop the write: OnValidate runs, the page inserts again, and that second error is
//!   what SetValue raises (`raise_failed_insert`).
//! - After Last, Previous or an action of a List the write is the ordinary one on the current row.
//!
//! Entry points: `control_set_value_or_refuse` (from `control_set_value`), `expr_set_value_case` (from `activate`),
//! `value_before_set` (from `control_set_value_now`), `note_typed_since` (from `shown_client_call`).

use super::draft::unnamed_validation_error;
use super::shown::{DOUBT_ACTION, DOUBT_ASSUMED, DOUBT_KEPT, DOUBT_LAST, DOUBT_NEW, DOUBT_PREVIOUS};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::{PageMethod, PageOp};

/// What the test typed on the page since its last move, `New()` or action.
#[derive(Clone, Copy, Default, PartialEq, Debug)]
pub(crate) enum TypedSince {
    #[default]
    Nothing,
    /// One accepted SetValue, on the control of the single key field.
    Key,
    /// Anything else: another control, a second SetValue, or one that raised.
    Other,
}

/// A measured shape of a SetValue on an expression control.
#[derive(Clone, Copy, PartialEq, Debug)]
pub(super) enum ExprSetValue {
    /// The new row is inserted before the control validates.
    InsertsNewRow,
    /// The write runs on the row as it is.
    Ordinary,
}

/// The old value that `control_set_value_now` took in place of a refused read.
#[derive(Default)]
pub(super) struct OldValue {
    case: Option<ExprSetValue>,
    refusal: Option<Signal>,
}

impl OldValue {
    /// The read of the old value was refused, so nothing may show it: an error of the write becomes that refusal.
    pub(super) fn unread(&self) -> bool {
        self.refusal.is_some()
    }
}

impl Session {
    /// The test's SetValue, with the refusal of the read of the old value where the shape is not measured. An error of the
    /// write is not served after a refused read (what the control shows then is not pinned), except the failed insert.
    pub(super) fn control_set_value_or_refuse(
        &mut self,
        st: &St,
        idx: usize,
        args: &mut [Value],
    ) -> Result<Value, Signal> {
        let mut old = OldValue {
            case: self.expr_set_value_case(st, idx)?,
            refusal: None,
        };
        let written = self.control_set_value_now(st, idx, args, &mut old);
        let failed_insert = self.pages.set_value_insert_error.take();
        match (written, failed_insert, old.refusal) {
            (Err(Signal::Error(_)), _, Some(refusal)) => Err(refusal),
            (Ok(_), Some(Signal::Error(first)), Some(_)) if old.case == Some(ExprSetValue::InsertsNewRow) => {
                Err(self.raise_failed_insert(st, &first)?)
            }
            (Ok(_), Some(_), Some(refusal)) => Err(refusal),
            (Ok(_), Some(failed_insert), None) => Err(failed_insert),
            (written, _, _) => written,
        }
    }

    /// The value control `idx` holds before SetValue writes it. In a measured shape the refusal of a test's read after an
    /// unpinned call goes into `old`; a read refused for any other reason stays refused.
    pub(super) fn value_before_set(&mut self, st: &St, idx: usize, old: &mut OldValue) -> Result<Value, Signal> {
        let refusal = match self.control_value(st, idx) {
            Err(refusal @ Signal::Unsupported(_)) if old.case.is_some() => refusal,
            read => return read,
        };
        // The same read without the measured calls: what it still refuses has another reason.
        let doubts = st.borrow().shown_doubts;
        st.borrow_mut().shown_doubts = doubts & !(DOUBT_NEW | DOUBT_LAST | DOUBT_PREVIOUS | DOUBT_ACTION);
        let read = self.control_value(st, idx);
        st.borrow_mut().shown_doubts = doubts;
        match read {
            Ok(value @ (Value::Text(_) | Value::Decimal(_) | Value::Boolean(_))) => {
                assume(Assumption::PageExpressionControlSetValueAfterUnpinnedCall);
                old.refusal = Some(refusal);
                Ok(value)
            }
            _ => Err(refusal),
        }
    }

    /// The measured shape of a SetValue on control `idx` after a call whose refresh is not pinned, or `None`. The probe's
    /// pages: a control outside the repeater, bound to an expression, on a page over a database table with one Integer key,
    /// without OnAfterGetRecord and OnAfterGetCurrRecord, that the test opened with OpenEdit (or an unlinked ListPart of a
    /// Card it opened so).
    pub(super) fn expr_set_value_case(&self, st: &St, idx: usize) -> Result<Option<ExprSetValue>, Signal> {
        let engine = self.engine();
        let s = st.borrow();
        let doubts = s.shown_doubts;
        let measured_calls = DOUBT_NEW | DOUBT_LAST | DOUBT_PREVIOUS | DOUBT_ACTION;
        if doubts & measured_calls == 0
            || doubts & !(measured_calls | DOUBT_KEPT | DOUBT_ASSUMED) != 0
            || !matches!(page_of(&engine, st).controls[idx].binding, ir::Binding::Expr(_))
            || s.lookup_setting_value
            || s.new_row_inserted_by_trigger
            || s.focus == Some(idx)
            || !self.has_source(st)
            || self.in_repeater(st, idx)
            || self.declares(st, "onaftergetrecord")
            || self.declares(st, "onaftergetcurrrecord")
            || !self.opened_as_probed(st)
        {
            return Ok(None);
        }
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let integer_key = matches!(table.keys[0].as_slice(), [k] if table.fields[*k].ty == RtType::Integer);
        if rec.borrow().temporary || !integer_key {
            return Ok(None);
        }
        let page_type = engine.object_facts[s.object as usize].page_type_lower();
        let delayed = self.page_property_true(st, "DelayedInsert");
        if doubts & DOUBT_NEW == 0 {
            let stored_row = page_type == "list" && !delayed && !s.draft && !s.dirty;
            return Ok((stored_row && s.typed_since == TypedSince::Nothing).then_some(ExprSetValue::Ordinary));
        }
        if !s.draft {
            return Ok(None);
        }
        Ok(match (page_type, delayed, s.typed_since) {
            ("card" | "list" | "listpart", _, TypedSince::Key)
            | ("document", false, TypedSince::Key)
            | ("card", false, TypedSince::Nothing) => Some(ExprSetValue::InsertsNewRow),
            ("card", true, TypedSince::Nothing) | ("list" | "listpart", _, TypedSince::Nothing) => {
                Some(ExprSetValue::Ordinary)
            }
            _ => None,
        })
    }

    /// The test opened the page with OpenEdit, or it is a ListPart without a link on a Card opened so.
    fn opened_as_probed(&self, st: &St) -> bool {
        let Some((host, control)) = st.borrow().host.clone() else {
            return st.borrow().test_open_edit();
        };
        let engine = self.engine();
        host.upgrade().is_some_and(|host| {
            host.borrow().test_open_edit()
                && self.is_card(&host)
                && page_of(&engine, &host).controls[control].part_link.is_none()
        })
    }

    /// The insert before the control validated failed with `first`. BC runs the table's OnInsert again after OnValidate and
    /// raises that error from SetValue; the page then closes without a save.
    fn raise_failed_insert(&mut self, st: &St, first: &al_builtins::native::AlError) -> Result<Signal, Signal> {
        match self.insert_draft(st) {
            Err(Signal::Error(e)) if e.code == first.code && e.message == first.message => {
                st.borrow_mut().close.insert_failed_at_set_value();
                Ok(unnamed_validation_error(&e.message))
            }
            Err(Signal::Error(_)) | Ok(()) => unsupported(
                "SetValue on an expression control of a new row whose first insert failed and whose second one did not fail the same way (not pinned)",
            ),
            Err(other) => Err(other),
        }
    }

    /// The insert of the new row that `activate` made for expression control `idx` failed with `e`: kept for
    /// `raise_failed_insert`. Measured: a duplicate key and an Error of the table's OnInsert, on a page without
    /// OnInsertRecord whose code wrote nothing.
    pub(super) fn keep_failed_insert(
        &mut self,
        st: &St,
        e: Box<al_builtins::native::AlError>,
        wrote: bool,
    ) -> Result<(), Signal> {
        if wrote || self.declares(st, "oninsertrecord") || !matches!(e.code.as_str(), "DB:RecordExists" | "Dialog") {
            return unsupported(
                "SetValue on an expression control of a new row whose insert fails (only a duplicate key and an error of the table's OnInsert are measured)",
            );
        }
        self.pages.set_value_insert_error = Some(Signal::Error(e));
        Ok(())
    }

    /// Notes what the test's call `method` typed on page `st` (`TypedSince`).
    pub(super) fn note_typed_since(&mut self, method: PageOp, st: &St, target: Option<&ControlTarget>, ok: bool) {
        let typed = match (method.method(), target) {
            (PageMethod::SetValue, Some(ControlTarget::Control(idx))) => {
                let first = st.borrow().typed_since == TypedSince::Nothing;
                if ok && first && self.is_single_key_control(st, *idx) {
                    TypedSince::Key
                } else {
                    TypedSince::Other
                }
            }
            (PageMethod::Invoke, _)
            | (
                PageMethod::New
                | PageMethod::First
                | PageMethod::Last
                | PageMethod::Next
                | PageMethod::Previous
                | PageMethod::GoToRecord
                | PageMethod::GoToKey
                | PageMethod::OpenEdit
                | PageMethod::OpenView
                | PageMethod::OpenNew,
                None,
            ) => TypedSince::Nothing,
            _ => return,
        };
        st.borrow_mut().typed_since = typed;
    }

    fn is_single_key_control(&self, st: &St, idx: usize) -> bool {
        let ir::Binding::Field(pos) = page_of(&self.engine(), st).controls[idx].binding else {
            return false;
        };
        self.table(&self.page_rec(st)).is_ok_and(|t| t.keys[0] == [pos])
    }
}
