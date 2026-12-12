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
                let save_failed = self.save_typed_row_before_lookup_value(st, idx, owner)?;
                st.borrow_mut().lookup_setting_value = true;
                let r = self.control_set_value(st, idx, &mut [Value::Text(t.clone())]);
                st.borrow_mut().lookup_setting_value = false;
                if save_failed {
                    return r.and_then(|_| self.save_of_validate_fails_again(st));
                }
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
    /// `lookup-typed-row-saved-before-value`). A save that fails in the table's OnModify is not an error of the Lookup: BC runs the
    /// OnValidate, whose `CurrPage.Update(false)` saves again, fails again and raises the validation error (:513 Lookup_SaveFails,
    /// `lookup;M R1 FAILMOD;T-mod R1 FAILMOD;validate R2;M R1 FAILMOD;T-mod R1 FAILMOD`); the row stays edited, so the save the
    /// OnValidate asks for is the existing one. Measured on the probe's host only (`typed_row_lookup_host`); every other page keeps
    /// main's path. Any other error of the save (OnModifyRecord, a subscriber, `Page cannot be saved.`) is refused.
    fn save_typed_row_before_lookup_value(
        &mut self,
        st: &St,
        idx: usize,
        owner: Option<usize>,
    ) -> Result<bool, Signal> {
        if !self.typed_row_lookup_host(st, idx, owner)? {
            return Ok(false);
        }
        let depth = self.frames.len();
        st.borrow_mut().save_failure_depth = None;
        match self.save_row(st) {
            Err(Signal::Error(e)) if e.code == "Dialog" && st.borrow().save_failure_depth == Some(depth) => {
                // The table's OnModify raised (`save_row_outcome` sets the depth for the page's own Modify only).
                if !self.table_unextended_unsubscribed(st) {
                    return unsupported(
                        "a TestField.Lookup whose save of the typed host row fails in the OnModify of a table with an extension or a subscriber (not measured)",
                    );
                }
                Ok(true)
            }
            Err(Signal::Error(_)) => unsupported(
                "a TestField.Lookup whose save of the typed host row raises an error outside the table's OnModify (not measured)",
            ),
            Err(other) => Err(other),
            // A row OnModifyRecord denied is not saved again by a later step (:582 `move log` `agcr R2;agcr R2`).
            Ok(()) => {
                st.borrow_mut().dirty = false;
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::LookupTypedRowSavedBeforeValue);
                Ok(false)
            }
        }
    }

    /// The OnValidate's `CurrPage.Update(false)` after a save that failed (`save_typed_row_before_lookup_value`): the row is still
    /// edited, so the save runs again and fails again, and the Lookup raises the validation error (:513 Lookup_SaveFails,
    /// `validate R2;M R1 FAILMOD;T-mod R1 FAILMOD`, error `Validation error for Field: ,  Message = '<the error>'`). The page stays
    /// open with the control showing the picked value; the move after it saves nothing (`agcr R2` alone). An OnValidate that
    /// asked for no `CurrPage.Update(false)` is not measured and refused.
    fn save_of_validate_fails_again(&mut self, st: &St) -> Result<Value, Signal> {
        if !st.borrow().lookup_left.deferred() {
            return unsupported(
                "a TestField.Lookup whose save of the typed host row failed and whose OnValidate asks for no CurrPage.Update(false) (not measured)",
            );
        }
        let depth = self.frames.len();
        st.borrow_mut().save_failure_depth = None;
        match self.save_row(st) {
            Err(Signal::Error(e)) if e.code == "Dialog" && st.borrow().save_failure_depth == Some(depth) => {
                st.borrow_mut().dirty = false;
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::LookupTypedRowSavedBeforeValue);
                Err(error_code(
                    format!("Validation error for Field: ,  Message = '{}'", e.message),
                    "TestValidation",
                ))
            }
            _ => unsupported(
                "a TestField.Lookup whose second save of the typed host row does not fail as the first did (not measured)",
            ),
        }
    }

    /// The probe's host page 75654 of LookupLeftMoveStops.al, each fact by equality: a top-level open List page without a page
    /// extension or a subscriber, whose cursor is on a stored row (not a new line) that a test SetValue typed into (`typed_row`: a
    /// Text field of the repeater row, not a key field, a value other than the stored one, the row as typed), with OnModifyRecord and
    /// OnAfterGetCurrRecord and without OnAfterGetRecord, one part that is a ListPart linked by three fields and ModifyAllowed left
    /// true; the control is the page's own, outside the repeater, bound to a field of a global record variable of another table that
    /// is not temporary (`Setting."Resource No."`, no array element), with an OnValidate.
    fn typed_row_lookup_host(&self, st: &St, idx: usize, owner: Option<usize>) -> Result<bool, Signal> {
        let part = {
            let s = st.borrow();
            let row = s.host.is_none() && s.open && s.dirty && !s.draft && s.cursor == Cursor::Row;
            match (row, s.parts.as_slice()) {
                (true, [(i, q)]) => Some((*i, q.clone())),
                _ => None,
            }
        };
        let Some((part_idx, part)) = part else {
            return Ok(false);
        };
        let rec = self.page_rec(st);
        let typed = st.borrow().typed_row.clone();
        let typed_row_stands = typed.is_some_and(|t| {
            Self::same_values(&t, &rec.borrow().fields) && !Self::same_values(&t, &self.page_xrec_fields(st))
        });
        if owner.is_some()
            || !typed_row_stands
            || !self.unextended_unsubscribed(st)
            || self.in_repeater(st, idx)
            || !self.declares(st, "onmodifyrecord")
            || !self.declares(st, "onaftergetcurrrecord")
            || self.declares_or_ext_declares(st, "onaftergetrecord")
            || flag_denied(&self.engine(), st.borrow().object as usize, "ModifyAllowed")?
        {
            return Ok(false);
        }
        let engine = self.engine();
        let page = page_of(&engine, st);
        let control = &page.controls[idx];
        let own_table = rec.borrow().table as usize;
        // A field of a global record variable of the page (`var_slot`, not an array element) of another table, not temporary.
        let other_table_global = match (control.var_field, control.var_slot, control.array_element_field) {
            (Some((t, _)), Some(slot), None) => {
                t != own_table
                    && matches!(
                        engine.program.objects[st.borrow().object as usize].globals.get(slot).map(|g| &g.ty),
                        Some(RtType::Record(g, false)) if *g as usize == t
                    )
            }
            _ => false,
        };
        Ok(
            engine.object_facts[st.borrow().object as usize].page_type == Some(ir::PageType::List)
                && control.kind == ir::ControlKind::Field
                && other_table_global
                && matches!(control.binding, ir::Binding::Expr(_))
                && control.trigger("__sourceset").is_some()
                && control.trigger("onvalidate").is_some()
                && Self::part_linked_by_fields(&engine, page, part_idx, &part, "listpart", 3),
        )
    }

    /// The row a test SetValue of control `idx` just typed (`PageState::typed_row`): a Text field of the repeater row, not a key
    /// field, with a value other than the stored one, on a stored row of a page that holds the edit. `None` for any other SetValue.
    pub(super) fn typed_text_row(&self, st: &St, idx: usize) -> Result<Option<Vec<Value>>, Signal> {
        let engine = self.engine();
        let ir::Binding::Field(pos) = page_of(&engine, st).controls[idx].binding else {
            return Ok(None);
        };
        let on_row = {
            let s = st.borrow();
            s.open && s.dirty && !s.draft && s.cursor == Cursor::Row
        };
        if !on_row || !self.has_source(st) || !self.in_repeater(st, idx) {
            return Ok(None);
        }
        let rec = self.page_rec(st);
        let fields = rec.borrow().fields.to_vec();
        let in_key = self.table(&rec)?.keys[0].contains(&pos);
        let typed =
            matches!(fields[pos], Value::Text(_)) && !in_key && !Self::same_values(&fields, &self.page_xrec_fields(st));
        Ok(typed.then_some(fields))
    }

    /// The page's source table has no table extension and no event subscriber.
    fn table_unextended_unsubscribed(&self, st: &St) -> bool {
        let engine = self.engine();
        let table = self.page_rec(st).borrow().table as usize;
        engine.program.objects[table]
            .table
            .as_ref()
            .is_some_and(|t| t.extensions.is_empty())
            && !engine.events.any_subscriber_of(table)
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
