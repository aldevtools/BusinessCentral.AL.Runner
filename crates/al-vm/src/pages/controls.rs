//! Writing a control and the `TestField` methods. Entry points: `control_set_value`,
//! `test_control_op`.
use super::ext_validate_part_reads::PartProbe;
use super::part_reads_again::ValidateStart;
use super::pinned_shape::TestCall;
use super::*;
use crate::platform::relation_field_no_readers::ControlRead;
use crate::records::ValidateSite;
use al_builtins::page_op::{PageMethod, PageOp};

impl Session {
    /// `TestField.SetValue`: activates the control, turns the value into what the control would
    /// have been typed with, validates the field (the table's OnValidate, then the page control's),
    /// and records a refusal in the control's ledger (corpus:"TestPage ValidationError Tests",
    /// the file header of corpus:"RSV Tests", corpus:"TPB Bool Tests").
    pub(super) fn control_set_value(&mut self, st: &St, idx: usize, args: &mut [Value]) -> Result<Value, Signal> {
        if st.borrow().request_new_blank {
            return unsupported("SetValue on a request page after New() (only Close, OK and Cancel are pinned)");
        }
        // A control with a TableRelation takes the related row's key, raises the related table's error or refuses
        // (`relation_text_entry.rs`).
        self.relation_text_entry(st, idx, args)?;
        if st.borrow().lookup_setting_value {
            st.borrow_mut().lookup_left.value_written();
        }
        // A filter field (a page variable) whose OnValidate refills a temporary Worksheet: the client reads the new rows
        // (`reread_after_refill_by_validate`, RmTempRefill.al:215-:320), on a collapsed tree too (al-runner issue 6550).
        let engine = self.engine();
        let refill_held = (matches!(
            page_of(&engine, st).controls[idx].binding,
            ir::Binding::Var(_) | ir::Binding::BaseVar(_)
        ) && page_of(&engine, st).controls[idx].trigger("onvalidate").is_some()
            && self.temp_refill_shape_or_tree(st))
        .then(|| self.row_key(&self.page_rec(st)))
        .transpose()?;
        // The rows of a tree the client had expanded: putting the cut back after OnValidate may expand the parent of Rec's row.
        let expanded = st.borrow().expanded.clone();
        // A control write ends the shape `next_held_row_read` reads in (`set_value_reading_held_row` read before this).
        st.borrow_mut().next_held_row = None;
        // The row a part held before this write (`part_refresh_find_forward.rs` compares it with the row after).
        let held_row =
            (st.borrow().host.is_some() && self.has_source(st)).then(|| self.page_rec(st).borrow().fields.to_vec());
        st.borrow_mut().row_before_write = held_row;
        let writes_before = self.write_mark().0;
        let r = match (
            self.control_set_value_now(st, idx, args),
            self.pages.set_value_insert_error.take(),
        ) {
            (Ok(_), Some(failed_insert)) => Err(failed_insert),
            (r, _) => r,
        };
        if let (Ok(_), Some(held)) = (&r, refill_held) {
            if !st.borrow().refresh.asked()
                && self.temp_refill_shape_or_tree(st)
                && self.held_rows_changed(st, writes_before)?
            {
                self.reread_after_refill_by_validate(st, &held, expanded)?;
            }
        }
        if r.is_ok() {
            self.page_code_ran(st)?;
        }
        if r.is_ok() && st.borrow().dirty && !st.borrow().draft {
            st.borrow_mut().set_value_held = true;
        }
        // The control now holds an explicit value (see `PageState::set_controls`).
        if !st.borrow().set_controls.contains(&idx) {
            st.borrow_mut().set_controls.push(idx);
        }
        r
    }

    /// The ordinals the control's own ValuesAllowed lets through, or `None` without one. Pinned for an Enum or Option control
    /// whose list names values by name or ordinal (corpus:"LT Y37 VA Tests": a ConfirmationDialog
    /// field over a global record's Enum field and an Option variable, request page Enum variables, a list's Rec field;
    /// corpus:"LT P123 PValuesAllowed Tests", a card's Rec field). Other shapes are refused.
    pub(super) fn values_allowed(&self, st: &St, idx: usize, ty: &RtType) -> Result<Option<Vec<i32>>, Signal> {
        let engine = self.engine();
        let ctl = &page_of(&engine, st).controls[idx];
        let name = ctl.name.clone();
        let list = match ctl.prop("valuesallowed") {
            None => return Ok(None),
            Some(ir::PropVal::Lit(v)) => v.clone(),
            Some(_) => {
                return unsupported(format!(
                    "SetValue on control {name}, whose ValuesAllowed is computed (not pinned)"
                ));
            }
        };
        let field = self.control_field(st, idx);
        let field_prop = |n: &str| {
            field
                .as_ref()
                .is_some_and(|f| f.properties.iter().any(|(k, _)| k.eq_ignore_ascii_case(n)))
        };
        // An Enum control's list replaces the field's (corpus:"LT Y65 VA Tests"/Y65_ValuesAllowed_Wizard_OptionAndInteger, corpus:"LT Y65 VA Tests"/Y65_ValuesAllowed_Wizard_DecimalAndControlList, `table_values_allowed`).
        if field_prop("ValuesAllowed") && !matches!(ty, RtType::Enum(_)) {
            return unsupported(format!(
                "SetValue on control {name}, with ValuesAllowed over a field with ValuesAllowed (not pinned)"
            ));
        }
        if matches!(ctl.binding, ir::Binding::Field(_)) && self.shows_no_row(st, idx) {
            return unsupported(format!(
                "SetValue on control {name}, which has ValuesAllowed, without a row (not pinned)"
            ));
        }
        let values: Vec<(i32, String)> = match ty {
            RtType::Enum(id) if self.enum_option_list(st, idx, *id)?.is_none() => {
                engine.program.objects[*id as usize].enum_values.clone()
            }
            RtType::Option(members) if ctl.prop("optioncaption").is_none() && !field_prop("OptionCaption") => {
                members.iter().enumerate().map(|(i, m)| (i as i32, m.clone())).collect()
            }
            _ => {
                return unsupported(format!(
                    "SetValue on control {name}, which has ValuesAllowed, of a type other than an Enum or Option without captions (not pinned)"
                ));
            }
        };
        match allowed_ordinals(&list, &values) {
            Some(v) => Ok(Some(v)),
            None => unsupported(format!(
                "SetValue on control {name}, whose ValuesAllowed names no value of its type (not pinned)"
            )),
        }
    }

    /// The type of the record field a control of a page with no source table is bound to, when it names a field of a global
    /// record: Code, Text, Integer, Decimal, Boolean, Date, BigInteger, Time and Option are pinned (testpage/no-source-controls/
    /// corpus:"TP NoSource GlobalRec SetValue"/SetValue_EveryKind_TextArgs_ValueReadBack; al-runner issue 6918). An Option field there
    /// shows and takes its member names (27.5, 28.5 and 29.0).
    /// On a request page see `request_record_choice_type`.
    fn global_record_field_type(&self, st: &St, idx: usize, no_source_expr: bool) -> Result<Option<RtType>, Signal> {
        if !no_source_expr {
            return Ok(self.request_record_choice_type(st, idx));
        }
        let engine = self.engine();
        let ty = page_of(&engine, st).controls[idx].var_field.and_then(|(t, p)| {
            engine.program.objects[t]
                .table
                .as_ref()
                .map(|tb| tb.fields[p].ty.clone())
        });
        Ok(ty)
    }

    /// The validation message of an entry longer than the control's Text or Code field allows, if it is one: a Text variable
    /// given too many characters (corpus:"Probe Page Variable MinMax"/DecimalVariable_OutsideTheBounds_RaisesATestValidationError), a table field's overlong text
    /// (corpus:"LT P81 Page Validate"/TestPage_SetValue_NameTooLong). A Code field of a global record on a page with no source table
    /// says the same (testpage/no-source-controls/NoSourceGlobalRecordSetValue.al SetValue_TextThatDoesNotFit_Errors :258 `railcar 21
    /// chars`, an upper-case entry). Whether it shows a lower-case entry upper-cased
    /// is not pinned.
    fn overlong_entry(&self, st: &St, idx: usize, ty: &RtType, parsed: &Value) -> Result<Option<String>, Signal> {
        let (max, t) = match (ty, parsed) {
            (RtType::Text(Some(max)), Value::Text(t)) => (*max as usize, t),
            (RtType::Code(Some(max)), Value::Text(t) | Value::Code(t))
                if page_of(&self.engine(), st).controls[idx].var_field.is_some() && !self.has_source(st) =>
            {
                if Value::text_len(t) > *max as usize && t.chars().any(char::is_lowercase) {
                    return unsupported(
                        "SetValue of an overlong lower-case text on a Code control (the message is not pinned)",
                    );
                }
                (*max as usize, t)
            }
            _ => return Ok(None),
        };
        let len = Value::text_len(t);
        Ok((len > max).then(|| {
            format!(
                "The length of the string is {len}, but it must be less than or equal to {max} characters. Value: {t}"
            )
        }))
    }

    /// A Time control bound to a field of a global record, on a page with no source table, takes `10:30:00` without AM or PM and
    /// shows `10:30:00 AM` (corpus:"TP NoSource GlobalRec SetValue" SetValue_EveryKind_TextArgs_ValueReadBack
    /// corpus:"TP NoSource GlobalRec SetValue"/SetValue_EveryKind_TextArgs_ValueReadBack `tm`). Measured for an hour below 12 only; other entries read as before.
    fn time_entry(&self, st: &St, idx: usize, ty: &RtType, text: &str) -> String {
        let global_rec = page_of(&self.engine(), st).controls[idx].var_field.is_some() && !self.has_source(st);
        let parts: Vec<&str> = text.split(':').collect();
        let small_hour = parts
            .first()
            .and_then(|h| h.parse::<u32>().ok())
            .is_some_and(|h| (1..12).contains(&h));
        let digits = parts.len() == 3
            && parts[1..]
                .iter()
                .all(|p| p.len() == 2 && p.chars().all(|c| c.is_ascii_digit()));
        if matches!(ty, RtType::Time) && global_rec && small_hour && digits {
            format!("{text} AM")
        } else {
            text.to_string()
        }
    }

    /// On a control bound to a field of a global record of a page with no source table the refused-entry texts of an Integer,
    /// Boolean, Date and Option field are pinned (corpus:"TP NoSource GlobalRec SetValue"/SetValue_TextThatDoesNotFit_Errors
    /// SetValue_TextThatDoesNotFit_Errors).
    fn refused_entry_text_pinned(&self, st: &St, idx: usize, ty: &RtType) -> bool {
        page_of(&self.engine(), st).controls[idx].var_field.is_some()
            && matches!(ty, RtType::Integer | RtType::Boolean | RtType::Date | RtType::Option(_))
    }

    /// The activation of control `idx` by a SetValue (`activate`), with what its insert of the new row may raise: the insert of
    /// a row OnNewRecord inserted (`insert_of_trigger_inserted_row`), an error of OnInsertRecord (`insert_trigger_error`), and
    /// the insert on the row OnOpenPage inserted (`set_value_insert_hits_onopenpage_row`, raised once the value is written).
    fn activate_for_set_value(&mut self, st: &St, idx: usize) -> Result<(), Signal> {
        let writes = self.write_mark();
        let inserted_by_trigger = st.borrow().new_row_inserted_by_trigger;
        let (activated, origin) = self.traced(st, |s| s.activate(st, idx, true));
        if inserted_by_trigger {
            return Err(self.insert_of_trigger_inserted_row(st, idx, activated)?);
        }
        if let (Err(Signal::Error(e)), Some("oninsertrecord")) = (&activated, origin.as_deref()) {
            return Err(self.insert_trigger_error(st, e, writes)?);
        }
        match activated {
            Err(Signal::Error(e)) => match self.set_value_insert_hits_onopenpage_row(st, &e)? {
                Some(signal) => {
                    self.pages.set_value_insert_error = Some(signal);
                    Ok(())
                }
                None => Err(Signal::Error(e)),
            },
            other => other,
        }
    }

    /// The refresh after a SetValue of a control of `st` validated without an error: the page's own refresh (or its host's, after
    /// a part's CurrPage.Update), the parts' rows again after the host's CurrPage.SaveRecord, and, when the control's own
    /// OnValidate ran (`own_onvalidate`), the parts' link again (`part_reads_again.rs` `relink_parts_after_validate`). A list
    /// that showed no row before the OnValidate of control `idx` (`empty_view`) may be filled instead
    /// (`refresh_after_control_validate`).
    fn refresh_after_validate(
        &mut self,
        st: &St,
        idx: usize,
        rec_bound: bool,
        own_onvalidate: bool,
        empty_view: bool,
        start: ValidateStart,
    ) -> Result<(), Signal> {
        let saved = std::mem::take(&mut st.borrow_mut().save_record_called);
        let update_asked = st.borrow().refresh.asked();
        if update_asked && st.borrow().lookup_setting_value {
            self.defer_lookup_refresh(st);
        }
        let part_updates = Self::part_updates_in_validate(st);
        self.refresh_after_control_validate(st, idx, empty_view, update_asked)?;
        if own_onvalidate {
            self.relink_parts_after_validate(st)?;
            self.refill_parts_after_host_validate(st, idx, &part_updates, update_asked || saved)?;
        }
        if saved && !update_asked && rec_bound {
            self.reread_parts_after_host_save_record(st)?;
        }
        if !saved {
            self.reload_parts_after_host_validate_writes(st, start, update_asked)?;
        }
        self.refresh_caption_classes(st)
    }

    /// The close of a SetValue whose validate went through: the row it left, the control's refused entries, and the refresh
    /// (`refresh_after_validate`). `flags`: the control is record bound, it has its own OnValidate, the list showed no row.
    fn validated_set_value_done(
        &mut self,
        st: &St,
        idx: usize,
        flags: (bool, bool, bool),
        discard: Option<Vec<Value>>,
        start: ValidateStart,
    ) -> Result<(), Signal> {
        let (rec_bound, own_onvalidate, empty_view) = flags;
        self.validated_row_typed(st, rec_bound, discard)?;
        clear_refused_entries(st, idx);
        self.refresh_after_validate(st, idx, rec_bound, own_onvalidate, empty_view, start)
    }

