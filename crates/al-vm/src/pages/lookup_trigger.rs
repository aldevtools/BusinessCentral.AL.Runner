//! The OnLookup trigger that `TestPage.<control>.Lookup()` starts, and what an error out of it does.

use super::*;

/// What a looked-up text gets on a Time or DateTime control.
enum LookupAnswer {
    /// The entry refusal, without a reason.
    Refused,
    /// A .NET cast error AL cannot trap.
    Untrappable,
    /// No cell: the earlier answer.
    NotMeasured,
}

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
                self.refuse_temporal_lookup_text(st, idx, t)?;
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

    /// The text an OnLookup returns is never the value of a Time or DateTime control (assumption testpage-typed-clock-text,
    /// corpus-pr3118:"CTX Clock Route Tests", LookupCell and its header). A request page control refuses the entry
    /// without a reason; on another page BC raises a .NET cast error that AL cannot trap, so the call is refused.
    /// `Ok`: another type, an empty text or another language, none of them measured.
    fn refuse_temporal_lookup_text(&mut self, st: &St, idx: usize, text: &str) -> Result<(), Signal> {
        let Some(ty @ (RtType::Time | RtType::DateTime)) = self.control_type(st, idx, &Value::Null) else {
            return Ok(());
        };
        if !matches!(self.control_format(st, idx)?.language, None | Some(1033)) {
            return Ok(());
        }
        match self.lookup_answer(st, idx, text) {
            LookupAnswer::Refused => {}
            LookupAnswer::NotMeasured => return Ok(()),
            LookupAnswer::Untrappable => {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TestPageTypedClockText);
                return unsupported(
                    "Lookup() on a Time or DateTime control whose OnLookup returns a text, outside a request page: BC raises a .NET InvalidCastException (String to DateTime) that AL cannot trap",
                );
            }
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TestPageTypedClockText);
        let caption = self.control_caption(st, idx)?;
        let message = format!(
            "Your entry of '{}' is not an acceptable value for '{caption}'.",
            al_builtins::pagefmt::lookup_entry_name(text)
        );
        let rec_bound = self.control_field(st, idx).is_some();
        // No reason and no "Select Refresh" hint, also on a record field of a request page with a row.
        let suffix = "";
        let mut frame = self.validation_frame(st, idx, &caption);
        let facts = self.entry_validation_facts(st, idx, &ty, rec_bound, false);
        frame.error_kind = super::validation_text::ValidationErrorKind::Entry(facts);
        let engine = self.engine();
        let refused =
            super::validation_text::validation_signal(&engine, st, idx, message, suffix, "TestValidation", frame);
        self.mark_failed_entry(st, idx, &ty)?;
        Err(refused)
    }

    /// What BC does with a looked-up text on the control, by the cells of corpus-pr3118:"CTX Clock Route Tests". A request
    /// page refuses every text. A page variable in the repeater of a List with a source table refuses it too. A Card
    /// (record field or variable), a List record field or variable outside the repeater, and a part's record field
    /// raise the .NET error (the empty text too on the Card and the List's record field).
    fn lookup_answer(&mut self, st: &St, idx: usize, text: &str) -> LookupAnswer {
        if self.is_request_page(st) {
            return LookupAnswer::Refused;
        }
        let page_type = self.engine.object_facts[st.borrow().object as usize].page_type_lower();
        let field = self.control_field(st, idx).is_some();
        let top = st.borrow().host.is_none();
        match (page_type, field) {
            ("card", _) if top => LookupAnswer::Untrappable,
            ("list", true) if top => LookupAnswer::Untrappable,
            ("list", false) if top && !text.is_empty() => {
                if !self.in_repeater(st, idx) {
                    LookupAnswer::Untrappable
                } else if self.has_source(st) {
                    LookupAnswer::Refused
                } else {
                    LookupAnswer::NotMeasured
                }
            }
            ("listpart" | "cardpart", true) if !text.is_empty() => LookupAnswer::Untrappable,
            _ => LookupAnswer::NotMeasured,
        }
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
