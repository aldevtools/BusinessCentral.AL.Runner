//! The OnLookup trigger that `TestPage.<control>.Lookup()` starts, and what an error out of it does.

use super::*;

impl Session {
    pub(super) fn on_lookup_trigger(
        &mut self,
        st: &St,
        idx: usize,
        owner: Option<usize>,
        routine: usize,
    ) -> Result<Value, Signal> {
        // OnLookup(var Text): Boolean. The text it writes back replaces the field's value, and
        // the Boolean says whether the user picked anything (corpus
        // corpus:"TFL Tests"/Lookup_ControlWithTrigger_WinsOverTheTableFieldsOnLookup,
        // corpus:"Test Page Modal Handler Tests"/LookupModeModalClosesWithLookupOkAndValueReachesTheField). The text the trigger starts with is the
        // control's current text (assumed, docs/probes-needed.md).
        let object = owner.unwrap_or(st.borrow().object as usize);
        let inst = self.owner_instance(st, owner);
        let shown = self.lookup_start_text(st, idx, object, routine)?;
        let called = self.lookup_trigger_call(st, object, routine, inst, vec![Value::Text(shown.into())]);
        let called = match called {
            Err(e) => {
                st.borrow_mut().refresh.cancel();
                return self.lookup_error_outcome(Err(e)).unwrap_or(Ok(Value::Null));
            }
            ok => ok,
        };
        called.and_then(|(v, finals)| match (v, finals.first()) {
            (Value::Boolean(true), Some(Value::Text(t))) => {
                // Written back as the client would type it. The OnLookup of a page extension's modify block
                // leaves a Code field in the case it wrote (`Text := 'FromExt'` reads back FromExt), the page's
                // own trigger does not (FROMCTL) (corpus:"W2 Lookup Tests":
                // ModifyBlockOnLookup_ReturnsTrue, BC 27.5 and 29.0).
                self.save_typed_row_before_lookup_value(st, idx, owner)?;
                st.borrow_mut().lookup_setting_value = true;
                let r = self.control_set_value(st, idx, &mut [Value::Text(t.clone())]);
                st.borrow_mut().lookup_setting_value = false;
                let binding = page_of(&self.engine(), st).controls[idx].binding.clone();
                if let ir::Binding::Field(pos) = binding {
                    let rec = self.page_rec(st);
                    let is_code = matches!(rec.borrow().fields[pos], Value::Code(_));
                    if is_code && owner.is_some() && r.is_ok() {
                        rec.borrow_mut().fields[pos] = Value::Code(t.clone());
                    }
                }
                r
            }
            (Value::Boolean(true), other) => {
                unsupported(format!("an OnLookup trigger whose Text is {}", other.describe()))
            }
            _ => Ok(Value::Null),
        })
    }

    /// Before the picked text of a control's own OnLookup reaches the control, BC saves the host row the test typed into: the
    /// page's OnModifyRecord runs, then the table's OnModify when it answered true, then the control's OnValidate
    /// (testpage/LookupLeftMoveStops.al:613 Next_SaveWorks `lookup log` `lookup;M R1 typed;T-mod R1 typed;validate R2`; :582
    /// Next_SaveDenied `lookup;M R1 DENY;validate R2`, the denied row is not saved, then or later; corpus pull request 1467, assumption
    /// `lookup-move-error-drops-refresh`). Measured on the probe's host only (`typed_row_lookup_host`); every other page keeps
    /// main's path. A save that raises an error is refused: BC then runs the OnValidate, saves again and raises a validation
    /// error (:513 Lookup_SaveFails), which is not built.
    fn save_typed_row_before_lookup_value(&mut self, st: &St, idx: usize, owner: Option<usize>) -> Result<(), Signal> {
        if !self.typed_row_lookup_host(st, idx, owner) {
            return Ok(());
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::LookupMoveErrorDropsRefresh);
        match self.save_row(st) {
            Err(Signal::Error(_)) => unsupported(
                "a TestField.Lookup whose save of the typed host row raises an error (BC validates, saves again and raises a validation error; not built)",
            ),
            Err(other) => Err(other),
            // A row OnModifyRecord denied is not saved again by the next move (:582 `move log` `agcr R2;agcr R2`).
            Ok(()) => {
                st.borrow_mut().dirty = false;
                Ok(())
            }
        }
    }