    fn control_set_value_now(&mut self, st: &St, idx: usize, args: &mut [Value]) -> Result<Value, Signal> {
        // Taken first: a trigger that runs below may call SetValue itself.
        let from_variant = std::mem::take(&mut self.set_value_from_variant);
        if st
            .borrow()
            .deferred_overlong
            .as_ref()
            .is_some_and(|(i, _, _)| *i == idx)
        {
            st.borrow_mut().deferred_overlong = None;
        }
        // A subscriber to OnBeforeValidateEvent / OnAfterValidateEvent of this control would run in BC; the client does
        // not raise them yet, so a write to such a control is refused (a page that is merely opened is not).
        {
            let engine = self.engine();
            let object = st.borrow().object as usize;
            let name = page_of(&engine, st).controls[idx].name.clone();
            // The element is the control's name or the name of the field it shows.
            let field_name = self.control_field(st, idx).map(|f| f.name.clone());
            let names: Vec<&str> = std::iter::once(name.as_str()).chain(field_name.as_deref()).collect();
            for ev in ["onbeforevalidateevent", "onaftervalidateevent"] {
                // A subscriber of a declared and not compiled app, or one that names the field when the control
                // has another name, or one for every element, would run in BC and is not reached here.
                // Only a control bound to a record field is served: its events carry the page's Rec.
                let record_bound = matches!(page_of(&engine, st).controls[idx].binding, ir::Binding::Field(_));
                let unreached = engine
                    .events
                    .subscribers
                    .get(&(object, ev.to_string()))
                    .is_some_and(|v| {
                        v.iter().any(|s| {
                            s.element.is_empty()
                                || (names.iter().any(|n| s.element.eq_ignore_ascii_case(n))
                                    && (!record_bound || !s.element.eq_ignore_ascii_case(&name)))
                        })
                    });
                if unreached
                    || names
                        .iter()
                        .any(|n| engine.events.missing_for(object, ev, Some(n)).is_some())
                {
                    return unsupported(format!(
                        "page event {ev} of control {name}: a subscriber listens, and the test client does not raise it yet"
                    ));
                }
            }
        }
        // SetValue through a part whose control says Editable = false writes anyway
        // (corpus:"Probe Part Close Link":
        // Parts_EnabledReadsTheControl_EditableFalseDoesNotBlockWrites). New() and Next() onto the
        // new-row line of such a part are not pinned and stay refused.
        // A validation through the page starts on fresh table globals, also when the line is saved
        // first because the focus leaves the key control (corpus:"PW Table Globals Probe"/PageInsert_NewThenSetTxtThenClose_ValidationBeforeInsert,
        // PageInsert_NewThenSetTxtThenClose_ValidationBeforeInsert: OnInsert reads Counter 0 though
        // OnNewRecord set 9).
        if st.borrow().host.is_some() {
            self.save_unsaved_host_first(st)?;
            self.save_sibling_parts(st)?;
            self.insert_blank_after_empty_last(st, idx)?;
        } else if let ir::Binding::Field(pos) = page_of(&self.engine(), st).controls[idx].binding
            && st.borrow().draft
            && self.has_source(st)
        {
            let rec = self.page_rec(st);
            let table = self.table(&rec)?;
            let key = &table.keys[0];
            let key_blank = key.iter().all(|k| {
                let v = &rec.borrow().fields[*k];
                Self::same_values(
                    std::slice::from_ref(v),
                    std::slice::from_ref(&Value::default_for(&table.fields[*k].ty)),
                )
            });
            if !key.contains(&pos) && key_blank {
                st.borrow_mut().typed_before_key = true;
            }
        }
        self.save_before_page_var_validate(st, idx)?;
        if matches!(page_of(&self.engine(), st).controls[idx].binding, ir::Binding::Field(_)) && self.has_source(st) {
            self.reset_table_globals(&self.page_rec(st))?;
        }
        self.activate_for_set_value(st, idx)?;
        // Only an Update() requested by this call's triggers refreshes at its end.
        st.borrow_mut().refresh.cancel();
        let engine = self.engine();
        let page = page_of(&engine, st);
        let ctl = &page.controls[idx];
        let current = self.control_value(st, idx)?;
        // A control bound to an expression that can be written, on a page with no source table: the write itself is pinned
        // (corpus:"LT PnG Temp Control", corpus:"W1 Controls Tests"/TempRecordControl_SetValue `set_log`, `c_after`;
        // pages/array-element-fields/PageArrayPathSetValue.al:91-200 ArrayElementField_*), with the type of the value it gives now
        // (as `control_type` on a page with a source table; a Decimal, a Text or a Date). The page also refreshes after a later action
        // there (AGCR, corpus:"W1 Controls Tests"/TempRecordControl_SetValue#'buf_log' `buf_log`), which `action_invoke` serves for the page types whose refresh is pinned.
        let no_source_expr = matches!(ctl.binding, ir::Binding::Expr(_))
            && ctl.trigger("__sourceset").is_some()
            && !self.has_source(st)
            && !self.is_request_page(st);
        // A Decimal (the array element), a Text (the temporary record's field) and an Enum field of a global record on a
        // ConfirmationDialog (corpus:"LT Y37 VA Tests"/DialogHandler, corpus:"LT Y37 VA Tests"/LT_C315_Dialog_GlobalRecordEnumField) are pinned.
        let var_field_ty = self.global_record_field_type(st, idx, no_source_expr)?;
        let ty = var_field_ty
            .or_else(|| self.control_type(st, idx, &current))
            .or(match &current {
                Value::Decimal(_) if no_source_expr => Some(RtType::Decimal),
                Value::Text(_) if no_source_expr => Some(RtType::Text(None)),
                Value::Enum(id, _) if no_source_expr => Some(RtType::Enum(*id)),
                // A Date array element (corpus:"PNL No Source Array Wizard"/InputDialogHandler `date control, Date`).
                Value::Date(..) if no_source_expr => Some(RtType::Date),
                _ => None,
            });
        let Some(ty) = ty else {
            if no_source_expr {
                return unsupported(
                    "SetValue on a control bound to an expression of a page with no source table, whose value is of another kind (not pinned)",
                );
            }
            return unsupported("SetValue on a control whose type is not known");
        };
        if no_source_expr {
            st.borrow_mut().expr_set_no_source = true;
        }
        // The ordinals a control's ValuesAllowed lets through, for the shapes the corpus pins (`values_allowed`).
        let allowed = self.values_allowed(st, idx, &ty)?;
        let rec_bound = matches!(ctl.binding, ir::Binding::Field(_));
        // A SetValue on a host control while one of its parts holds a typed row that is not saved: the part saves that row
        // first, as it does when the host moves (corpus:"LT PnG Part Rows"/PendingPartRowSavedWhenHostMoves
        // PendingPartRowSavedWhenHostMoves) and when it closes (corpus:"OKP Ok Part Row Tests"); for a SetValue on a Document host
        // corpus:"LT QI SP Tests"/QI_PartNewRow_ThenHostSetValue, corpus:"LT QI SP Tests"/QI_PartEditedRow_ThenHostSetValue pin it (other hosts: assumption part-row-saved-before-host-set-value).
        let start = self.save_before_host_edit(st)?;
        // OnBefore/AfterValidate of `modify` wrap the control's OnValidate on a field-bound control (pageextensiontrigger/TestModified
        // ControlValidateTriggers_Tests.al); on a variable-bound request page control OnAfterValidate (6651, corpus:"LT Y64 LP Tests"/Y64_ReportExt_RequestPageLocal_ReporterShape), and OnBeforeValidate too on the
        // request page `unpinned_ext_validate` names;
        // on a variable-bound control of the page types and routes `ext_validate_on_variable_served` names both.
        let ext_validate = |name: &str| -> Vec<(usize, usize)> {
            ctl.ext_triggers
                .iter()
                .filter(|(n, _, _)| n == name)
                .map(|(_, e, r)| (*e, *r))
                .collect()
        };
        let (ext_before, ext_after) = (ext_validate("onbeforevalidate"), ext_validate("onaftervalidate"));
        if !rec_bound
            && self.unpinned_ext_validate(st, &ext_before, &ext_after)
            && !self.ext_validate_on_variable_served(st, idx, &ty)
        {
            return unsupported("OnBeforeValidate/OnAfterValidate on a control bound to a variable (not pinned)");
        }
        // With a table OnValidate: the table's validation (its events and OnValidate) first, then the page's
        // OnBeforeValidateEvent, OnBeforeValidate, the control's OnValidate, OnAfterValidate, the page's OnAfterValidateEvent
        // (corpus:"LT PnB Page Ext"/ModifyValidateTriggers_AroundTableOnValidate `Name.OnValidate:2,E1.Name.Before,
        // E1.Name.After`; corpus writer TT's branch al-runtime-rs-staging-tt, corpus:"MCV Validate Trigger Tests"
        // TT_TableOnValidate_Order, TT_TableOnValidate_Order_WithEvents; former assumption `page-ext-validate-table-onvalidate` (pinned on corpus master since bump 1030)).
        // Pinned by corpus:"MCV Validate Trigger Tests" TT_TableOnValidate_Order, TT_TableOnValidate_Order_WithEvents (was assumption `page-ext-validate-table-onvalidate`).
        let caption = self.control_caption(st, idx)?;
        let fmt = al_builtins::pagefmt::ControlFormat {
            work_date: self.work_date_day(),
            today: Some(self.today_day_number()),
            ..self.control_format(st, idx)?
        };
        let mut arg = args.first().cloned().unwrap_or(Value::Null);
        self.table_values_allowed_entry(st, idx, &ty, &mut arg, &current, from_variant)?;
        if self.request_record_choice_type(st, idx).is_some() {
            self.request_record_choice_entry(&ty, &mut arg, from_variant)?;
        }
        if from_variant && matches!(ty, RtType::Enum(_) | RtType::Option(_)) {
            self.variant_choice_text(st, idx, &ty, &mut arg)?;
        }
        // An Integer on an Enum control selects the value of that ordinal, also when its caption is blank (all spaces), although
        // that caption trims to '' and the empty text is refused: on a card with a row, for a control bound to a table field
        // and one bound to a page variable (corpus:"LT BE Enum SetValue Tests"/SetValue_FCompat_VariantInts_FromBlank
        // SetValue_FCompat_VariantInts_FromBlank, corpus:"LT BE Enum SetValue Tests"/SetValue_FCompat_IntVars_FromBlank IntVars, corpus:"LT BE Enum SetValue Tests"/SetValue_VCompat_VariantInts_FromBlank; controls/
        // corpus:"W2 Value Tests"/Enum_VariableControl_OtherSpellings `empty`). A variable control on a list, a page without a source
        // table or without a row
        // keeps assumption testpage-setvalue-blank-enum-member (Tests-ERM ERM Budget 134922 and ERM Budget UI 134927 call
        // `Budget.GLAccCategory.SetValue(0)` on page 113); a table-field control there is not pinned and refused.
        // The blank-captioned value itself handed in (a Variant holding it, `member0` at corpus:"LT BE Enum SetValue Tests"/SetValue_FCompat_VariantTexts_FromBlank) and a
        // Text of spaces (`space`, corpus:"LT BE Enum SetValue Tests"/SetValue_FCompat_VariantTexts_FromBlank, corpus:"LT BE Enum SetValue Tests"/SetValue_FCompat_TextVars_FromBlank; `litSpace`) select it the same way.
        let pinned_card = self.has_source(st) && !self.is_list(st) && !self.shows_no_row(st, idx);
        // On a list, a table-field control over an Enum field with NotBlank (not the control's) takes a Text of spaces and the
        // Integer 0 for its blank-captioned value " " as a card does, and shows ' ' (corpus:"LT BE Enum SetValue Tests"/QZ_NotBlankEnum_SetValueBlank_List
        // QZ_NotBlankEnum_SetValueBlank_List, `notblank after space`, `notblank after ordinal 0`). Without NotBlank it is not pinned.
        let pinned_list_not_blank = self.list_not_blank_control(st, idx, rec_bound);
        if let RtType::Enum(id) = &ty
            && let Some(why) = self.enum_ml_unpinned(*id, None, "SetValue and ValidateValue of an enum control")
        {
            return unsupported(why);
        }
        // The rows of a list whose enum's first member has the caption ' ' (`blank_enum_rows.rs`, al-runner issue 7380).
        let blank_list_rows = matches!(ty, RtType::Enum(id)
            if rec_bound && self.blank_enum_list_rows_pinned(st, idx, id, &arg, from_variant)?);
        let pinned_list_not_blank = pinned_list_not_blank || blank_list_rows;
        let mut blank_enum = None;
        if let (RtType::Enum(id), Value::Text(t) | Value::Code(t)) = (&ty, &arg) {
            if !t.is_empty() && t.chars().all(|c| c == ' ') {
                let o = &engine.program.objects[*id as usize];
                // A value without a Caption shows its name (the `" "` member of QzNotBlankEnumList.al, corpus:"LT BE Enum SetValue Tests"/QZ_NotBlankEnum_SetValueBlank_List);
                // pinned in that list shape and on a card with a row (corpus:"PNL Blank Member Captions"/BlankMember_NoCaption_ValueAndSetValueInputs
                // BlankMember_NoCaption_ValueAndSetValueInputs `Value := Format(member)` accepted, shows `[ ]/0`).
                let blank = o
                    .enum_captions
                    .iter()
                    .find(|(_, c)| !c.is_empty() && c.chars().all(|c| c == ' '))
                    .map(|(v, _)| *v)
                    .or_else(|| {
                        if !(pinned_list_not_blank || pinned_card) {
                            return None;
                        }
                        o.enum_values
                            .iter()
                            .find(|(v, n)| {
                                !n.is_empty()
                                    && n.chars().all(|c| c == ' ')
                                    && !o.enum_captions.iter().any(|(w, _)| w == v)
                            })
                            .map(|(v, _)| *v)
                    });
                if let Some(v) = blank {
                    if !pinned_card && !pinned_list_not_blank {
                        return unsupported(
                            "SetValue of a blank text on an Enum control with a blank caption on a list or a page without a row (not pinned)",
                        );
                    }
                    blank_enum = Some(Value::Enum(*id, v));
                }
            }
        }
        if let (RtType::Enum(id), Value::Enum(eid, _)) = (&ty, &arg) {
            if id == eid {
                let shown = self.control_text(st, idx, &arg)?;
                // A request page's Enum variable takes it too and shows ' ' (corpus:"LT Y37 VA Tests"/ReportHandler, corpus:"LT Y37 VA Tests"/LT_C315_RequestPage_EnumVariables).
                if !shown.is_empty() && shown.trim().is_empty() {
                    if !pinned_card && !blank_list_rows && !(self.is_request_page(st) && !rec_bound) {
                        return unsupported(
                            "SetValue of a blank-captioned Enum value on a control of a list or of a page without a row (not pinned)",
                        );
                    }
                    blank_enum = Some(arg.clone());
                }
            }
        }
        if let (Value::Integer(_), RtType::Enum(_)) = (&arg, &ty) {
            let converted = ops::convert(arg.clone(), &ty)?;
            let shown = self.control_text(st, idx, &converted)?;
            if !shown.is_empty() && shown.trim().is_empty() {
                if !pinned_card && !pinned_list_not_blank {
                    if rec_bound {
                        return unsupported(
                            "SetValue of an Integer selecting a blank-captioned Enum value on a table-field control of a list or of a page without a row (not pinned)",
                        );
                    }
                    al_builtins::assumptions::assume(
                        al_builtins::assumptions::Assumption::TestPageSetValueBlankEnumMember,
                    );
                }
                blank_enum = Some(converted);
            }
        }
        // An Integer that is no value of the Enum is refused naming the ordinal the control held before, on a card with a row
        // (corpus:"LT BE Enum SetValue Tests"/SetValue_FCompat_VariantInts_FromBlank `int5` from blank names '0', corpus:"LT BE Enum SetValue Tests"/SetValue_FCompat_VariantInts_FromBeta from Beta names '2'; a variable control corpus:"LT BE Enum SetValue Tests"/SetValue_VCompat_VariantInts_FromBlank).
        // Elsewhere it is not pinned.
        // An Option control does the same (corpus:"LT BE Enum SetValue Tests"/SetValue_FOpt_VariantInts_FromBlank from blank, corpus:"LT BE Enum SetValue Tests"/SetValue_FOpt_VariantInts_FromBeta from Beta; a variable control corpus:"LT BE Enum SetValue Tests"/SetValue_VOpt_VariantInts_FromBlank).
        let mut old_ordinal = None;
        let not_a_value = match (&arg, &ty, &current) {
            (Value::Integer(n), RtType::Enum(id), Value::Enum(_, held)) => {
                let is_value = engine.program.objects[*id as usize]
                    .enum_values
                    .iter()
                    .any(|(v, _)| i64::from(*v) == i64::from(*n));
                (!is_value).then_some(*held)
            }
            (Value::Integer(n), RtType::Option(members), Value::Option(held, _)) => {
                (!usize::try_from(*n).is_ok_and(|n| n < members.len())).then_some(*held)
            }
            _ => None,
        };
        // So does a request page control bound to an Option or Enum field of a global record, and Value then shows the held
        // ordinal (corpus:"RPT RpOpt Tests"/RequestPage_OptionFieldOfGlobalRecord_SetValueRefused, corpus:"RPT RpOpt Tests"/RequestPage_EnumFieldOfGlobalRecord_SetValueRefused).
        if let Some(held) = not_a_value {
            if !pinned_card && self.request_record_choice_type(st, idx).is_none() {
                return unsupported(
                    "SetValue of an Integer that is no value of the Enum or Option on a list or a page without a row (not pinned)",
                );
            }
            old_ordinal = Some(held.to_string());
        }
        // A value that is not a Text, handed to a Text or Code control (`text_control_value.rs`).
        let conv = if old_ordinal.is_some() {
            TextConv::Other
        } else {
            self.text_control_value(st, idx, &ty, &arg, rec_bound)?
        };
        let text = match &arg {
            _ if matches!(conv, TextConv::Deferred) => return Ok(Value::Null),
            _ if matches!(conv, TextConv::Text(_)) => match conv {
                TextConv::Text(t) => t.into(),
                _ => unreachable!(),
            },
            _ if old_ordinal.is_some() => old_ordinal.clone().unwrap_or_default().into(),
            Value::Text(t) | Value::Code(t) => t.clone(),
            other => {
                let converted = ops::convert(other.clone(), &ty)?;
                self.control_text(st, idx, &converted)?.into()
            }
        };
        // An Enum control that holds a refused entry shows the ordinal (see PageMethod::Value); an empty entry then is that
        // ordinal's text, which is refused as any ordinal is (corpus:"LT P161 Enum Control"/P161_EnumControl_SetValueSpellings_Captionless,
        // corpus:"LT P161 Enum Control"/P161_EnumControl_SetValueSpellings_Captionless: `Your entry of '0'` after two refusals, on a table field of a card). Not pinned for a control bound to a
        // variable or for an Option control.
        let holds_error = st.borrow().errors.iter().any(|(i, _)| *i == idx);
        let text = if text.is_empty() && holds_error && matches!(ty, RtType::Enum(_) | RtType::Option(_)) {
            match (&ty, &current) {
                (RtType::Enum(_), Value::Enum(_, ordinal)) if rec_bound && !self.is_list(st) => {
                    ordinal.to_string().into()
                }
                _ => {
                    return unsupported(
                        "SetValue of an empty text on an Option or Enum control that holds a refused entry (not pinned here)",
                    );
                }
            }
        } else {
            text
        };
        if let RtType::Enum(id) = &ty {
            self.note_enum(*id);
        }
        let enum_list = match &ty {
            RtType::Enum(id) => self.enum_option_list(st, idx, *id)?.map(|(list, _)| list),
            _ => None,
        };
        if enum_list.is_some() && text.is_empty() {
            return unsupported(
                "SetValue of the empty text on an Enum control with an OptionCaption or a caption with a comma (not pinned)",
            );
        }
        let enum_engine = engine.clone();
        let by_text = move |id: u32, t: &str| {
            let o = &enum_engine.program.objects[id as usize];
            // The client's list takes the first entry that matches, its spaces trimmed (` with bonus` for `with bonus`,
            // testpage/CvEnumCaptionComma.al:155-159; ` ` selects position 0 of ' ,c1,,,c4,c5',
            // corpus:"Test Page Enum Field Tests"/Enum_SparseOrdinals_PageOptionCaption_SetValue), and the value at that position; an entry past the last value is
            // refused (`c4`, corpus:"Test Page Enum Field Tests"/Enum_SparseOrdinals_PageOptionCaption_SetValue).
            if let Some(list) = &enum_list {
                let at = list.iter().position(|x| x.trim().eq_ignore_ascii_case(t))?;
                return o.enum_values.get(at).map(|(v, _)| *v);
            }
            // An enum control resolves by caption only; a value without a caption shows its name.
            // The bare member name of a captioned value is rejected, as on a real service tier
            // (corpus:"Test Page Enum Var Tests"/RunModal_EnumGlobalControl_ProcedureReadsBackTheHandlerChosenValue, corpus:"Test Page Enum Var Tests"/RunModal_EnumGlobalControl_SetValueRejectsTheBareMemberName, corpus:"Test Page Enum Var Tests"/KindHandlerRejectsMemberName).
            o.enum_values
                .iter()
                .find(|(v, name)| {
                    let shown = o.enum_captions.iter().find(|(c, _)| c == v).map_or(name, |(_, c)| c);
                    shown.eq_ignore_ascii_case(t)
                })
                .map(|(v, _)| *v)
        };
        // Without a row on the page there is nothing to refresh (pages/controls/W2ValueControls.al:Enum_RecordFieldControl_*).
        let no_row = self.shows_no_row(st, idx);
        // A list shows no Refresh hint (corpus:"LT PnC TestPage Validation"/GetValidationError_AfterFailedValidation, ValueAssign_Number_FromText_And_Decimal);
        // a card does (corpus:"TestPage ErrTeardown Tests", corpus:"TPB Bool Tests"/TestPageField_SetValue_TrueFalseSpelling_IsRefused).
        let suffix = self.validation_suffix(st, idx, rec_bound);
        let frame = self.validation_frame(st, idx, &caption);
        let refuse_code = |msg: String, code: &str| -> Signal {
            super::validation_text::validation_signal(&engine, st, idx, msg, suffix, code, frame)
        };
        let refuse_entry_parse =
            |msg: String, code: &str| -> Signal {
                let mut entry_frame = frame;
                entry_frame.error_kind = super::validation_text::ValidationErrorKind::Entry(
                    self.entry_validation_facts(st, idx, &ty, rec_bound, allowed.is_some()),
                );
                super::validation_text::validation_signal(&engine, st, idx, msg, suffix, code, entry_frame)
            };
        // The bounds and the length of a Text variable raise a TestValidation error
        // (the file header of corpus:"Probe Page Variable MinMax", corpus:"Probe Page Variable MinMax"/DecimalVariable_OutsideTheBounds_RaisesATestValidationError).
        let refuse_bound = |msg: String| -> Signal { refuse_code(msg, "TestValidation") };
        // A blank value in a control bound to a NotBlank field is refused with a TestValidation error naming the caption
        // (corpus:"LT P119 Fields Tests"/P119_NotBlankPageField; Tests-SCM-Planning
        // ManufacturerCodeCannotBeBlank asserts the code). The text is pinned on a card with a row; on a list or a page
        // without a row it is not.
        // NotBlank on the page control does the same for a table field (P119PageFields.al:205-206, `Note must be filled in`), also
        // on a list, where the text has no Refresh hint (corpus:"LT AP TestPage Tests"/Ap17_NotBlank_List, Ap17_NotBlank_List). On a
        // card without a row the entry is not checked: the row is missing (corpus:"LT AP TestPage Tests"/Ap17_NotBlank_CardOnEmptyTable, Ap17_NotBlank_CardOnEmptyTable).
        let control_not_blank = matches!(
            page_of(&engine, st).controls[idx].prop("notblank"),
            Some(ir::PropVal::Lit(v)) if v.trim().eq_ignore_ascii_case("true")
        );
        // A control bound to a variable names no caption and has no Refresh hint, on a request page (pages/
        // corpus:"LT P119 RepFields Tests"/P119_ReportNotBlank) and on a page without a source table (corpus:"LT AP TestPage Tests"/Ap17_NotBlank_PageWithoutSourceTable,
        // Ap17_NotBlank_PageWithoutSourceTable). On a page with a source table it is not pinned.
        if !rec_bound && control_not_blank && text.is_empty() {
            if !self.is_request_page(st) && self.has_source(st) {
                return unsupported(
                    "SetValue of a blank value on a NotBlank control bound to a variable of a page with a source table (not pinned)",
                );
            }
            return Err(refuse_bound(" must be filled in. Enter a value.".to_string()));
        }
        let field_not_blank = self.control_field(st, idx).is_some_and(|f| {
            f.properties
                .iter()
                .any(|(k, v)| k.eq_ignore_ascii_case("NotBlank") && v.trim().eq_ignore_ascii_case("true"))
        });
        // An Enum field with NotBlank on a list does not check the empty entry for NotBlank: it is refused as the same field
        // without NotBlank refuses it, an entry that is not a member (corpus:"LT BE Enum SetValue Tests"/QZ_NotBlankEnum_SetValueBlank_List
        // QZ_NotBlankEnum_SetValueBlank_List, `Your entry of '' is not an acceptable value for 'KindNB'.`, no Refresh hint).
        let list_enum_field_not_blank =
            rec_bound && !no_row && !control_not_blank && self.is_list(st) && matches!(ty, RtType::Enum(_));
        if rec_bound
            && text.is_empty()
            && (control_not_blank || field_not_blank)
            && !(control_not_blank && no_row)
            && !list_enum_field_not_blank
        {
            if no_row || (self.is_list(st) && !control_not_blank) {
                return unsupported(
                    "SetValue of a blank value on a NotBlank control of a list or of a page without a row (the client's text is not pinned)",
                );
            }
            return Err(refuse_bound(format!("{caption} must be filled in. Enter a value.")));
        }
        // A Numeric page field takes digits only (corpus:"LT P119 PgProps Tests"/P119_PageNumericSetValue:
        // letters are refused with a TestValidation error). Other non-digits are not pinned.
        if matches!(ty, RtType::Text(_) | RtType::Code(_))
            && matches!(page_of(&engine, st).controls[idx].prop("numeric"), Some(ir::PropVal::Lit(v)) if v.trim().eq_ignore_ascii_case("true"))
            && !text.chars().all(|c| c.is_ascii_digit())
        {
            if !text.chars().any(|c| c.is_ascii_alphabetic()) {
                return unsupported(
                    "SetValue on a Numeric field with a character that is neither a digit nor a letter (not pinned)",
                );
            }
            return Err(refuse_bound(format!(
                "Your entry of '{text}' is not an acceptable value for '{caption}'. Only numeric characters are allowed in field."
            )));
        }
        // CharAllowed on a page field or on the table field it shows: a Text or Code entry may hold only the characters from the first to
        // the second of the property's two characters, case sensitive (corpus:"LT AA Field Tests"/AA_CharAllowed_PageField
        // line 67 `az` and `09`, AA_CharAllowed_TableField line 100). The error names the first character outside it. The table field's
        // property restricts the page only: Validate and assignment in code accept anything (same file, `validate-upper`, `assign`).
        // Pinned on a card with a row and a two-character property only.
        if matches!(ty, RtType::Text(_) | RtType::Code(_)) {
            let page_prop = match page_of(&engine, st).controls[idx].prop("charallowed") {
                Some(ir::PropVal::Lit(v)) => Some(unquote(v)),
                _ => None,
            };
            let field_prop = self.control_field(st, idx).and_then(|f| {
                f.properties
                    .iter()
                    .find(|(k, _)| k.eq_ignore_ascii_case("CharAllowed"))
                    .map(|(_, v)| unquote(v))
            });
            // On a list the table field's property is pinned as on a card, with no Refresh hint in the text
            // (corpus:"LT X Table Props Tests"/QZ_CharAllowed_TestPage_List); the page control's property there and
            // a part are not.
            let list_pinned = rec_bound && page_prop.is_none() && st.borrow().host.is_none();
            if let Some(allowed) = page_prop.or(field_prop) {
                // Several pairs are several ranges: a character in any of them is taken, and the error lists the pairs
                // separated by commas (testpage/AhPageTests.al:176 `az,AZ,09`, :808-811 ThreeRanges, :837-838
                // SinglesAndRange `09--__`, :862 UnorderedSingles `zz55aa`, :908 TwoRangesOfLetters). An odd number of
                // characters, or a pair from a higher to a lower character, is not pinned.
                let chars: Vec<char> = allowed.chars().collect();
                let ranges: Vec<(char, char)> =
                    chars.chunks(2).filter(|p| p.len() == 2).map(|p| (p[0], p[1])).collect();
                if chars.is_empty()
                    || chars.len() % 2 != 0
                    || ranges.iter().any(|(a, b)| a > b)
                    || no_row
                    || (self.is_list(st) && !list_pinned)
                {
                    return unsupported(
                        "SetValue on a field with CharAllowed of an odd length or a backward range, on a list or on a page without a row (not pinned)",
                    );
                }
                let takes = |c: char| ranges.iter().any(|(a, b)| (*a..=*b).contains(&c));
                // A Code control upper-cases the entry first: the refused character is named upper-cased
                // (corpus:"LT X Table Props Tests"/CharAllowed_TestPage_AllowedAndDisallowed, `4x6` against `09` names `X`). Where upper-casing changes
                // whether a character is taken (a range of lower-case letters), what BC does is not pinned.
                let checked: String = if matches!(ty, RtType::Code(_)) {
                    if text.chars().any(|c| takes(c) != c.to_uppercase().all(takes)) {
                        return unsupported(
                            "SetValue on a Code field with CharAllowed where upper-casing changes what is allowed (not pinned)",
                        );
                    }
                    text.to_uppercase()
                } else {
                    text.to_string()
                };
                if let Some(bad) = checked.chars().find(|c| !takes(*c)) {
                    let listed: Vec<String> = ranges.iter().map(|(a, b)| format!("{a}{b}")).collect();
                    return Err(refuse_bound(format!(
                        "The character {bad} is not valid in this field. You can specify the following characters: {}.",
                        listed.join(",")
                    )));
                }
            }
        }
        if self.blank_enum_new_line_unchanged(st, blank_list_rows, blank_enum.as_ref(), &current) {
            return Ok(Value::Null);
        }
        let parsed = match blank_enum {
            Some(v) => Ok(v),
            None => {
                al_builtins::pagefmt::parse_control_text(&self.time_entry(st, idx, &ty, &text), &ty, &fmt, &by_text)
            }
        };
        let parsed = match parsed {
            Ok(v) => v,
            Err(al_builtins::pagefmt::ParseError::Invalid) => {
                // A control bound to a writable expression of a page with no source table says it too
                // (corpus:"LT P167 Page Array SetValue"/ArrayElementField_SetValueUnconvertible_IsRefused).
                let no_source_expr = {
                    let engine = self.engine();
                    let ctl = &page_of(&engine, st).controls[idx];
                    matches!(ctl.binding, ir::Binding::Expr(_))
                        && ctl.trigger("__sourceset").is_some()
                        && !self.has_source(st)
                        && !self.is_request_page(st)
                };
                if no_source_expr && !matches!(ty, RtType::Decimal) && !self.refused_entry_text_pinned(st, idx, &ty) {
                    return unsupported(
                        "a refused entry on a control bound to an expression of a page with no source table, of a type other than Decimal (the text is not pinned)",
                    );
                }
                // The message names an entry of up to 19 characters whole (pages/parts/
                // corpus:"LT P106 TestField AsDateTime"/P106_AsDateTime_Card, corpus:"W2 Value Tests"/Duration_MoreOtherSpellings); an Enum entry of 25 keeps its first and last 8 around `...`
                // (testpage/CvEnumCaptionComma.al:151, `Diamond ...th bonus`). Other lengths are not pinned.
                let n = text.chars().count();
                let named: String = if n <= 19 {
                    text.to_string()
                } else if n == 25 && matches!(ty, RtType::Enum(_)) {
                    let chars: Vec<char> = text.chars().collect();
                    format!(
                        "{}...{}",
                        chars[..8].iter().collect::<String>(),
                        chars[n - 8..].iter().collect::<String>()
                    )
                } else {
                    return unsupported(format!(
                        "a refused entry of {n} characters (how the message shortens it is not pinned)"
                    ));
                };
                let mut msg = format!("Your entry of '{named}' is not an acceptable value for '{caption}'.");
                // A Date adds how the client reads one (corpus:"W2 Value Tests"/Date_IsoSpellings and
                // corpus:"W5 WorkDate Tests", BC 27.5 and 29.0); the text holds a CR, a backslash, a CR and
                // a backslash where one would expect line breaks.
                // An Integer variable adds why (corpus:"W2 Assign Tests"/ValueAssign_IntegerControl_TextAndNonNumber).
                // A table field on a card does too (corpus:"LT AH Card Tests"/Close_AfterFailedIntegerConversion, corpus:"LT P82 TestField"/SetValue_Invalid).
                // A table field on a list is not pinned.
                let card_field = rec_bound && !no_row && !self.is_list(st);
                if matches!(ty, RtType::Integer) {
                    if rec_bound && !card_field {
                        return unsupported(
                            "SetValue of a text that is not a number on an Integer field of a list or of a page without a row (the text is not pinned)",
                        );
                    }
                    msg.push_str(&format!(" The value \"{text}\" can't be evaluated into type Integer."));
                }
                // A Decimal says what was wrong (testpage/PnC07TestPage.al:ValueAssign_Number_FromText_And_Decimal, a list;
                // corpus:"LT AH Card Tests"/Close_AfterFailedDecimalConversion and corpus:"LT P82 TestField"/SetValue_Invalid, a card).
                if ((rec_bound && !no_row) || no_source_expr) && matches!(ty, RtType::Decimal) {
                    msg.push_str(&format!(" '{text}' is not a part of a valid decimal expression."));
                }
                // The number conversion of a table field on a card is a TestValidation error (corpus:"LT AH Card Tests"/Close_AfterFailedIntegerConversion, corpus:"LT AH Card Tests"/Close_AfterFailedDecimalConversion).
                if card_field && matches!(ty, RtType::Integer | RtType::Decimal) {
                    return Err(refuse_bound(msg));
                }
                if matches!(ty, RtType::Date) {
                    msg.push_str(&format!(
                        " The format of the Date '{text}' does not match your device's date settings.\\\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format 'yyyy-mm-dd'."
                    ));
                }
                // A DateTime adds that the date is not valid (corpus:"LT P106 TestField AsDateTime":
                // P106_AsDateTime_Card, an ISO text on a table field).
                if matches!(ty, RtType::DateTime) {
                    msg.push_str(" The date is not valid.");
                }
                // A control bound to a variable raises TestValidation (corpus:"W2 Value Tests"/Date_IsoSpellings,
                // Enum_VariableControl_*); one bound to a table field keeps the empty code.
                // An Enum control raises TestValidation on a card with a row too (pages/controls/
                // corpus:"LT P161 Enum Control"/P161_EnumControl_SetValueSpellings_Captionless `spaceOrdinal`).
                // A refused text on an Option control is a TestValidation error on a card with a row: the empty text (testpage/
                // corpus:"LT TAO Tests"/SetValue_BlankOption_AsEmptyText) and `Nope`, `5`, `2`, `Tw` (corpus:"LT N582 Test Page Edges"/N582_SetValue_OptionText_NotAMember).
                let empty_code = rec_bound
                    && !no_row
                    && !matches!(ty, RtType::DateTime | RtType::Enum(_))
                    && !matches!(ty, RtType::Option(_))
                    && !self.is_list(st);
                // A refused number may blank the new-row line (`failed_step_blank.rs`).
                let refused = refuse_entry_parse(msg, if empty_code { "" } else { "TestValidation" });
                self.mark_failed_entry(st, idx, &ty)?;
                return Err(refused);
            }
            Err(al_builtins::pagefmt::ParseError::Unsupported) => {
                return unsupported(format!(
                    "SetValue of a {ty} control: its spelling is not modelled yet",
                    ty = ty.describe()
                ));
            }
        };
        // The entry is read before the row is looked for: a refused entry is a validation error, an acceptable one on
        // a page without a row is TestRowNotFound (pages/controls/W2ValueControls.al:Enum_RecordFieldControl_CaptionAndNames).
        if self.shows_no_row(st, idx) || self.failed_step_refuses_set_value(st, idx) {
            return Err(row_not_found());
        }
        if let Some(msg) = self.overlong_entry(st, idx, &ty, &parsed)? {
            return Err(refuse_bound(msg));
        }
        let parsed = ops::convert(parsed, &ty)?;
        // A value outside the control's ValuesAllowed is a TestValidation error; the entry it names is the text typed, and for an
        // Enum or an Integer handed over the ordinal the control holds (corpus:"LT Y37 VA Tests":
        // 214 `'3'` for Planned over Released, corpus:"LT Y37 VA Tests"/LT_C315_Dialog_GlobalRecordEnumField `'Simulated'`, corpus:"LT Y37 VA Tests"/LT_C315_Dialog_GlobalRecordEnumField an Option variable, corpus:"LT Y37 VA Tests"/LT_C315_RequestPage_EnumVariables request page Enum variables,
        // corpus:"LT Y37 VA Tests"/LT_C315_List_RepeaterRecField a list; a card adds the Refresh hint, corpus:"LT P123 PValuesAllowed Tests"/P123_PageFieldValuesAllowed). The
        // control's OnValidate does not run (corpus:"LT Y37 VA Tests"/LT_C315_Dialog_GlobalRecordEnumField) and Value then shows the held ordinal (corpus:"LT Y37 VA Tests"/LT_C315_Dialog_GlobalRecordEnumField).
        if let Some(allowed) = &allowed {
            let ordinal = match &parsed {
                Value::Enum(_, o) | Value::Option(o, _) => *o,
                _ => return unsupported("SetValue on a control with ValuesAllowed whose value is no Enum or Option"),
            };
            if !allowed.contains(&ordinal) {
                let entry = match (&arg, &current) {
                    (Value::Text(_) | Value::Code(_), _) => text.to_string(),
                    (Value::Enum(..) | Value::Integer(_), Value::Enum(_, held) | Value::Option(held, _)) => {
                        held.to_string()
                    }
                    _ => {
                        return unsupported(format!(
                            "SetValue of {} outside ValuesAllowed (the entry the error names is not pinned)",
                            arg.describe()
                        ));
                    }
                };
                if self.is_list(st) && self.has_source(st) {
                    let key = self.row_key(&self.page_rec(st))?;
                    let earlier = st.borrow().values_allowed_refused_row.clone();
                    if earlier.is_some_and(|(i, k)| i == idx && !Self::same_values(&k, &key)) {
                        return unsupported(
                            "a second refused entry of a list control's ValuesAllowed on another row (what the control then shows is not pinned)",
                        );
                    }
                    st.borrow_mut().values_allowed_refused_row = Some((idx, key));
                }
                return Err(refuse_bound(format!(
                    "Your entry of '{entry}' is not an acceptable value for '{caption}'."
                )));
            }
        }
        // A table field's ValuesAllowed is checked by the client (`table_values_allowed_value`).
        self.table_values_allowed_value(st, idx, &ty, &text, &parsed, rec_bound, &refuse_bound)?;
        // MinValue / MaxValue are enforced on a control write, not on Rec.Validate (corpus
        // corpus:"Test Page Field MinMaxValue"/Seed, corpus:"Test Page Field MinMaxValue"/SetValue_BelowMinDecimal_Refuses, corpus:"Test Page Field MinMaxValue"/SetValue_AboveMaxDecimal_Refuses, corpus:"Test Page Field MinMaxValue"/SetValue_BelowMinInteger_Refuses, corpus:"Test Page Field MinMaxValue"/SetValue_AboveMaxInteger_Refuses, corpus:"Test Page Field MinMaxValue"/SetValue_WithinBounds_Succeeds). A control bound to a variable has
        // its own bounds, with the same texts; a table field's adds the "Select Refresh" suffix
        // (errors/TestPageVariableMinMaxContracts.al:60-130). The value shows as typed for an
        // integer and with two decimals for a decimal (2.60, 0.40; more decimals are not pinned).
        {
            // The page field's own MinValue / MaxValue count on a control bound to a table field too (pages/
            // corpus:"LT P119 PgProps Tests"/P119_PageMinMax); then the value shows as the control shows it.
            let page_bound = |n: &str| match page_of(&engine, st).controls[idx].prop(n) {
                Some(ir::PropVal::Lit(v)) => Some(v.trim().to_string()),
                _ => None,
            };
            // Pinned for a Decimal field only: an Integer field with the same page properties takes 11 above a MaxValue of 10
            // without an error (handlers/TestPageValidationGetError_Tests.al:GetValidationError_IndexPastLast `setValueOutOfRange`).
            let on_the_page = self.control_field(st, idx).is_some()
                && matches!(parsed, Value::Decimal(_))
                && (page_bound("minvalue").is_some() || page_bound("maxvalue").is_some());
            let bound = |n: &str| match (
                on_the_page.then(|| page_bound(n)).flatten(),
                self.control_field(st, idx),
            ) {
                (Some(v), _) => Some(v),
                (None, Some(f)) => f
                    .properties
                    .iter()
                    .find(|(k, _)| k.eq_ignore_ascii_case(n))
                    .map(|(_, v)| v.trim().to_string()),
                (None, None) => page_bound(n),
            };
            let num = match &parsed {
                Value::Integer(i) => Some((rust_decimal::Decimal::from(*i), i.to_string())),
                Value::BigInteger(i) => Some((rust_decimal::Decimal::from(*i), i.to_string())),
                Value::Decimal(d) if d.normalize().scale() <= 2 => Some((*d, format!("{:.2}", d))),
                _ => None,
            };
            let beyond_pinned = matches!(&parsed, Value::Decimal(d) if d.normalize().scale() > 2);
            let min = bound("minvalue");
            let max = bound("maxvalue");
            let breaks = |b: &Option<String>, below: bool| match (b, &parsed) {
                (Some(b), Value::Decimal(_) | Value::Integer(_) | Value::BigInteger(_)) => {
                    b.parse::<rust_decimal::Decimal>().ok().is_some_and(|m| {
                        let v = match &parsed {
                            Value::Integer(i) => rust_decimal::Decimal::from(*i),
                            Value::BigInteger(i) => rust_decimal::Decimal::from(*i),
                            Value::Decimal(d) => *d,
                            _ => return false,
                        };
                        if below { v < m } else { v > m }
                    })
                }
                _ => false,
            };
            let (under, over) = (breaks(&min, true), breaks(&max, false));
            if (under || over) && beyond_pinned {
                return unsupported(
                    "SetValue outside MinValue/MaxValue with more than two decimals (how BC shows the value is not pinned)",
                );
            }
            if let Some((_, shown)) = num {
                let shown = if on_the_page && (under || over) {
                    self.control_text(st, idx, &parsed)?.to_string()
                } else {
                    shown
                };
                if under {
                    let min = min.unwrap_or_default();
                    return Err(refuse_bound(format!(
                        "The value must be greater than or equal to {min}. Value: {shown}."
                    )));
                }
                if over {
                    let max = max.unwrap_or_default();
                    return Err(refuse_bound(format!(
                        "The value must be less than or equal to {max}. Value: {shown}."
                    )));
                }
            }
        }
        // A value equal to the one held still validates: OnValidate runs again (corpus
        // testpage/TestPageRuntimeContracts.al:179-194 TestPage_SetValue_OfTheValueAlreadyHeld_StillRunsOnValidate).
        if let Some(answer) = self.failed_step_part_set_value(st, idx, &parsed) {
            return answer;
        }
        let rec = if rec_bound { Some(self.page_rec(st)) } else { None };
        let before = rec.as_ref().map(|r| r.borrow().fields.clone());
        let was_dirty = st.borrow().dirty;
        // A list opened for view that shows no row before a variable control's OnValidate (`update_on_empty_list_view`).
        let empty_view = !rec_bound && st.borrow().mode == PageMode::View && self.empty_list_view(st)?;
        // CurrPage.SaveRecord() inside the control's OnValidate must see the edit (corpus
        // corpus:"Save Record OnValidate Tests"/SaveRecordInOnValidatePersistsBeforeThePageCloses).
        // A control bound to a page variable does not edit the row: nothing for SaveRecord to write (Planning Worksheet's batch
        // name control calls SaveRecord from OnValidate on a DelayedInsert page; Tests-SCM-Planning
        // OrderTrackingForCalcRegenPlanSalesUsingForecastLFLItem).
        st.borrow_mut().dirty |= rec_bound;
        let from_page_trigger = std::cell::Cell::new(false);
        st.borrow_mut().save_record_called = false;
        let was_validating = std::mem::replace(&mut st.borrow_mut().validating_control, rec_bound);
        let result = (|| -> Result<(), Signal> {
            match ctl.binding.clone() {
                ir::Binding::Field(pos) => {
                    self.ret_used = false;
                    let rec = rec.clone().expect("rec-bound");
                    self.validate_table_field(st, &rec, pos, parsed.clone())?;
                    let before = before.as_deref().expect("rec-bound");
                    self.validate_step_begin(st, pos, before, was_dirty, &ext_after)?;
                }
                // The value is dropped: see `ir::EXT_MIRROR_PROPERTY`.
                ir::Binding::BaseVar(_) if ctl.props.iter().any(|(n, _)| n == ir::EXT_MIRROR_PROPERTY) => {}
                ir::Binding::Var(_) | ir::Binding::BaseVar(_) => {
                    let (slot, owner) = ctl.binding.var_slot(ctl.owner).expect("a variable binding");
                    self.owner_instance(st, owner).borrow_mut().globals[slot] = parsed.clone();
                }
                // A control bound to an expression that is a place (`Totals[1]."Inv. Discount Amount"`) is written through the
                // routine `pages::expand` made; the value is converted to the type the path holds, then the control's OnValidate runs
                // (corpus:"LT P167 Page Array SetValue" ArrayElementField_SetValueNumber_RunsOnValidate,
                // _SetValueText_ConvertsToDecimal, _SetValueUnconvertible_IsRefused).
                ir::Binding::Expr(_) if ctl.trigger("__sourceset").is_some() => {
                    let w = ctl.trigger("__sourceset").expect("checked");
                    let owner = ctl.owner;
                    self.owner_routine_with(st, owner, w, vec![parsed.clone()])?;
                }
                _ => return unsupported("SetValue on a read-only control"),
            }
            // The page's events around the control's own trigger (corpus:"LT P81 Page Validate"); OnBeforeValidate of `modify`
            // blocks runs after the page's OnBeforeValidateEvent (TT_TableOnValidate_Order_WithEvents on writer TT's branch).
            let element = page_of(&self.engine(), st).controls[idx].name.clone();
            if rec_bound {
                self.page_validate_event(st, "onbeforevalidateevent", &element)?;
            }
            for (e, r) in &ext_before {
                self.owner_routine(st, Some(*e), *r)?;
            }
            if let Some(r) = ctl.trigger("onvalidate") {
                if self.has_source(st) {
                    let start = crate::pages::state::ValidateStart::new(&self.page_rec(st));
                    st.borrow_mut().filters_before_validate = Some(start);
                }
                if let Err(e) = self.run_control_onvalidate(st, idx, r) {
                    from_page_trigger.set(true);
                    return Err(e);
                }
            }
            for (e, r) in &ext_after {
                self.owner_routine(st, Some(*e), *r)?;
            }
            if rec_bound {
                self.page_validate_event(st, "onaftervalidateevent", &element)?;
            }
            Ok(())
        })();
        st.borrow_mut().validating_control = was_validating;
        let result = self.validate_step_close(st, result);
        // CurrPage.SaveRecord in the validation left xRec as it was; the row it stored is xRec from here on (the next SetValue's
        // OnValidate sees it: pages/parts/QjPartPropagation.al:735 QJ_SubformSaveRecord_StoredRow and :766 _NewRow
        // `S.V.before(... x=5 ...)`).
        self.after_validate_rows(st);
        match result {
            Ok(discard) => {
                let own_onvalidate = ctl.trigger("onvalidate").is_some();
                self.validated_set_value_done(st, idx, (rec_bound, own_onvalidate, empty_view), discard, start)?;
                Ok(Value::Null)
            }
            Err(Signal::Error(e)) => {
                st.borrow_mut().refresh.cancel();
                st.borrow_mut().dirty = was_dirty;
                // The refused edit does not stay (corpus:"TPB Bool Tests",
                // SetValue_TrueFalseSpelling_IsRefused: the stored value is untouched).
                if let (Some(rec), Some(before)) = (&rec, before) {
                    rec.borrow_mut().fields = before;
                } else if let Some((slot, owner)) = ctl.binding.var_slot(ctl.owner) {
                    let inst = self.owner_instance(st, owner);
                    inst.borrow_mut().globals[slot] = current.clone();
                } else if let (ir::Binding::Expr(_), Some(w)) = (&ctl.binding, ctl.trigger("__sourceset")) {
                    let _ = self.owner_routine_with(st, ctl.owner, w, vec![current.clone()]);
                }
                // An error of the write through an expression source (a text too long for the field) is a TestValidation
                // error, as for a variable (corpus:"LT PnG Temp Control"/SetValueTooLongAndInvalid).
                // The text goes into a TestValidation error or the page's error list.
                // An error with an empty text (`Error('')`) out of a card control's own OnValidate ends the SetValue quietly: the
                // test goes on, the entry does not stay, the last error has the empty text and code NSValidateField:Dialog, and
                // the rows the trigger wrote stay (corpus:"LT QI EE Tests"/QI_EE_EmptyValidate_NoAsserterror
                // QI_EE_EmptyValidate_NoAsserterror). The same on a List and a Worksheet page opened on its own, and on a card part
                // of a card (testpage/Np4EmptyError.al:200 NP4_EE_ControlValidate_List, :224 _Worksheet, :248
                // _PartOfCard: the control shows the old value and the stored row keeps it). The same on a ListPart inside a Card
                // or a Document page (corpus PR 896, corpus:"LT NP4 EE Tests" Y9_EE_ControlValidate_ListPartInCard,
                // Y9_EE_ControlValidate_DocumentLinePart). A list part in another host and another page type with a repeater
                // are not pinned.
                if from_page_trigger.get() && e.message.is_empty() {
                    let own = &engine.object_facts[st.borrow().object as usize].page_type;
                    let host = st.borrow().host.as_ref().map(|(h, _)| h.upgrade());
                    let pinned_list = match host {
                        None => matches!(own, Some(al_ir::PageType::List | al_ir::PageType::Worksheet)),
                        Some(Some(h)) => {
                            matches!(own, Some(al_ir::PageType::Other(o)) if o == "listpart")
                                && matches!(
                                    engine.object_facts[h.borrow().object as usize].page_type,
                                    Some(al_ir::PageType::Card | al_ir::PageType::Document)
                                )
                        }
                        Some(None) => false,
                    };
                    if self.is_list(st) && !pinned_list {
                        return unsupported(
                            "an error with an empty text out of a list control's OnValidate (what the test client does with it is not pinned)",
                        );
                    }
                    return self.end_set_value_quietly(*e);
                }
                // Out of the table's OnValidate (or anything else than the control's own trigger) only an error with a text is
                // pinned (corpus:"LT P81 Page Validate" below); for `Error('')` the corpus pins the card control's trigger alone
                // (corpus:"LT QI EE Tests"/QI_EE_EmptyValidate_NoAsserterror). Corpus issue 712 queues the probe.
                // Out of the table field's OnValidate of a control bound to a field of Rec, on a control without its own OnValidate,
                // it ends the SetValue quietly as well, on a List and a Card, directly and after a Confirm answered No: the test goes
                // on, the last error has the empty text and code NSValidateField:Dialog, the control shows the old value and the
                // stored row keeps it (corpus:"LT QI EE Tests"/QZ_EE_TableValidate_ConfirmNo_List_NoAsserterror, corpus:"LT QI EE Tests"/QZ_EE_TableValidate_ConfirmNo_List_Asserterror _Asserterror,
                // corpus:"LT QI EE Tests"/QZ_EE_TableValidate_Direct_List_NoAsserterror _Direct_List_NoAsserterror, corpus:"LT QI EE Tests"/QZ_EE_TableValidate_Direct_Card_NoAsserterror _Direct_Card_NoAsserterror). The same on a ListPart inside a Card, where a
                // later edit of the control is stored (corpus:"LT Y13 PV Tests"/Y13_PV_TableValidateEmptyError_ListPartInCard, corpus master).
                let page_type = |s: &St| engine.object_facts[s.borrow().object as usize].page_type.clone();
                let host = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade());
                let pinned_shape = match &host {
                    None => matches!(page_type(st), Some(al_ir::PageType::List | al_ir::PageType::Card)),
                    Some(h) => {
                        h.borrow().host.is_none()
                            && matches!(page_type(st), Some(al_ir::PageType::Other(o)) if o == "listpart")
                            && page_type(h) == Some(al_ir::PageType::Card)
                    }
                };
                if e.message.is_empty() && rec_bound && ctl.trigger("onvalidate").is_none() && pinned_shape {
                    return self.end_set_value_quietly(*e);
                }
                // `RequestPage.Activate` in a request page control's OnValidate aborts the page: the error reaches the test as it
                // is, not as a validation error (corpus:"LT P105 RpMem Tests"/P105_RequestPage_Activate).
                if e.code == "ClientPageAbort:FormAbort"
                    && self.is_request_page(st)
                    && e.message.starts_with("Unhandled UI: Page ")
                {
                    return Err(Signal::Error(e));
                }
                if e.message.is_empty() {
                    return unsupported(
                        "an error with an empty text out of a table field's OnValidate during TestPage SetValue (what the test client does with it is not pinned)",
                    );
                }
                al_builtins::native::refuse_unpinned_text(&e, "A page validation error built from an error")?;
                crate::used_try_name::mark_name_use(&e);
                // A control add-in call in a card control's own OnValidate (the add-in is never created in a test session) raises
                // the add-in's error with NSValidationFailed: in front of its code (corpus:"LT AC ControlAddIn"/AC_ControlAddIn_ProcedureCallFromFieldTrigger
                // AC_ControlAddIn_ProcedureCallFromFieldTrigger, BC28PLUS). On another page type, or out of the table's OnValidate,
                // it is not pinned.
                if e.code == crate::control_add_in::NOT_CREATED {
                    if !(from_page_trigger.get() && self.is_card(st)) {
                        return Err(Signal::Error(Box::new(al_builtins::native::unpinned_error())));
                    }
                    let mut e = e;
                    e.code = format!("NSValidationFailed:{}", e.code);
                    return Err(Signal::Error(e));
                }
                if matches!(ctl.binding, ir::Binding::Expr(_)) {
                    return Err(refuse_bound(e.message));
                }
                // An error of a control's own OnValidate on a list is the bare message, with no Refresh hint (misc/lt-probes-needed-3/
                // corpus:"LT PnC TestPage Validation"/GetValidationError_AfterFailedValidation and ValueAssign_ValidationError); on a card it carries it
                // (corpus:"TestPage ErrTeardown Tests", codeunit 60836). Whether the list or something else in that page decides is
                // not probed (docs/probes-needed.md).
                if from_page_trigger.get() && self.is_list(st) {
                    self.note_list_trigger_error(st, idx, &e.message)?;
                    return Err(error_code(
                        format!(
                            "Validation error for Field: {},  Message = '{}'",
                            page_of(&engine, st).controls[idx].name,
                            e.message
                        ),
                        "TestValidation",
                    ));
                }
                // An error of the table's validation (its trigger, the length of the text) carries TestValidation
                // (corpus:"LT P81 Page Validate"/TestPage_SetValue_NegativeQty_TableTriggerRaises,
                // TestPage_SetValue_NameTooLong).
                let refusal = refuse_bound(e.message.clone());
                if matches!(refusal, Signal::Error(_)) {
                    st.borrow_mut().trigger_errors.push((idx, e.message));
                }
                Err(refusal)
            }
            Err(other) => Err(other),
        }
    }

    /// A control's own OnValidate on a list raised `message`: the page notes it as the control's error, and the failed step
    /// may blank the new-row line (`mark_failed_step_blank`).
    fn note_list_trigger_error(&mut self, st: &St, idx: usize, message: &str) -> Result<(), Signal> {
        note_refusal(st, idx, message.to_string())?;
        st.borrow_mut().trigger_errors.push((idx, message.to_string()));
        self.mark_failed_step_blank(st, idx)
    }

    fn entry_validation_facts(
        &self,
        st: &St,
        idx: usize,
        ty: &RtType,
        rec_bound: bool,
        values_allowed: bool,
    ) -> super::validation_text::EntryFacts {
        let kind = match ty {
            RtType::Boolean => super::validation_text::EntryKind::Boolean,
            RtType::Enum(_) => super::validation_text::EntryKind::Enum,
            _ => super::validation_text::EntryKind::Other,
        };
        super::validation_text::EntryFacts {
            parse_failure: true,
            kind,
            table_field: rec_bound && self.control_field(st, idx).is_some(),
            list: self.is_list_page(st),
            values_allowed: if values_allowed {
                super::validation_text::ValuesAllowedFact::Present
            } else {
                super::validation_text::ValuesAllowedFact::Absent
            },
        }
    }

    // ---- controls -----------------------------------------------------------------------

    /// A table-field control on a list (no host) with a row, over a field with NotBlank and without NotBlank on the control
    /// (`control_set_value_now`, `pinned_list_not_blank`).
    fn list_not_blank_control(&self, st: &St, idx: usize, rec_bound: bool) -> bool {
        rec_bound
            && self.has_source(st)
            && self.is_list(st)
            && st.borrow().host.is_none()
            && !self.shows_no_row(st, idx)
            && !matches!(
                page_of(&self.engine(), st).controls[idx].prop("notblank"),
                Some(ir::PropVal::Lit(v)) if v.trim().eq_ignore_ascii_case("true")
            )
            && self
                .control_field(st, idx)
                .is_some_and(|f| super::blank_enum_rows::field_not_blank(&f))
    }

    /// Whether control `idx` is bound to an expression that is no place (no routine writes it), on a Card without a source table
    /// that is no request page, and declares no Editable: the shape QZ_NoSourceTable_SetValue_OnExpressionControls pins
    /// (corpus:"LT P146 Page Expr SetValue"/QZ_NoSourceTable_SetValue_OnExpressionControls, `editable = No|No|No|Yes`).
    pub(super) fn read_only_expression_control(&self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        let ctl = &page_of(&engine, st).controls[idx];
        matches!(ctl.binding, ir::Binding::Expr(_))
            && ctl.trigger("__sourceset").is_none()
            && ctl.prop("editable").is_none()
            && !self.has_source(st)
            && !self.is_request_page(st)
            && st.borrow().host.is_none()
            && matches!(
                engine.object_facts[st.borrow().object as usize].page_type,
                Some(al_ir::PageType::Card)
            )
    }

    /// The built-in Edit or View action switches the open page to `mode`; the parts follow the host (corpus
    /// corpus:"CER Tests": Part_HostOpenEdit_ThenViewAction).
    pub(super) fn switch_mode(&mut self, st: &St, mode: PageMode) -> Result<Value, Signal> {
        st.borrow_mut().switch_mode_to(mode);
        self.set_part_modes(st, mode);
        Ok(Value::Null)
    }

    /// Whether control `idx` sits inside a `cuegroup` with `CuegroupLayout = Wide`.
    pub(super) fn in_wide_cue_group(&self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let mut at = page.controls[idx].parent;
        while let Some(p) = at {
            if page.controls[p].kind == ir::ControlKind::CueGroup {
                return matches!(page.controls[p].prop("cuegrouplayout"), Some(ir::PropVal::Lit(v)) if v.trim().eq_ignore_ascii_case("wide"));
            }
            at = page.controls[p].parent;
        }
        false
    }

    fn guard_blank_part_host_control(&self, c: &ControlRef, m: PageMethod, field_read: bool) -> Result<(), Signal> {
        let st = &c.page;
        // A new host whose part shows rows of the blank key: a read of a host field and OK are pinned (PartLineBeforeHostKey.al:
        // 2116 QH_BlankRows_ReadHostControl, :1939 QH_BlankRows_OkInvoke), and Activate of a host field: of a non-key field it
        // inserts the host as without the rows, and the part then links to the new key; of the key field it does nothing
        // (corpus:"LT Y17 AH Tests"/QH_BlankRows_ActivateHostField, corpus:"LT Y17 AH Tests"/QH_BlankRows_ActivateKeyControl _ActivateKeyControl,
        // corpus:"LT Y17 AH Tests"/QH_BlankRows_ActivateHostField_CardHost _CardHost). Nothing else.
        if st.borrow().new_host_part_rows && st.borrow().host.is_none() {
            let ok = matches!(&c.target, ControlTarget::BuiltIn(n) if n == "OK") && m == PageMethod::Invoke;
            let activate = m == PageMethod::Activate && matches!(c.target, ControlTarget::Control(_));
            let host_field_read = field_read && matches!(c.target, ControlTarget::Control(_));
            let trapped_card_edit = if m == PageMethod::SetValue
                && let ControlTarget::Control(index) = c.target
            {
                self.trapped_card_blank_part_set_value(st, index)?
            } else {
                false
            };
            // A second edit may move focus and save the measured two-part draft. The single-part shape is read/Close only.
            let guarded_edit = st.borrow().trapped_blank_part_edit;
            if !host_field_read && !trapped_card_edit && (guarded_edit || (!ok && !activate)) {
                return blank_part_host_refusal(m);
            }
        }
        Ok(())
    }

    /// `TestField.Editable()`: a field of a part also answers what the FactBoxes area (`factbox_part_editable`), a host
    /// Card that says `Editable = false` (`read_only_host_part`) and its part control (`part_field_gate`) say; else the
    /// control's own answer.
    fn test_control_editable(&mut self, st: &St, idx: usize) -> Result<Value, Signal> {
        Ok(Value::Boolean(match self.part_field_editable(st, idx)? {
            Some(b) => b,
            None if self.read_only_expression_control(st, idx) => false,
            None => self.control_editable(st, idx)?,
        }))
    }

    fn assign_control_value(&mut self, st: &St, idx: usize, args: &mut [Value]) -> Result<Value, Signal> {
        self.refresh_host_before_set_value(st, idx, PageMethod::Value)?;
        let before = self.has_source(st).then(|| self.page_rec(st).borrow().fields.clone());
        let r = self.control_set_value(st, idx, args)?;
        self.resync_parts_linked_by(st, idx, before.as_deref())?;
        self.refresh_host_after_part_edit(st)?;
        Ok(r)
    }

    pub(super) fn test_control_op(
        &mut self,
        method: PageOp,
        c: &ControlRef,
        args: &mut [Value],
    ) -> Result<Value, Signal> {
        self.require_open(&c.page)?;
        if c.page.borrow().link_validate_failed {
            // corpus:"LT QJ Part Propagation Tests"/QT_ValPartSplit_Empty_Last_KeyValidateErrors `type|text = The row does not exist on the
            // TestPage.`, `type|code = TestRowNotFound`, nothing logged or stored; corpus:"LT QJ Part Propagation Tests"/QT_ValPartPlain_Empty_Last_KeyValidateErrors QT_ValPartPlain_.
            if method.method() == PageMethod::SetValue {
                return Err(row_not_found());
            }
            return unsupported(format!(
                "TestField.{} on a part whose link value failed its validation as the host opened (not pinned)",
                method.method()
            ));
        }
        self.refuse_unpinned_control_state(c, method, !args.is_empty())?;
        let st = &c.page;
        let m = method.method();
        let field_read = m == PageMethod::Value && args.is_empty();
        self.first_part_access(st, m, Some(&c.target), field_read, args)?;
        self.guard_blank_part_host_control(c, m, field_read)?;
        // After a GoToKey that moved a list without OnAfterGetCurrRecord a Value read and SetValue read nothing, and the action
        // after them reads the row twice (pages/list-order/QgGoToKeyNextCall.al:223 Plain_GoToKey_ThenValueRead `no_log`,
        // `qty_log` empty; :236 Plain_GoToKey_ThenSetValue_ThenAction `setvalue_log` empty; :317 _ThenValueRead_ThenAction; the Nav_
        // tests). The other field reads (properties, `As*`) read nothing more either (not pinned; kept for baseline cases 78862
        // Paging_GoToKey_Nav and 68164 TestPage_Control_Texts_GuidDurationAndBlankNumbers), and an action after them is refused
        // (`actions.rs`). Any other control call is refused.
        if m != PageMethod::Invoke && st.borrow().after_goto.active() {
            // AsBoolean and AsInteger of a field, Visible, Editable and Caption of a field and Enabled of an action read
            // nothing either, and the action after them reads the row twice as after a Value read (pages/lt-wd/
            // corpus:"LT WD GoToKey Typed Reads", corpus branch al-runtime-rs-staging-1030c, al-runner issue 6304). Pinned on a
            // page that is not a lookup; OK of a lookup after them is not pinned, so there they still mark the doubt.
            let kind = match &c.target {
                ControlTarget::Control(i) => Some(page_of(&self.engine(), st).controls[*i].kind.clone()),
                _ => None,
            };
            let pinned_read = match kind {
                Some(ir::ControlKind::Field) => matches!(
                    m,
                    PageMethod::AsBoolean
                        | PageMethod::AsInteger
                        | PageMethod::Visible
                        | PageMethod::Editable
                        | PageMethod::Caption
                ),
                Some(ir::ControlKind::Action) => m == PageMethod::Enabled,
                _ => false,
            };
            match m {
                PageMethod::Value => {}
                _ if pinned_read && !st.borrow().lookup => {}
                PageMethod::SetValue => st.borrow_mut().after_goto.set_value_between(),
                PageMethod::AsBoolean
                | PageMethod::AsDate
                | PageMethod::AsDateTime
                | PageMethod::AsDecimal
                | PageMethod::AsInteger
                | PageMethod::AsTime
                | PageMethod::ShowMandatory
                | PageMethod::Visible
                | PageMethod::Editable
                | PageMethod::Enabled
                | PageMethod::Caption => st.borrow_mut().after_goto.unpinned_call_between(),
                _ => {
                    return unsupported(format!(
                        "TestField.{m} right after a GoToKey moved a list without OnAfterGetCurrRecord (whether the row is read again is not pinned)"
                    ));
                }
            }
        }
        // Only a field read may come between the refresh that settled a list and a First that reads nothing (AiListOrderTests.al:
        // 163-166, :336-338).
        if !matches!(
            m,
            PageMethod::Value
                | PageMethod::AsBoolean
                | PageMethod::AsDate
                | PageMethod::AsDateTime
                | PageMethod::AsDecimal
                | PageMethod::AsInteger
                | PageMethod::AsTime
        ) {
            st.borrow_mut().settled_first_row = false;
        }
        // A card whose OnNewRecord inserted its new row: reading a control and writing a field outside the key are pinned
        // (corpus:"LT CF Page Leads"/TryCloseNewCard, corpus:"LT CF Page Leads"/Card_OnNewRecordInserts_OpenNewSetClose, corpus:"LT CF Page Leads"/List_FlowFilterColumn_PageAndExtension Card_OnNewRecordInserts_OpenNewSetClose); the rest is refused.
        if st.borrow().new_row_inserted_by_trigger {
            let pinned = match (&c.target, m) {
                (ControlTarget::Control(_), PageMethod::Value) => true,
                (ControlTarget::Control(i), PageMethod::SetValue) => self.control_outside_key(st, *i),
                _ => false,
            };
            if !pinned {
                return unsupported(format!(
                    "TestField.{m} on a card whose OnNewRecord inserted the new row itself (not pinned)"
                ));
            }
        }
        let idx = match &c.target {
            ControlTarget::Control(i) => *i,
            ControlTarget::BuiltIn(name) if matches!(name.as_str(), "Edit" | "View") => {
                return self.builtin_mode_action(st, name, m);
            }
            ControlTarget::Filter => {
                return self.test_filter_op(m, st, args);
            }
            ControlTarget::BuiltIn(name) if m == PageMethod::Invoke => {
                // OK of a lookup-mode page after a GoToKey that moved it (a list without OnAfterGetCurrRecord) reads the row once,
                // also after a Value read between them (corpus:"LT QG GoToKey Next Call"/Plain_LookupHandler_GoToKey_ThenOK
                // Plain_LookupHandler_GoToKey_ThenOK `H:goto;R:R1003;H:ok`, corpus:"LT QG GoToKey Next Call"/Plain_LookupHandler_GoToKey_ValueRead_ThenOK, corpus:"LT QG GoToKey Next Call"/Nav_LookupHandler_GoToKey_ThenOK).
                // Other built-in actions after it are not pinned.
                let taken = st.borrow_mut().after_goto.take();
                if let Some(left) = taken {
                    let doubt = left.doubt();
                    if name != "OK" || !st.borrow().lookup || doubt {
                        return unsupported(format!(
                            "TestAction {name} after a GoToKey moved a list without OnAfterGetCurrRecord (whether the row is read again is not pinned)"
                        ));
                    }
                    let rec = self.page_rec(st);
                    if self.stored_row(&rec)?.is_some() {
                        self.populate_current(st)?;
                    }
                }
                // OK and Yes confirm, Cancel and No cancel; a refused save keeps the page open
                // (corpus:"TPC Closing Action Tests").
                if name == "Cancel" {
                    self.cancel_reads(st)?;
                }
                // Yes on a ConfirmationDialog whose control still holds a refused entry closes it as Cancel; the values it took stay
                // (corpus:"LT Y37 VA Tests"/DialogHandler, corpus:"LT Y37 VA Tests"/LT_C315_Dialog_GlobalRecordEnumField; without a refused entry Yes reports Yes,
                // corpus:"LT PnG Action Ordinals"/ModalResultsOfAConfirmationDialog). With an OnQueryClosePage what it sees is not pinned.
                let dialog =
                    self.engine().object_facts[st.borrow().object as usize].page_type_lower() == "confirmationdialog";
                if name == "Yes" && dialog && !st.borrow().errors.is_empty() {
                    if self.declares(st, "onqueryclosepage") {
                        return unsupported(
                            "Yes on a ConfirmationDialog with OnQueryClosePage that holds a refused entry (not pinned)",
                        );
                    }
                    return self.close_with(st, "Cancel", true, true);
                }
                return self.close_with(st, name, true, true);
            }
            // The built-in OK and Cancel are visible (corpus:"PA Report Contracts"/RequestPage_InvokeActionNotFound).
            ControlTarget::BuiltIn(name) if m == PageMethod::Visible => return self.builtin_visible(st, name),
            _ => return unsupported(format!("{method} on a built-in control")),
        };
        // The data items and actions of a report's request page.
        if self.is_request_page(st) {
            let kind = page_of(&self.engine(), st).controls[idx].kind.clone();
            match kind {
                ir::ControlKind::DataItem => return self.request_item_op(method, st, idx, args),
                // Visible and Enabled do not find the action either, whatever its own Visible and Enabled say
                // (corpus:"W3 Action Probe"/Actions_InvokeVisibleEnabled_AndTheRunAfterwards); the other members of an action are not pinned.
                ir::ControlKind::Action
                    if matches!(m, PageMethod::Invoke | PageMethod::Visible | PageMethod::Enabled) =>
                {
                    return self.request_action_not_found(st, idx);
                }
                ir::ControlKind::Action => {
                    return unsupported(format!("TestAction.{m} on an action of a request page (not pinned)"));
                }
                _ => {}
            }
        }
        // The compiler emits no call for a `Value()` whose result is thrown away: nothing is
        // evaluated, on a control that is on the page or not (corpus
        // corpus:"PDV Discarded Value Tests": RemovedControl_DiscardedValueCall_RaisesNothing,
        // FoundControl_DiscardedValueCall_RaisesNothing).
        if m == PageMethod::Value && args.is_empty() && !self.ret_used {
            return Ok(Value::Null);
        }
        // A control whose Visible is the literal false, or that sits in a group whose Visible is,
        // is not on the runtime page at all (corpus testpage/TestPageFieldVisibleGroup_Tests.al:1-30).
        // Neither is one that application areas removed.
        self.access_by_permission_check(st, idx, m)?;
        // From BC 28 a page extension's control whose source is a bare quoted name of a table extension's field is not found
        // by a TestPage read of its Value (corpus:"LT WD Bare Quoted Field"/WD_BareNameExt_ValueReadError, `The field
        // with ID = n is not found on the page.`, TestFieldNotFound). Its other methods are not pinned (Editable() raises the
        // same error on real BC, the file's header; not asserted).
        let bare_ext = self.has(al_version::Gate::ExtControlBareQuotedSourceNotFoundFrom28)
            && page_of(&self.engine(), st).controls[idx].bare_quoted_ext_source;
        if bare_ext && !(m == PageMethod::Value && args.is_empty()) {
            return unsupported(format!(
                "TestPage.{}() of a page extension control whose source is a bare quoted name of a table extension field (not pinned)",
                m.name()
            ));
        }
        if bare_ext
            || self.control_eliminated(st, idx)
            || self.off_page(st, idx)
            || self.action_without_behaviour(st, idx)
            || self.no_source_dialog_action_absent(st, idx)
        {
            let engine = self.engine();
            let ctl = &page_of(&engine, st).controls[idx];
            let what = match ctl.kind {
                ir::ControlKind::Action | ir::ControlKind::SystemAction => "action",
                _ => "field",
            };
            // The id in the text is generated from the declaring object and the control name
            // (see `control_id`); it matches the ids the corpus pins for Base Application controls
            // (corpus:"PAA Precompiled Area Tests"/PrecompiledExtControl_OwnAreaNotEnabled_IsNotFound, corpus:"PAA Precompiled Area Tests"/PrecompiledPageControl_PageAreaNotEnabled_IsNotFound, corpus:"PAA Precompiled Area Tests"/PrecompiledPageControl_NoAreaAnywhere_IsNotFoundWhenAreasAreSet)
            // and for a part (corpus:"Test TestPart"/TestPart_Visible_AnswersTrueForAReachablePart). The code of a field is pinned by
            // corpus:"Probe TestPage Contracts"/TestPage_FieldNotOnThePage_FullTextShapeAndCode; that of an action is TestActionNotFound
            // (corpus:"Probe Page Label Control"/ActionWithoutAnOnActionTrigger_IsNotOnTheTestPage).
            let ctl_name = ctl.name.clone();
            let owner = ctl.owner;
            let object = st.borrow().object as usize;
            let declaring = self.object_id_of(owner.unwrap_or(object) as u32)?;
            let id = control_id(declaring, &ctl_name);
            return Err(match what {
                "action" => error_code(
                    format!("The action with ID = {id} is not found on the page."),
                    "TestActionNotFound",
                ),
                _ => error_code(
                    format!("The field with ID = {id} is not found on the page."),
                    "TestFieldNotFound",
                ),
            });
        }
        // Only Invoke of an actionref is pinned: it runs the action it stands for. A found actionref
        // reads Visible true when neither it nor its target states a Visible (corpus
        // pages/application-area/TestPageApplicationAreaExtensionActionPartRemoval.al:
        // ExtActionRef_TargetEnabled_IsFound, ExtActionRef_TargetNotEnabled_IsNotFound).
        if m != PageMethod::Invoke {
            let engine = self.engine();
            let page = page_of(&engine, st);
            let ctl = &page.controls[idx];
            if let Some(action_ref) = &ctl.action_ref {
                let target_plain = match action_ref {
                    ir::ActionRef::Target(t) => page.controls[*t].prop("visible").is_none(),
                    ir::ActionRef::Unresolved(_) => false,
                };
                if m == PageMethod::Visible && target_plain && ctl.prop("visible").is_none() {
                    return Ok(Value::Boolean(true));
                }
                // corpus:"Probe RunObject Contracts"/RunObject_Actionref_InvokeRunsTheAction_VisibleAndEnabledAnswerYes: Visible and Enabled of an actionref answer Yes.
                let target_enabled_plain = match action_ref {
                    ir::ActionRef::Target(t) => page.controls[*t].prop("enabled").is_none(),
                    ir::ActionRef::Unresolved(_) => false,
                };
                if m == PageMethod::Enabled && target_enabled_plain && ctl.prop("enabled").is_none() {
                    return Ok(Value::Boolean(true));
                }
                return unsupported(format!("TestAction.{m} of an actionref"));
            }
        }
        match m {
            // `Ctl.Value := x` is the setter form of the property, and does what SetValue does
            // (corpus:"Probe Test Page Forms"/Value_AssignOnEditableField_VersusSetValue: OnValidate runs with the assigned text).
            PageMethod::Value if !args.is_empty() && self.in_cue_group(st, idx) => Ok(Value::Null),
            PageMethod::Value if !args.is_empty() => self.assign_control_value(st, idx, args),
            PageMethod::Value => {
                if self.value_reads_blank(st, idx) || self.reads_blank_without_row(st, idx) {
                    return Ok(Value::Text(String::new().into()));
                }
                let v = self.control_value_read(st, idx, ControlRead::Value)?;
                // A field control in a cuegroup (`cue_value.rs`).
                if let Some(shown) = self.cue_value_shown(st, idx, &v)? {
                    return Ok(shown);
                }
                // An Enum control that refused an entry shows the ordinal, not the caption (corpus:"W2 Value Tests":
                // Enum_VariableControl_*, `value` 0 after a refused `Alpha`, BC 27.5 and 29.0).
                // An Option control does the same after the empty text was refused (testpage/
                // corpus:"LT TAO Tests"/SetValue_BlankOption_AsEmptyText, `afterEmpty` [1]); other refused option texts are not pinned.
                if let Value::Enum(_, ordinal) | Value::Option(ordinal, _) = &v {
                    if st.borrow().errors.iter().any(|(i, _)| *i == idx) {
                        let refused_at = st.borrow().values_allowed_refused_row.clone();
                        if let Some((_, key)) = refused_at.filter(|(i, _)| *i == idx) {
                            if !Self::same_values(&self.row_key(&self.page_rec(st))?, &key) {
                                return unsupported(
                                    "Value of a list control on another row than the one its ValuesAllowed refused an entry on (not pinned)",
                                );
                            }
                        }
                        return Ok(Value::Text(ordinal.to_string().into()));
                    }
                    // A value outside the control's (or the table field's) ValuesAllowed (`outside_values_allowed_shown`).
                    if let Some(shown) = self.outside_values_allowed_shown(st, idx, &v)? {
                        return Ok(shown);
                    }
                }
                let text = self.field_value_text(st, idx, &v)?;
                Ok(Value::Text(text.into()))
            }
            PageMethod::AsInteger => self.control_as(st, idx, &RtType::Integer),
            PageMethod::AsDecimal => self.control_as(st, idx, &RtType::Decimal),
            PageMethod::AsBoolean => self.control_as(st, idx, &RtType::Boolean),
            PageMethod::AsDate => self.control_as(st, idx, &RtType::Date),
            PageMethod::AsTime => self.control_as(st, idx, &RtType::Time),
            PageMethod::AsDateTime => self.control_as(st, idx, &RtType::DateTime),
            PageMethod::AssertEquals => self.control_assert_equals(st, idx, args),
            PageMethod::Caption => Ok(Value::Text(self.control_caption(st, idx)?.into())),
            PageMethod::OptionCount | PageMethod::GetOption => {
                // ValuesAllowed on an Enum control, or on the table field it shows, leaves only the allowed values as options, in
                // the enum's order (corpus:"LT Y13 PG Tests"/Options, corpus:"LT Y13 PG Tests"/TableOptions, corpus:"LT Y13 PG Tests"/Y13_PG_OptionCount_ValuesAllowed, corpus master: `Open, Released` on the control
                // and `Open, Closed` on the field, 2 options each). On an Option control, and with the property on both, it is
                // not pinned.
                let control_allowed = match page_of(&self.engine(), st).controls[idx].prop("valuesallowed") {
                    None => None,
                    Some(ir::PropVal::Lit(v)) => Some(v.clone()),
                    Some(_) => {
                        return unsupported(format!(
                            "TestField.{m} on a control with a computed ValuesAllowed (not pinned)"
                        ));
                    }
                };
                let field_allowed = self.control_field(st, idx).and_then(|f| {
                    f.properties
                        .iter()
                        .find(|(k, _)| k.eq_ignore_ascii_case("ValuesAllowed"))
                        .map(|(_, v)| v.clone())
                });
                let allowed = match (control_allowed, field_allowed) {
                    (Some(_), Some(_)) => {
                        return unsupported(format!(
                            "TestField.{m} on a control with ValuesAllowed over a field with ValuesAllowed (not pinned)"
                        ));
                    }
                    (a, b) => a.or(b),
                };
                let current = self.control_value(st, idx)?;
                let engine = self.engine();
                let members: Vec<i32> = match self.control_type(st, idx, &current) {
                    Some(RtType::Option(_)) if allowed.is_some() => {
                        return unsupported(format!(
                            "TestField.{m} on an Option control with ValuesAllowed: whether only the allowed values are options is not pinned"
                        ));
                    }
                    Some(RtType::Option(names)) => (0..names.len() as i32).collect(),
                    Some(RtType::Enum(id)) => {
                        self.note_enum(id);
                        if self.enum_option_list(st, idx, id)?.is_some() {
                            return unsupported(format!(
                                "TestField.{m} on an Enum control with an OptionCaption or a caption with a comma (not pinned)"
                            ));
                        }
                        let values = &engine.program.objects[id as usize].enum_values;
                        match &allowed {
                            None => self.enum_options(id, args.first()),
                            Some(list) => match allowed_enum_values(list, values) {
                                Some(v) => v,
                                None => {
                                    return unsupported(format!(
                                        "TestField.{m} on an Enum control with ValuesAllowed = {} (only names of the enum in its order are pinned)",
                                        list.trim()
                                    ));
                                }
                            },
                        }
                    }
                    _ => return unsupported(format!("TestField.{m} on a control that is not an option")),
                };
                if m == PageMethod::OptionCount {
                    return Ok(Value::Integer(members.len() as i32));
                }
                let i = match args.first() {
                    Some(Value::Integer(i)) => *i,
                    _ => return unsupported("GetOption without an index"),
                };
                let Some(ordinal) = i
                    .checked_sub(1)
                    .and_then(|n| usize::try_from(n).ok())
                    .and_then(|n| members.get(n))
                else {
                    return unsupported(format!("GetOption({i}) outside the options (error text not pinned)"));
                };
                let v = match self.control_type(st, idx, &current) {
                    Some(RtType::Option(names)) => Value::Option(*ordinal, names.clone()),
                    Some(RtType::Enum(id)) => Value::Enum(id, *ordinal),
                    _ => unreachable!(),
                };
                Ok(Value::Text(self.control_text(st, idx, &v)?.into()))
            }
            // The properties as written; a computed one is not read (docs only).
            PageMethod::HideValue | PageMethod::ShowMandatory => {
                let name = if m == PageMethod::HideValue {
                    "hidevalue"
                } else {
                    "showmandatory"
                };
                let engine = self.engine();
                match page_of(&engine, st).controls[idx].prop(name) {
                    // ShowMandatory is true when the page says nothing (corpus:"PA Page Handler Contracts":
                    // TestPage_Members_ShowMandatoryHideValue_Defaults); HideValue is false.
                    // A label shows no mandatory mark (corpus:"LT PnG Control Kinds"/LabelValueAndCaption `label-mandatory = No`).
                    None if matches!(page_of(&engine, st).controls[idx].binding, ir::Binding::Caption) => {
                        Ok(Value::Boolean(false))
                    }
                    // ShowMandatory without the property is Yes when another control of the page shows the same table field with
                    // ShowMandatory = true, else No (corpus:"LT PnG Find Field"/HideValueAndShowMandatoryLiterals:
                    // `PlainGrpCtl` Yes next to `MandatoryCtl` on the same field, `NameCtl` No; corpus:"LT P82 TestField":
                    // Properties_DynamicVisible_And_ShowMandatory `no-showmandatory` No; corpus:"PA Page Handler Contracts":
                    // TestPage_Members_ShowMandatoryHideValue_Defaults `name_showmandatory` Yes next to `ShowMandatoryField`). For
                    // a control bound to something else than a table field the answer is not pinned.
                    None if m == PageMethod::ShowMandatory => {
                        let page = page_of(&engine, st);
                        match &page.controls[idx].binding {
                            ir::Binding::Field(pos) => {
                                let mut any = false;
                                for c in page
                                    .controls
                                    .iter()
                                    .filter(|c| matches!(&c.binding, ir::Binding::Field(p) if p == pos))
                                {
                                    match c.prop("showmandatory") {
                                        None => {}
                                        Some(ir::PropVal::Lit(l)) => any |= lit_bool("showmandatory", l)?,
                                        Some(_) => {
                                            return unsupported(
                                                "ShowMandatory of a control next to a computed ShowMandatory on the same field",
                                            );
                                        }
                                    }
                                }
                                Ok(Value::Boolean(any))
                            }
                            _ => unsupported(
                                "ShowMandatory of a control that is no table field, without the property (not pinned)",
                            ),
                        }
                    }
                    None => Ok(Value::Boolean(false)),
                    Some(ir::PropVal::Lit(l)) => Ok(Value::Boolean(lit_bool(name, l)?)),
                    Some(_) => unsupported(format!("TestField.{m} of a computed property")),
                }
            }
            PageMethod::Editable => self.test_control_editable(st, idx),
            PageMethod::Enabled => self.test_control_enabled(st, idx),
            // A control of a part also answers what its part control says (see `part_visible_gate`).
            PageMethod::Visible => Ok(Value::Boolean(self.control_visible_in_part(st, idx)?)),
            PageMethod::Invoke => self.action_invoke(st, idx),
            PageMethod::DrillDown | PageMethod::AssistEdit | PageMethod::Lookup => self.navigate_settled(st, idx, m),
            // SetValue on a field of a cuegroup does nothing and raises nothing
            // (corpus:"Probe Cue Fixed Grid"/CueGroup_SetValue_IsSilentlyIgnored).
            PageMethod::SetValue if self.in_cue_group(st, idx) => Ok(Value::Null),
            // A control bound to an expression that is no place, on a card without a source table, is not editable, and SetValue
            // on it raises nothing and leaves the value as it was (corpus:"LT P146 Page Expr SetValue"/QZ_NoSourceTable_SetValue_OnExpressionControls
            // QZ_NoSourceTable_SetValue_OnExpressionControls: GetTotal(), ValA + ValB, UpperCase(PlainText)).
            PageMethod::SetValue if self.read_only_expression_control(st, idx) => Ok(Value::Null),
            PageMethod::SetValue => {
                let before = self.has_source(st).then(|| self.page_rec(st).borrow().fields.clone());
                let r = self.set_value_reading_held_row(st, idx, args)?;
                self.trapped_card_blank_part_validated(st, idx, before.as_deref())?;
                self.resync_parts_after_set_value(st, idx, before.as_deref())?;
                self.refresh_host_after_part_edit(st)?;
                Ok(r)
            }
            PageMethod::Activate => {
                let (activated, origin) = self.traced(st, |s| s.activate(st, idx, false));
                if let (Err(Signal::Error(_)), Some("oninsertrecord")) = (&activated, origin.as_deref()) {
                    return unsupported("an error in OnInsertRecord on Activate() (only SetValue is pinned)");
                }
                activated?;
                // The host is stored: its part shows the rows of the new key (Y17ActivateNewHost.al:382 `LP.OnAfterGetCurrRecord:AUTO1|0`
                // x3, then :408 part First `No`, :442 SetValue and OK as on any stored host).
                if st.borrow().new_host_part_rows && !st.borrow().draft {
                    st.borrow_mut().new_host_part_rows = false;
                }
                Ok(Value::Null)
            }
            PageMethod::ValidationErrorCount => {
                let n = st.borrow().errors.iter().filter(|(i, _)| *i == idx).count();
                Ok(Value::Integer(n as i32))
            }
            PageMethod::GetValidationError => {
                let i = match args.first() {
                    Some(Value::Integer(i)) => *i,
                    // Without an index while the control has a validation error, real BC ends the session with an
                    // uncatchable ArgumentOutOfRangeException (Windows check of the corpus, runs 39162782959 and
                    // 39162785239); the runtime has no such error to raise. Without an error the answer is not pinned.
                    None if st.borrow().errors.iter().any(|(c, _)| *c == idx) => {
                        return unsupported(
                            "TestField.GetValidationError() without an index while the control has a validation error (real BC crashes with an uncatchable ArgumentOutOfRangeException)",
                        );
                    }
                    None => {
                        return unsupported(
                            "TestField.GetValidationError() without an index on a control with no validation error (not pinned)",
                        );
                    }
                    _ => return unsupported("GetValidationError with a non-integer index"),
                };
                let s = st.borrow();
                let mine: Vec<&String> = s.errors.iter().filter(|(c, _)| *c == idx).map(|(_, t)| t).collect();
                // An index past the control's ledger escapes AL as an untrappable CLR exception
                // (corpus the file header of corpus:"TestPage ValidationError Tests"), so it is not modelled.
                match usize::try_from(i - 1).ok().and_then(|n| mine.get(n)) {
                    Some(t) => Ok(Value::Text((*t).clone().into())),
                    None => unsupported("GetValidationError past the ledger"),
                }
            }
            other => unsupported(format!("TestField.{other}")),
        }
    }
}

/// Records a refused entry of control `idx` in the page's ledger. A second refusal on the control replaces its first
/// (corpus:"LT AH Card Tests"/GVE_TwoOnOne_page_count, corpus:"LT AH Card Tests"/GVE_TwoOnOne_page_no_index, corpus:"LT AH Card Tests"/GVE_TwoOnOne_page_1, corpus:"LT AH Card Tests"/GVE_TwoOnOne_page_2, corpus:"LT AH Card Tests"/GVE_TwoOnOne_qty_count, corpus:"LT AH Card Tests"/GVE_TwoOnOne_qty_1, GVE_TwoOnOne_*: two refusals on QtyCtl count once and the later text stays,
/// and corpus:"LT P105 RpValid Tests"/P105_ValidationError_TwiceThenValid). Where another control's refusal came in between,
/// the order the client then keeps is not pinned: refused.
/// The ordinals a list such as `ValuesAllowed = 0, None, Partial` names: each entry a value name (ignoring case and double
/// quotes) or the ordinal of a value, in any order (corpus:report:"LT Y37 VA Report"). `None` when an
/// entry names no value.
pub(super) fn allowed_ordinals(list: &str, values: &[(i32, String)]) -> Option<Vec<i32>> {
    list.split(',')
        .map(|e| {
            let e = e.trim();
            let name = e.trim_matches('"');
            values
                .iter()
                .find(|(_, n)| n.eq_ignore_ascii_case(name))
                .or_else(|| e.parse::<i32>().ok().and_then(|o| values.iter().find(|(v, _)| *v == o)))
                .map(|(v, _)| *v)
        })
        .collect()
}