    /// The probe's host page 75654 of LookupLeftMoveStops.al, each fact by equality: a top-level open List page whose cursor is on
    /// a stored row the test typed into (not a new line), with OnModifyRecord and OnAfterGetCurrRecord and without
    /// OnAfterGetRecord, one part that is a ListPart linked by three fields; the control is the page's own, bound to a field of
    /// a page's global record (a writable expression, `__sourceset`) outside the repeater, with an OnValidate.
    fn typed_row_lookup_host(&self, st: &St, idx: usize, owner: Option<usize>) -> bool {
        let part = {
            let s = st.borrow();
            let row = s.host.is_none() && s.open && s.dirty && !s.draft && s.cursor == Cursor::Row;
            match (row, s.parts.as_slice()) {
                (true, [(i, q)]) => Some((*i, q.clone())),
                _ => None,
            }
        };
        let Some((part_idx, part)) = part else {
            return false;
        };
        if owner.is_some()
            || self.in_repeater(st, idx)
            || !self.declares(st, "onmodifyrecord")
            || !self.declares(st, "onaftergetcurrrecord")
            || self.declares(st, "onaftergetrecord")
            || !part.borrow().parts.is_empty()
        {
            return false;
        }
        let engine = self.engine();
        let page = page_of(&engine, st);
        let control = &page.controls[idx];
        let list_part = matches!(&engine.object_facts[part.borrow().object as usize].page_type,
            Some(ir::PageType::Other(o)) if o == "listpart");
        let three_fields = page.controls[part_idx].part_link.as_ref().is_some_and(|l| {
            l.view.is_none()
                && l.provider.is_none()
                && l.entries.len() == 3
                && l.entries.iter().all(|e| matches!(e, ir::LinkEntry::Field(..)))
        });
        engine.object_facts[st.borrow().object as usize].page_type == Some(ir::PageType::List)
            && matches!(control.binding, ir::Binding::Expr(_))
            && control.trigger("__sourceset").is_some()
            && control.trigger("onvalidate").is_some()
            && list_part
            && three_fields
    }

    /// The table field's OnLookup that `TestPage.<control>.Lookup()` starts on the page's record.
    pub(super) fn field_on_lookup(&mut self, st: &St, object: usize, routine: usize) -> Result<Value, Signal> {
        let rec = self.page_rec(st);
        st.borrow_mut().refresh.cancel();
        let called = self.call_on_record(object, routine, rec, None, Vec::new());
        if let Some(done) = self.lookup_error_outcome(called.map(|_| Value::Null)) {
            return done;
        }
        // The control now shows what the trigger wrote, as an edit of the row (assumed,
        // docs/probes-needed.md).
        st.borrow_mut().dirty = true;
        self.run_refresh(st)?;
        Ok(Value::Null)
    }

    /// What an error out of an OnLookup that `TestPage.<control>.Lookup()` started does. An error with an empty text (`Error('')`) ends
    /// the call quietly: the test goes on, the error becomes the last error (empty text, code Dialog) and the rows the trigger wrote
    /// before it stay (corpus:"LT WC Lookup Empty Error" WcTableFieldLookup_CancelEmptyError_NoAsserterror,
    /// WcControlLookup_CancelEmptyError_NoAsserterror, WcControlLookup_DirectEmptyError_NoAsserterror; BC 27.5). An error with a text
    /// comes out with the code `TestWrapped:Dialog` (WcTableFieldLookup_CancelTextError_Asserterror; pinned for the table field's
    /// trigger, the control's own trigger is assumed to match, docs/probes-needed.md). Returns None for a result that is not an error.
    pub(super) fn lookup_error_outcome(&mut self, r: Result<Value, Signal>) -> Option<Result<Value, Signal>> {
        match r {
            Err(Signal::Error(mut e)) if e.message.is_empty() => {
                if let Some(own) = e.code.strip_prefix("TestWrapped:") {
                    e.code = own.to_string();
                }
                if let Err(s) = self.hold_error(*e) {
                    return Some(Err(s));
                }
                Some(Ok(Value::Null))
            }
            Err(Signal::Error(mut e)) if e.code == "Dialog" => {
                e.code = "TestWrapped:Dialog".into();
                Some(Err(Signal::Error(e)))
            }
            Err(other) => Some(Err(other)),
            Ok(_) => None,
        }
    }
}