/// The ordinals of `ValuesAllowed = Open, Released` of an Enum with `values` (ordinal, name): the names match the enum's values,
/// ignoring case and double quotes, in the enum's order. `None` for any other list (an ordinal, an unknown name, another order).
fn allowed_enum_values(list: &str, values: &[(i32, String)]) -> Option<Vec<i32>> {
    let mut out = Vec::new();
    let mut from = 0;
    for name in list.split(',') {
        let name = name.trim().trim_matches('"');
        let at = values[from..].iter().position(|(_, n)| n.eq_ignore_ascii_case(name))? + from;
        out.push(values[at].0);
        from = at + 1;
    }
    Some(out)
}

/// The values of a property such as `ValuesAllowed = '', 'A', 'N'`, unquoted; `None` when one is not a quoted text.
pub(super) fn quoted_list(raw: &str) -> Option<Vec<String>> {
    let mut out = Vec::new();
    let mut chars = raw.trim().chars().peekable();
    loop {
        while chars.peek().is_some_and(|c| c.is_whitespace()) {
            chars.next();
        }
        if chars.next()? != '\'' {
            return None;
        }
        let mut v = String::new();
        loop {
            match chars.next()? {
                '\'' if chars.peek() == Some(&'\'') => {
                    chars.next();
                    v.push('\'');
                }
                '\'' => break,
                c => v.push(c),
            }
        }
        out.push(v);
        while chars.peek().is_some_and(|c| c.is_whitespace()) {
            chars.next();
        }
        match chars.next() {
            None => return Some(out),
            Some(',') => {}
            Some(_) => return None,
        }
    }
}

/// A SetValue that goes through clears the control's refused entries (testpage/F3ValidationAddinFilter.al:
/// GetValidationError_ErrorThenCorrected, line 272: the page answers an empty text afterwards).
fn clear_refused_entries(st: &St, idx: usize) {
    let mut s = st.borrow_mut();
    s.errors.retain(|(i, _)| *i != idx);
    s.trigger_errors.retain(|(i, _)| *i != idx);
    if s.values_allowed_refused_row.as_ref().is_some_and(|(i, _)| *i == idx) {
        s.values_allowed_refused_row = None;
    }
}

pub(super) fn note_refusal(st: &St, idx: usize, text: String) -> Result<(), Signal> {
    let mut s = st.borrow_mut();
    match s.errors.iter().position(|(i, _)| *i == idx) {
        None => s.errors.push((idx, text)),
        Some(at) if at + 1 == s.errors.len() && s.errors.iter().filter(|(i, _)| *i == idx).count() == 1 => {
            s.errors[at].1 = text;
            s.trigger_errors.retain(|(i, _)| *i != idx);
        }
        Some(_) => {
            return Err(Signal::Unsupported(
                "a second refusal on a control after another control's refusal (the order of the errors is not pinned)"
                    .into(),
            ));
        }
    }
    Ok(())
}

impl Session {
    /// Whether the `modify` triggers `before` (OnBeforeValidate) and `after` (OnAfterValidate) of a control bound to a variable
    /// on the TestPage `st` are a shape nothing pins: OnBeforeValidate outside the request page
    /// `ir::Report::request_page_ext_triggers` marks (its trigger order is assumption `ext-request-trigger-order`, marked when
    /// the page opens), and OnAfterValidate outside a request page (al-runner issue 6651; corpus branch
    /// al-runtime-rs-staging-y64 85d86e7b, reports/extensions/Y64LocalProcNames.al:445 `ext rp MyProc<-ext aftervalidate`
    /// after `base MyProc<-base validate`).
    fn unpinned_ext_validate(&self, st: &St, before: &[(usize, usize)], after: &[(usize, usize)]) -> bool {
        let ext_triggers_page = self.request_ext_triggers(st.borrow().object as usize);
        (!before.is_empty() && !ext_triggers_page) || (!after.is_empty() && !self.is_request_page(st))
    }

    /// The validate site of a control written on the TestPage `st`.
    /// The table's validation of field `pos` of the page's record `rec` with `value`, as a TestPage SetValue runs it.
    pub(super) fn validate_table_field(&mut self, st: &St, rec: &Rec, pos: usize, value: Value) -> Result<(), Signal> {
        // The field's OnValidate sees its own number as CurrFieldNo
        // (testpage/TestPageCurrFieldNo_Tests.al:36-60); the page's save later sees 0 (:105-123).
        let number = {
            let table = rec.borrow().table as usize;
            self.engine.tables[table]
                .as_ref()
                .map_or(0, |t| t.fields[pos].id as i32)
        };
        self.pages.curr_field_no.push((Rc::downgrade(rec), number));
        // A validation through the page runs the table's OnValidate on fresh table
        // globals, and leaves the page's record with fresh globals (ADR-021 decision 8;
        // corpus probes TableGlobals_PageFieldValidate_*, TableGlobals_PageRec_ActionGlobalsAreLostAfterPageFieldValidation).
        self.reset_table_globals(rec)?;
        let validated = self.platform_validate(self.test_page_control_site(st), rec, pos, value);
        self.reset_table_globals(rec)?;
        self.pages.curr_field_no.pop();
        validated.map(drop)
    }

    /// An error with an empty text out of a validation ends the SetValue quietly: the test goes on and the last error has the
    /// empty text and code `NSValidateField:<code>` (pages/empty-error-text/QiEmptyErrorPages.al:253, :342-414).
    pub(super) fn end_set_value_quietly(&mut self, mut e: al_builtins::native::AlError) -> Result<Value, Signal> {
        e.code = format!("NSValidateField:{}", e.code);
        self.hold_error(e)?;
        Ok(Value::Null)
    }

    fn test_page_control_site(&self, st: &St) -> ValidateSite {
        ValidateSite::TestPageControl {
            new_line_of_trapped_static_card: self.new_line_of_trapped_static_card(st),
            trapped_multi_part_card_new_edit: self.trapped_card_with_linked_parts(st)
                && {
                    let page = st.borrow();
                    page.new_by_call && !page.draft && page.cursor == Cursor::Row
                }
                && matches!(self.trapped_card_blank_part_shape(st, false), Ok(true))
                && Self::test_calls_all_succeeded(st).is_some_and(|calls| {
                    matches!(calls.split_first(), Some((TestCall::Page(PageMethod::New), edits))
                        if edits.iter().all(|edit| matches!(edit, TestCall::Read | TestCall::Write(_))))
                }),
            after_go_to_key_on_card: self.write_after_go_to_key_on_card(st),
            trapped_static_list_line: self.trapped_static_list_line(st),
        }
    }

    /// The control written is on a line of a List page that AL code opened with a static `Page.Run(Id, Rec)` and
    /// `TestPage.Trap()` caught, at the top level, the test's calls since the open being exactly `New()` or `First()` and
    /// then this write, on a page whose own code is no more than the pinned shapes' (cells `R04` and `R05`, and `P01` to `P03`
    /// of the local probe, assumption `by-value-hand-on-view`; the page of `P01` to `P03` has no code, that of `R04` and `R05`
    /// an OnOpenPage that sets a group 2 filter and a DataCaptionFields property). The page call form of
    /// `ValidateSite::TestPageControl` that `by_value_view/hand_on.rs` `own_rec_hand_on` takes.
    fn trapped_static_list_line(&self, st: &St) -> bool {
        const NO_CODE: super::pinned_shape::PinnedCode = super::pinned_shape::PinnedCode {
            triggers: &[],
            control_triggers: &[],
            properties: &[],
            action_props: Some(&[]),
            part_props: None,
            table_triggers: &[],
            action_groups: false,
        };
        const OPEN_PAGE_ONLY: super::pinned_shape::PinnedCode = super::pinned_shape::PinnedCode {
            triggers: &["onopenpage"],
            properties: &["datacaptionfields"],
            // The page of cells `R04` and `R05` of probe3 has the action of Base Application's page 7501 (`RunObject`,
            // `RunPageLink` on two fields, a promoted action reference): the readings equal those of the page without it.
            action_props: Some(&["runpagelink"]),
            action_groups: true,
            ..NO_CODE
        };
        let trapped_static = {
            let s = st.borrow();
            s.caught_by_trap && s.trapped_run == Some(super::page_run_close::PageRunCall::StaticWithRecord) && !s.modal
        };
        let line = matches!(
            Self::test_calls_all_succeeded_over_inserts(st).as_deref(),
            Some([TestCall::Page(PageMethod::New | PageMethod::First), TestCall::Write(_)])
        );
        trapped_static
            && line
            && self.is_list_page(st)
            && (self.page_own_code_is(st, &NO_CODE)
                || (self.page_own_code_is(st, &OPEN_PAGE_ONLY) && self.open_page_reads_as_cells(st)))
    }

    /// Whether the OnOpenPage of page `st` reads as that of the page of cells `R04` and `R05` (local probe, assumption
    /// `by-value-hand-on-view`; corpus PR 1790, merged, not pinned yet, record/filters/ByValueTriggerHandlerScopePage.al:204-215),
    /// which is also the OnOpenPage of Base Application's page 7501 "Item Attribute Values": the filter on the Integer field
    /// `Attribute ID` of the source table, the first field of its primary key (as in the cells' table `BTS Value`, :75, and in
    /// table 7502), copied into filter group 2, calling no procedure. Any other body or table keeps main's answer (review of
    /// PR 9888, round 1).
    fn open_page_reads_as_cells(&self, st: &St) -> bool {
        const CELL_OPEN_PAGE: &str = "var AttributeID: Integer; begin if (Rec.GetFilter(«F») <> '') then begin AttributeID := \
            Rec.GetRangeMin(«F»); end; if (AttributeID <> 0) then begin Rec.FilterGroup(2); Rec.SetRange(«F», AttributeID); \
            Rec.FilterGroup(0); end; end";
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let o = &engine.program.objects[object];
        let table = o.rec_slot.and_then(|s| match o.globals.get(s)?.ty {
            RtType::Record(t, _) => engine.program.objects.get(t as usize)?.table.as_ref(),
            _ => None,
        });
        let attribute_id = table.and_then(|t| {
            let first = *t.keys.first()?.first()?;
            let f = t.fields.get(first)?;
            (f.name == "Attribute ID" && f.ty == RtType::Integer).then_some(first)
        });
        let (Some(page), Some(field)) = (o.page.as_ref(), attribute_id) else {
            return false;
        };
        let mut callees = Vec::new();
        let text = page
            .triggers
            .iter()
            .find(|(n, _)| n.eq_ignore_ascii_case("onopenpage"))
            .and_then(|&(_, r)| super::pinned_body::routine_text(&engine.program, object, r, &mut callees));
        text.as_deref() == Some(CELL_OPEN_PAGE.replace("«F»", &format!("field#{field}")).as_str()) && callees.is_empty()
    }

    /// The control written is on a Card the test opened with its own `OpenEdit` (`PageState::test_open_edit`), right after
    /// `GoToKey`: the test's calls since the open are exactly GoToKey, then this write; the page runs no code of its own and
    /// declares no other property than the pin's card (record/validate/XRecTableProcThroughCodeunit.al:454-457
    /// `Way3_TestPageSetValue`, page "XTC Item Card" :233-251). The page call form of `ValidateSite::TestPageControl` that
    /// `running_call_xrec.rs` `validate_of_own_procedure_chain` takes.
    fn write_after_go_to_key_on_card(&self, st: &St) -> bool {
        const XTC_ITEM_CARD: super::pinned_shape::PinnedCode = super::pinned_shape::PinnedCode {
            triggers: &[],
            control_triggers: &[],
            properties: &[],
            action_props: None,
            part_props: None,
            table_triggers: &[],
            action_groups: false,
        };
        matches!(
            Self::test_calls_all_succeeded(st).as_deref(),
            Some([TestCall::Page(PageMethod::GoToKey), TestCall::Write(_)])
        ) && st.borrow().test_open_edit()
            && self.is_card(st)
            && self.page_own_code_is(st, &XTC_ITEM_CARD)
    }

    /// The control written is the second SetValue on the line `New()` started, the first one being the key, on a Card that AL code
    /// opened with a static `Page.Run(Id, Rec)` and `TestPage.Trap()` caught, at the top level: the test's calls since the open
    /// are exactly New, a SetValue of the one primary key field, then this one (corpus:"REC Enum Group Tests":
    /// 74-75, corpus:"REC Enum Group Tests"/TestField_SetValue_GroupTwoEnumMismatch_RejectsTarget, corpus:"REC Enum Group Tests"/OpenFilteredNewCard). The page call form of `ValidateSite::TestPageControl` that `relations.rs` `group_two_enum_pinned`
    /// takes.
    fn new_line_of_trapped_static_card(&self, st: &St) -> bool {
        let trapped_static = {
            let s = st.borrow();
            s.caught_by_trap && s.trapped_run == Some(super::page_run_close::PageRunCall::StaticWithRecord) && !s.modal
        };
        let Some(calls) = Self::test_calls_all_succeeded(st) else {
            return false;
        };
        let [
            TestCall::Page(PageMethod::New),
            TestCall::Write(key_ctl),
            TestCall::Write(_),
        ] = calls.as_slice()
        else {
            return false;
        };
        let engine = self.engine();
        let page = page_of(&engine, st);
        let table = self.page_rec(st).borrow().table as usize;
        let key_field = engine.tables[table]
            .as_ref()
            .is_some_and(|t| matches!(page.controls[*key_ctl].binding, ir::Binding::Field(pos) if t.keys[0] == [pos]));
        trapped_static && key_field && self.is_card(st)
    }

    /// Whether OnBeforeValidate and OnAfterValidate of `modify` blocks run on a control bound to a page variable of this page:
    /// the extensions' OnBeforeValidate in extension order, the control's own OnValidate when it has one, then the extensions'
    /// OnAfterValidate. Pinned on a Card that is not modal (corpus:"W2 Ext Tests":
    /// 367-386 Validate_VariableControl `low.before.VarName(first);high.before.VarName(first);page.VarName(first);
    /// low.after.VarName(first);high.after.VarName(first);`, corpus:"W2 Ext Tests"/Validate_VariableControlWithoutOwnTrigger; al-runner issue
    /// 7372), and on a StandardDialog page with no source table, run modally and set from a ModalPageHandler or opened with
    /// OpenEdit (corpus:"PAG ModVar Tests"/ModifyVariableControl_Dialog_SetValueThenOk, corpus:"PAG ModVar Tests"/ModifyVariableControl_Dialog_ControlWithoutOwnTrigger, corpus:"PAG ModVar Tests"/ModifyVariableControl_Dialog_ExtensionControlsBeforeAndAfter, corpus:"PAG ModVar Tests"/ModifyVariableControl_Dialog_SetValueThenCancel, corpus:"PAG ModVar Tests"/ModifyVariableControl_Dialog_OpenEdit). The cells corpus PR
    /// 1822 measures (corpus:"PAG ModVarPT Tests", pages/extensions/ModifyVariableControlPageTypes.al:635, al-runner issue 9956)
    /// are served by `ext_validate_on_variable_assumed`. A part, and every other page type are
    /// not measured.
    fn ext_validate_on_variable_served(&self, st: &St, idx: usize, ty: &RtType) -> bool {
        let (page_type, modal) = {
            let s = st.borrow();
            if s.host.is_some() {
                return false;
            }
            (self.engine.object_facts[s.object as usize].page_type.clone(), s.modal)
        };
        match (&page_type, modal) {
            (Some(al_ir::PageType::Card), false) => true,
            (Some(al_ir::PageType::StandardDialog), _) if !self.has_source(st) => true,
            _ => match self.ext_validate_on_variable_assumed(st, idx, ty, page_type.as_ref()) {
                Some(reads) => {
                    use al_builtins::assumptions::{Assumption, hit};
                    (!reads.part || hit(Assumption::ExtValidateVariableControlAfterPartReads))
                        && (!reads.load_part || hit(Assumption::ExtValidateVariableControlAfterLoadPartReads))
                        && (!reads.chart_part || hit(Assumption::ExtValidateVariableControlAfterChartPartReads))
                }
                None => false,
            },
        }
    }

    /// Whether the SetValue of control `idx` (of type `ty`) on this page, which is not a part and has a source table, equals a
    /// cell of corpus PR 1822 (ModifyVariableControlPageTypes.al): `Some` when it does, holding which reads the test made
    /// before it (`ReadsBefore`). In every cell the control is the page's own, bound to a page variable
    /// and outside a repeater, and the test made no other call on the page since it opened than reads and writes of such
    /// controls (`PageState::tree_calls`). The `Editable()` and `Visible()` reads of such a control are the cells of corpus PR
    /// 1917 (the tests ModifyVariableControl_AfterReads_* of the same file, al-runner issue 10254: one cell on every page type
    /// and route below, the read control the other one or the one set; pages/extensions/ModifyVariableControlPageTypes.al:1176
    /// onwards). On a ListPlus page, `Visible()` and `Editable()` of a part or of a
    /// column of the page's own ListPart are the cells of corpus PR 2006 (ModifyVariableControlPartReads.al, the tests
    /// ModifyVariableControl_AfterPartReads_*, al-runner issue 10400: every ListPlus route below; `part_read_measured`,
    /// assumption `ext-validate-variable-control-after-part-reads`); of the parts of the load pages, of corpus PR 2039
    /// (`ext-validate-variable-control-after-load-part-reads`); and of those parts with formatted added columns and of a chart
    /// CardPart, of corpus PR 2661 (`ext-validate-variable-control-after-chart-part-reads`). The
    /// validate triggers come from one or two extensions of the page's own app, or from one extension of another app. Then by
    /// page type and route:
    /// - a ListPlus page the test opened with OpenEdit: a control of type Enum, Text, Boolean, Integer, Decimal, Date, Code or
    ///   Option, with or without an OnValidate of its own (:647, :674, :839, :1100);
    /// - a ListPlus page on another route of `opened_by_a_validate_cell_route` (:695-:867); a Card run by `Page.RunModal(Id, Rec)`
    ///   under a ModalPageHandler (:1037; its `Page.Run` under a PageHandler, :1020, is not modal and takes the pinned arm); a
    ///   List, Document, Worksheet, NavigatePage, ConfirmationDialog or StandardDialog page the test opened with OpenEdit, its
    ///   mode never switched since (:885-:995): an Enum control with an OnValidate of its own.
    fn ext_validate_on_variable_assumed(
        &self,
        st: &St,
        idx: usize,
        ty: &RtType,
        page_type: Option<&al_ir::PageType>,
    ) -> Option<ReadsBefore> {
        use al_ir::PageType as T;
        if !self.has_source(st) || self.in_repeater(st, idx) {
            return None;
        }
        let engine = self.engine();
        let page = page_of(&engine, st);
        let var_control = |i: usize| matches!(page.controls[i].binding, ir::Binding::Var(_));
        // `Editable()` or `Visible()` of the page's own control bound to a page variable, outside a repeater (corpus PR 1917:
        // ModifyVariableControl_AfterReads_* read such controls, never a control of Rec, of an extension, of a part or an action).
        // The read control may declare Editable or Visible in every form AL allows there (a literal, a variable, an expression;
        // a procedure call does not compile): the Props cells measure a literal and a variable on the page, and a literal, an
        // expression and a variable of the extension from its modify(), each answering false and running no trigger. The one
        // read that raises is measured too: `Visible()` of the control the page declares `Visible = false`, which is not on the
        // TestPage (TestFieldNotFound, ModifyVariableControl_AfterReads_Props_VisibleFalseOnPage); every other failed call
        // refuses.
        let property_read = |c: &super::pinned_shape::TreeCall| {
            matches!(c.call, TestCall::Other(PageMethod::Editable | PageMethod::Visible))
                && c.control
                    .is_some_and(|i| var_control(i) && page.controls[i].owner.is_none() && !self.in_repeater(st, i))
        };
        let failed_as_measured = |c: &super::pinned_shape::TreeCall| {
            c.call == TestCall::Other(PageMethod::Visible) && c.control.is_some_and(|i| {
                matches!(page.controls[i].prop("visible"), Some(ir::PropVal::Lit(v)) if v.eq_ignore_ascii_case("false"))
                    && !page.controls[i].ext_replaced.iter().any(|p| p == "visible")
            })
        };
        let list_plus = matches!(page_type, Some(T::ListPlus));
        let s = st.borrow();
        // A part read on a page the test opened with OpenNew inserts the new host on BC at the read (ModifyVariableControlPartReads.al
        // ModifyVariableControl_AfterPartReads_ListPlus_OpenNew_VisibleOfPart `rows after read = 2`), which the test client here
        // does not do: refused.
        let new_host = s.mode == PageMode::New;
        let host = s.object as usize;
        let mut part_probes = Vec::new();
        let calls_measured = super::pinned_shape::tree_calls_all_kept(&s)
            && s.tree_calls.iter().all(|c| match c.part {
                Some(_) => {
                    let probe = (list_plus && !new_host)
                        .then(|| self.part_read_measured(host, page, c))
                        .flatten();
                    part_probes.extend(probe);
                    probe.is_some()
                }
                None => {
                    (!c.failed || property_read(c) && failed_as_measured(c))
                        && match c.call {
                            TestCall::Read => true,
                            TestCall::Write(i) => var_control(i),
                            _ => property_read(c),
                        }
                }
            });
        let reads = ReadsBefore {
            part: part_probes.contains(&PartProbe::NoCodeParts),
            load_part: part_probes.contains(&PartProbe::LoadParts),
            chart_part: part_probes.contains(&PartProbe::FormattedAndChart),
        };
        // The extensions that give the control a validate trigger: one or two of the page's own app (ListPlus :647, the other
        // page types :885-:1037), or one of another app (XApp A's ListPlus :839, :867).
        let objects = &engine.program.objects;
        let mut extensions: Vec<usize> = page.controls[idx]
            .ext_triggers
            .iter()
            .filter(|(name, _, _)| name == "onbeforevalidate" || name == "onaftervalidate")
            .map(|(_, e, _)| *e)
            .collect();
        extensions.sort_unstable();
        extensions.dedup();
        let page_app = objects[s.object as usize].app;
        let extensions_measured = match extensions.as_slice() {
            [_] => true,
            [a, b] => objects[*a].app == page_app && objects[*b].app == page_app,
            _ => false,
        };
        if !var_control(idx) || !calls_measured || !extensions_measured {
            return None;
        }
        let test_open_edit = s.test_open_edit() && s.still_as_opened();
        // Corpus PR 2661 opens a page with a row by OpenEdit, OpenView or `Page.RunModal(Id, Rec)` only.
        let chart_route = s.still_as_opened()
            && s.cursor == Cursor::Row
            && (s.test_open_edit() || s.test_open_view() || s.static_run_modal_with_record());
        // Under RunModal its cells read `Visible()` only.
        let other_part_read = s.tree_calls.iter().any(|c| {
            c.part.is_some()
                && !matches!(
                    c.call,
                    TestCall::Page(PageMethod::Visible) | TestCall::Other(PageMethod::Visible)
                )
        });
        if reads.chart_part && (!chart_route || s.static_run_modal_with_record() && other_part_read) {
            return None;
        }
        if list_plus && test_open_edit {
            return matches!(
                ty,
                RtType::Enum(_)
                    | RtType::Text(_)
                    | RtType::Boolean
                    | RtType::Integer
                    | RtType::Decimal
                    | RtType::Date
                    | RtType::Code(_)
                    | RtType::Option(_)
            )
            .then_some(reads);
        }
        let route = match page_type {
            Some(T::ListPlus) => s.opened_by_a_validate_cell_route(),
            Some(T::Card) => s.modal && s.opened_by_a_cell_route(),
            Some(
                T::List | T::Document | T::Worksheet | T::NavigatePage | T::ConfirmationDialog | T::StandardDialog,
            ) => test_open_edit,
            _ => false,
        };
        (route && matches!(ty, RtType::Enum(_)) && page.controls[idx].trigger("onvalidate").is_some()).then_some(reads)
    }

    /// Cancel of a list with OnFindRecord that the static Page.RunModal opened in lookup mode finds the current row again (`=`) and
    /// reads it before it closes; the record is left on that row (corpus branch al-runtime-rs-staging-r6962,
    /// corpus:"LT SRF Tests" StaticRunModalZero_FilteredNotPositioned_Cancel
    /// `...;H:opened=V2;F:==Yes;R:V2;H:cancel;`, `selected` V2; issue 6992).
    fn cancel_refinds_static_lookup_row(&mut self, st: &St) -> Result<(), Signal> {
        let shape = {
            let s = st.borrow();
            s.lookup
                && s.lookup_kind == LookupKind::StaticRunModal
                && s.host.is_none()
                && s.cursor == Cursor::Row
                && !s.draft
        };
        if shape && self.is_list(st) && self.declares(st, "onfindrecord") && self.nav_find(st, "=")? {
            self.populate_current(st)?;
        }
        Ok(())
    }

    /// What the client reads before Cancel closes the page: the row of a card, the row a static lookup finds again, and the
    /// current record of a page over no table in lookup mode (`no_source_lookup_cancel_reads`).
    fn cancel_reads(&mut self, st: &St) -> Result<(), Signal> {
        self.cancel_reads_card_row(st)?;
        self.cancel_refinds_static_lookup_row(st)?;
        self.static_lookup_list_cancel_reads(st)?;
        self.no_source_lookup_cancel_reads(st)
    }

    /// Before Cancel the client reads the row of a card.
    fn cancel_reads_card_row(&mut self, st: &St) -> Result<(), Signal> {
        // The client reads the row of a card before Cancel, as before any action (corpus:"LT P82 Page Run":
        // RunModal_NumberAndRecord_Cancel `OnAfterGetRecord(C);OnAfterGetRecord(C);OnQueryClosePage(LookupCancel)`); OK reads nothing
        // (RunModal_Number_OnCard).
        if self.has_source(st)
            && !self.is_list(st)
            && !self.is_request_page(st)
            && st.borrow().cursor == Cursor::Row
            && !st.borrow().draft
            && self.declares(st, "onaftergetrecord")
        {
            self.populate_current(st)?;
            // A page with OnAfterGetCurrRecord runs it after that read (corpus:"LT P129 Handlers":
            // P129_TwoTestPageHandlers_SecondPageOpenedByAnActionOfTheFirstHandler: `card AGR 1;card AGCR 1;card OnQueryClosePage`).
            if self.declares(st, "onaftergetcurrrecord") {
                self.page_trigger(st, "onaftergetcurrrecord", vec![])?;
                self.page_event(st, "onaftergetcurrrecordevent", None, None)?;
            }
        }
        Ok(())
    }
}

/// The reads a test made on the page before a SetValue that `Session::ext_validate_on_variable_assumed` serves that still run through
/// an assumption, one field each.
#[derive(Clone, Copy)]
struct ReadsBefore {
    /// `Editable()` or `Visible()` of a part or of a column of a part with no code (`part_read_measured`, corpus PR 2006).
    part: bool,
    /// `Editable()` or `Visible()` of a part of the load pages or of a column of their lines (`part_read_measured`, corpus PR
    /// 2039).
    load_part: bool,
    /// The same of a part corpus PR 2661 measures (`PartProbe::FormattedAndChart`).
    chart_part: bool,
}
