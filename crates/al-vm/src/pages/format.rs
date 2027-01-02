//! Reading a control: value, text, type, caption, editable, enabled, visible (a field control's own
//! Visible is its value at open, or Yes on a Card for `Control::visible_row_field`, assumption
//! `visible-names-row-field-reads-yes`; `freeze_visible` evaluates them at open, and before BC 29
//! raises the client error for such a Card).
use super::auto_format_writer_cell::ControlRead;
use super::*;
use crate::platform::relation_field_no_readers as rfn;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// The value a control shows: its binding, read now.
    pub(super) fn control_value(&mut self, st: &St, idx: usize) -> Result<Value, Signal> {
        self.control_value_read(st, idx, rfn::ControlRead::Other)
    }

    /// How page `st` was opened, as `relation_field_no_readers::relation_field_no_read` tells the opens apart.
    pub(super) fn field_page_open(&self, st: &St) -> rfn::PageOpen {
        let engine = self.engine();
        let s = st.borrow();
        let page_type = engine.object_facts[s.object as usize].page_type_lower();
        match (page_type, s.test_open_view(), s.caught_by_trap, &s.trapped_run) {
            ("list", true, _, _) => rfn::PageOpen::ListOpenView,
            ("card", true, _, _) => rfn::PageOpen::CardOpenView,
            ("card", false, true, Some(super::page_run_close::PageRunCall::StaticWithRecord)) => {
                rfn::PageOpen::CardTrappedStaticRunWithRecord
            }
            _ => rfn::PageOpen::Other,
        }
    }

    /// [`Session::control_value`] for a read of kind `read`.
    pub(super) fn control_value_read(&mut self, st: &St, idx: usize, read: rfn::ControlRead) -> Result<Value, Signal> {
        if let Some(held) = Self::deferred_value_read(st, idx) {
            return Ok(held);
        }
        if let Some(blank) = self.held_dialog_control(st, idx)? {
            return Ok(blank);
        }
        let engine = self.engine();
        // A page variable, or an element of a page array variable (`Control::array_element`), which shows as a plain page
        // variable does (al-runner issue 6379).
        if let Some((slot, owner, element)) = Self::control_var(page_of(&engine, st), idx) {
            // A control of a list's repeater over a page variable: BC's client shows the value the variable had when
            // OnAfterGetRecord ran for the row it stands on (each row keeps its own); the runtime keeps one value. A
            // read on a row other than the one OnAfterGetRecord ran with last is refused (per-row values not
            // modelled; Tests-ERM 134760 Empl. Ledger Entries Preview AmountFCY after First()). A row OnAfterGetRecord
            // never ran with (a new row the test typed) shows what the variable holds.
            if self.in_repeater(st, idx)
                && self.declares(st, "onaftergetrecord")
                && st.borrow().cursor == Cursor::Row
                && !st.borrow().draft
            {
                let rec = self.page_rec(st);
                let key = self.row_key(&rec)?;
                let s = st.borrow();
                let ran_for_it = s.agr_rows.contains(&key);
                let last = s.agr_row.as_ref().is_some_and(|k| Self::same_key(k, &key));
                drop(s);
                // A row other than the one OnAfterGetRecord ran with last shows what the variable held for it (pages/
                // corpus:"LT QI RV Tests"/QI_RV_Part_Navigation `after-action = 2 | agr 2 | cur 2`); the row
                // OnAfterGetRecord ran with last shows the variable as it is, as before, unless another page's code changed it since
                // (`row_var_shows_noted`).
                if ran_for_it && (!last || self.row_var_shows_noted(st)) {
                    let s = st.borrow();
                    let shown = s
                        .row_vars
                        .get(&key)
                        .and_then(|v| v.iter().find(|(c, _)| *c == idx).map(|(_, v)| v.clone()));
                    drop(s);
                    return match shown {
                        Some(v) => Ok(v),
                        None => unsupported(
                            "a page-variable control of a list row other than the one OnAfterGetRecord ran with last, with no value noted for that row (not pinned)",
                        ),
                    };
                }
            }
            let inst = self.owner_instance(st, owner);
            let v = Self::var_or_element(&inst.borrow().globals[slot], element);
            return Ok(self.shown_var(st, idx, v));
        }
        match page_of(&engine, st).controls[idx].binding.clone() {
            ir::Binding::Field(pos) => {
                if st.borrow().stale {
                    return unsupported(
                        "reading a row after CurrPage.Update on a page with OnFindRecord (the row it settles on is not pinned)",
                    );
                }
                let rec = self.page_rec(st);
                crate::records::write_call_xrec::note_buffer_read(&rec, Some(pos));
                // The row the client shows of a part the host's code moved Rec of (`PageState::client_row`).
                let shown = st.borrow().client_row.as_ref().map(|row| row[pos].clone());
                let v = shown.unwrap_or_else(|| rec.borrow().fields[pos].clone());
                // A column the platform row leaves unknown is not shown.
                if let Some(why) = v.unknown() {
                    return unsupported(why.to_string());
                }
                self.row_value_read(
                    &rec,
                    Some(pos),
                    rfn::Reader::PageControl(self.field_page_open(st), read),
                )?;
                Ok(v)
            }
            ir::Binding::Var(_) | ir::Binding::BaseVar(_) => unreachable!("read above as a page variable"),
            ir::Binding::Expr(r) => {
                if let Some(v) = self.row_expr_value(st, idx)? {
                    return Ok(v);
                }
                if let Some(v) = self.fn_control_value(st, idx)? {
                    return Ok(v);
                }
                self.shown_value(st, idx, |s| s.control_routine(st, idx, r))
            }
            // A label shows its caption (corpus:"Probe Page Label Control"/Label_IsATestPageMember_WithItsCaption).
            ir::Binding::Caption => Ok(Value::Text(self.control_caption(st, idx)?.into())),
            ir::Binding::None => unsupported("a control without a source"),
        }
    }

    /// The page variable control `idx` shows: its slot among the globals, the owner whose instance holds it, and for an
    /// element of a page array (`Control::array_element`) the element's 0-based position.
    pub(super) fn control_var(page: &ir::Page, idx: usize) -> Option<(usize, Option<usize>, Option<usize>)> {
        let c = &page.controls[idx];
        match &c.binding {
            b @ (ir::Binding::Var(_) | ir::Binding::BaseVar(_)) => b.var_slot(c.owner).map(|(s, o)| (s, o, None)),
            ir::Binding::Expr(_) => c.array_element.map(|(s, i)| (s, c.owner, Some(i))),
            _ => None,
        }
    }

    /// A page variable's value, or the element `element` of it (an array).
    pub(super) fn var_or_element(v: &Value, element: Option<usize>) -> Value {
        match (element, v) {
            (Some(i), Value::Array(a)) => a.borrow().get(i).cloned().unwrap_or(Value::Null),
            _ => v.clone(),
        }
    }

    /// Whether control `idx` sits inside a repeater of its page.
    pub(super) fn in_repeater(&self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let mut at = page.controls[idx].parent;
        while let Some(p) = at {
            if page.controls[p].kind == ir::ControlKind::Repeater {
                return true;
            }
            at = page.controls[p].parent;
        }
        false
    }

    pub(super) fn control_as(&mut self, st: &St, idx: usize, to: &RtType) -> Result<Value, Signal> {
        if self.shows_no_row(st, idx) {
            // On a page with no row AsDateTime raises what no AL code catches, a Date or Time field included: the note on
            // AsDateTime in corpus-pr2624:"LT ASC More Tests" (and in corpus-pr2502:"LT ASC Shape Tests" for Text and Integer).
            // A DateTime, Char or Byte field is not measured and reads blank.
            let measured = self.control_field(st, idx).is_some_and(|f| {
                matches!(
                    f.ty,
                    RtType::Text(_)
                        | RtType::Code(_)
                        | RtType::Integer
                        | RtType::BigInteger
                        | RtType::Decimal
                        | RtType::Boolean
                        | RtType::Option(_)
                        | RtType::Enum(_)
                        | RtType::Date
                        | RtType::Time
                        | RtType::Duration
                        | RtType::Guid
                        | RtType::DateFormula
                )
            });
            if matches!(to, RtType::DateTime) && measured {
                return Err(super::control_as::uncatchable("AsDateTime"));
            }
            return Ok(Value::default_for(to));
        }
        if let Some(answer) = self.failed_step_as(st, idx, to).or_else(|| self.no_row_as(st, idx, to)) {
            return answer;
        }
        let read = match to {
            RtType::Integer => rfn::ControlRead::AsInteger,
            _ => rfn::ControlRead::Other,
        };
        let v = self.control_value_read(st, idx, read)?;
        // No label control is measured: its caption converts as any Text does.
        let engine = self.engine();
        if matches!(page_of(&engine, st).controls[idx].binding, ir::Binding::Caption) {
            return super::control_as::unmeasured_as(v, to);
        }
        super::control_as::control_value_as(v, to)
    }

    /// A control bound to the page's record reads blank when the page shows no row: whatever its
    /// type, and on a field with an InitValue too (corpus:"BNR Blank Part Tests").
    pub(super) fn shows_no_row(&self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        st.borrow().cursor == Cursor::None
            && !st.borrow().gone_blank_shows_line
            && matches!(page_of(&engine, st).controls[idx].binding, ir::Binding::Field(_))
    }

    /// The source field of a control bound to a record field.
    pub(super) fn control_field(&self, st: &St, idx: usize) -> Option<ir::Field> {
        let engine = self.engine();
        if !self.has_source(st) {
            return None;
        }
        let page = page_of(&engine, st);
        let ir::Binding::Field(pos) = page.controls[idx].binding else {
            return None;
        };
        let table = self.page_rec(st).borrow().table as usize;
        engine.program.objects[table]
            .table
            .as_ref()
            .map(|t| t.fields[pos].clone())
    }

    /// How a control spells its value: the control's own properties, then the source field's.
    pub(super) fn control_format(&mut self, st: &St, idx: usize) -> Result<ControlFormat, Signal> {
        self.control_format_for(st, idx, ControlRead::Other)
    }

    /// [`Session::control_format`] for the read `read`.
    pub(super) fn control_format_for(
        &mut self,
        st: &St,
        idx: usize,
        read: ControlRead,
    ) -> Result<ControlFormat, Signal> {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let ctl = &page.controls[idx];
        let field = self.control_field(st, idx);
        // A control bound to a field of another record variable of the page takes that field's OptionCaption (from BC 29), enum
        // captions, DecimalPlaces, AutoFormatType and AutoFormatExpression (a field of the row read from that record), in a group
        // and in a repeater, as a control bound to a field of Rec does; it does not take BlankZero, BlankNumbers or ClosingDates
        // (the file header of corpus:"LT SA OR Tests", SA_Option_EveryMember, SA_Enum_Bool_Date_Text,
        // SA_Decimal_*). OptionCaptionML there is not pinned and refused.
        let var_field = ctl
            .var_field
            .and_then(|(t, p)| engine.program.objects[t].table.as_ref().map(|tb| tb.fields[p].clone()));
        let mut var_captions = None;
        if let Some(vf) = &var_field {
            let has = |n: &str| {
                vf.properties
                    .iter()
                    .find(|(k, _)| k.eq_ignore_ascii_case(n))
                    .map(|(_, v)| v.clone())
            };
            if has("OptionCaptionML").is_some() {
                return unsupported(format!(
                    "a control bound to field {} of another record variable, which declares OptionCaptionML (not pinned)",
                    vf.name
                ));
            }
            // On a page with no source table the control shows and takes the member names on 27.5, 28.5 and 29.0 (testpage/no-source-controls/
            // corpus:"TP NoSource GlobalRec SetValue"/SetValue_EveryKind_TextArgs_ValueReadBack `opt`, corpus:"TP NoSource GlobalRec SetValue"/SetValue_TextThatDoesNotFit_Errors
            // SetValue_TextThatDoesNotFit_Errors `opt caption`).
            if let Some(c) = has("OptionCaption").filter(|_| {
                ctl.prop("optioncaption").is_none() && ctl.prop("optioncaptionml").is_none() && self.has_source(st)
            }) {
                // Before BC 29 such a control shows the member names (`Gate::OtherRecordOptionCaptionFrom29`), confirmed on Windows for
                // BC 28 only (al-runner issue 7005; corpus:"PAG OtherRecOpt Tests"/OtherRecordOption_OneRow_Values `[Short]`);
                // BC 27 is seen on the Linux CI legs only, a Linux suspect.
                if !self.other_record_option_shown(st) {
                    return unsupported(format!(
                        "a control bound to Option field {} of another record variable on a BC version before the gate OtherRecordOptionCaptionFrom29 (the member names were seen on Linux only; not pinned)",
                        vf.name
                    ));
                }
                if self.has(al_version::Gate::OtherRecordOptionCaptionFrom29) {
                    var_captions = Some(c);
                }
            }
        }
        // The field whose DecimalPlaces and AutoFormat the control takes, and the record its AutoFormatExpression reads. None
        // where the table field's properties do not act (`table_field_properties_act`), asked only of a field that declares one.
        let format_field = field.clone().or_else(|| var_field.clone()).filter(|f| {
            let declares = |(k, _): &(String, String)| {
                ["decimalplaces", "autoformattype", "autoformatexpression"]
                    .iter()
                    .any(|n| k.eq_ignore_ascii_case(n))
            };
            !f.properties.iter().any(declares) || self.table_field_properties_act(st, idx)
        });
        let format_rec = if field.is_none() && var_field.is_some() {
            let Some(slot) = ctl.var_slot else {
                return unsupported(
                    "a control bound to a field of another record variable whose variable is not known",
                );
            };
            match self.owner_instance(st, None).borrow().globals[slot].clone() {
                Value::Record(r) => Some(r),
                _ => return unsupported("a control bound to a field of another record variable that holds no record"),
            }
        } else {
            None
        };
        let from_field = |n: &str| {
            field.as_ref().and_then(|f| {
                f.properties
                    .iter()
                    .find(|(k, _)| k.eq_ignore_ascii_case(n))
                    .map(|(_, v)| v.clone())
            })
        };
        let from_format_field = |n: &str| {
            format_field.as_ref().and_then(|f| {
                f.properties
                    .iter()
                    .find(|(k, _)| k.eq_ignore_ascii_case(n))
                    .map(|(_, v)| v.clone())
            })
        };
        let lit = |n: &str| match ctl.prop(n) {
            Some(ir::PropVal::Lit(v)) => Some(v.clone()),
            _ => None,
        };
        // The control's AutoFormatType, else its field's: a type the runtime does not model, or one a subscriber could resolve, is
        // refused before any expression runs.
        if let Some(kind) = lit("autoformattype").or_else(|| from_format_field("autoformattype")) {
            if let Some(why) = pagefmt::unmodelled_auto_format_type(&kind) {
                return unsupported(why);
            }
            self.refuse_auto_format_writer_on_control(st, idx, &kind, read)?;
        }
        // A table field's AutoFormatExpression that is an expression, read through a control that names no expression of its
        // own: a field of the row is evaluated with the control's row (corpus:"LT QI Table Field AutoFormat";
        // control expressions: corpus:page:"PW AutoFormat Card", corpus:page:"ALT AutoFormat Card"; literal field expressions:
        // corpus:"LT P113 AutoFormat"). A procedure call takes what the page's fetch gave (`format_procedure.rs`); any other
        // expression is refused. `field_expression` is its text.
        let mut field_expression = None;
        if ctl.prop("autoformatexpression").is_none() {
            if let Some(f) = format_field.as_ref() {
                let text = from_format_field("autoformatexpression");
                if text.as_deref().is_some_and(|e| !is_text_literal(e)) {
                    // BC runs an expression that calls a procedure when the page fetches the row (open, Next,
                    // GoToRecord), not when the text is read (corpus:"LT QI Table Field AutoFormat"/QI_Type10Procedure_Card_Calls
                    // QI_Type10Procedure_Card_Calls `after-open` fmt();fmt(A);, `after-t10-read` empty). Evaluated on read,
                    // its side effects and errors would come at the wrong time: the read takes what the fetch kept, and refuses
                    // when no pinned fetch ran it (`format_procedure.rs`, the file header of corpus:"PG6 AF Procedure Control").
                    if text.as_deref().is_some_and(super::format_procedure::calls_procedure) {
                        field_expression = Some(self.format_procedure_text(st, idx, &f.name)?);
                    } else {
                        if let Some(why) = f.auto_format_refusal.clone() {
                            return unsupported(why);
                        }
                        let Some((object, routine)) = f.auto_format_expression else {
                            return unsupported(
                                "a control over a table field whose AutoFormatExpression is an expression that did not compile",
                            );
                        };
                        // A field of the row (`Rec."Currency Code"`, `"Currency Code"`) is pinned on a Card and a List, read on every
                        // row it moves to (corpus:"LT QI Table Field AutoFormat"/QI_TableFieldExpression_Card_ShowCurrencyNever, corpus:"LT QI Table Field AutoFormat"/QI_TableFieldExpression_List_ShowCurrencyNever
                        // QI_TableFieldExpression_List_ShowCurrencyNever: First, Next, Previous). Any other expression is not.
                        if !is_field_reference(text.as_deref().unwrap_or_default()) {
                            return unsupported(format!(
                                "a control over table field {} whose AutoFormatExpression is neither a field of the row nor a text (not pinned)",
                                f.name
                            ));
                        }
                        let rec = format_rec.clone().unwrap_or_else(|| self.page_rec(st));
                        field_expression = match self.call_on_record(object, routine, rec, None, Vec::new())?.0 {
                            Value::Text(t) | Value::Code(t) => Some(t.into_string()),
                            other => {
                                return unsupported(format!(
                                    "the AutoFormatExpression of field {} gave a {}",
                                    f.name,
                                    other.describe()
                                ));
                            }
                        };
                    }
                }
            }
        }
        // The field's AutoFormatExpression: what its expression gave, else its literal text.
        let field_afe = field_expression.or_else(|| from_format_field("autoformatexpression").map(|e| unquote(&e)));
        // The precision of the table field's AutoFormatExpression beats the control's DecimalPlaces when the control names no
        // expression of its own (corpus:"LT P113 AutoFormat": PDec `DecimalPlaces = 1 : 1` over a field
        // with `<Precision,3:3>` shows three places).
        let field_precision = if ctl.prop("autoformatexpression").is_none() {
            field_afe.as_deref().and_then(pagefmt::parse_precision)
        } else {
            None
        };
        let mut f = ControlFormat {
            decimal_places: field_precision.or_else(|| {
                lit("decimalplaces")
                    .or_else(|| from_format_field("decimalplaces"))
                    .and_then(|p| pagefmt::parse_decimal_places(&p))
            }),
            shown_in_control: true,
            ..Default::default()
        };
        // An auto-format expression carries a precision: `<Precision,4:4><Standard Format,0>`
        // (corpus:"ALT AutoFormat Tests", corpus:"AFT Expression Timing Tests").
        if f.decimal_places.is_none() {
            let expr = match ctl.prop("autoformatexpression") {
                Some(ir::PropVal::Lit(v)) => Some(unquote(v)),
                Some(routine) => match self.prop_routine_value(st, idx, routine)? {
                    Some(Value::Text(t) | Value::Code(t)) => Some(t.into_string()),
                    _ => None,
                },
                None => None,
            };
            f.decimal_places = expr.as_deref().and_then(pagefmt::parse_precision);
            // The table field's own expression applies when the control has none (pages/run-modal/
            // corpus:"LT P113 AutoFormat": T10 `<Precision,3:3>` shows 1,234.500, PovT0 with type 0 keeps the field's 3 places).
            if f.decimal_places.is_none() && expr.is_none() {
                f.decimal_places = field_afe.as_deref().and_then(pagefmt::parse_precision);
            }
            // AutoFormatType 1, 2, 4 and 5 (on the control, else on the table field): the places of an
            // amount or a unit amount, from the currency the expression names
            // (corpus:"PW AutoFormat Probe", see `auto_format_places`).
            if f.decimal_places.is_none() {
                let kind = lit("autoformattype").or_else(|| from_format_field("autoformattype"));
                if let Some(kind) = kind
                    .as_deref()
                    .map(str::trim)
                    .filter(|k| matches!(*k, "1" | "2" | "4" | "5"))
                {
                    let expr = expr.or_else(|| field_afe.clone()).unwrap_or_default();
                    f.decimal_places = Some(self.auto_format_places(kind, &expr)?);
                }
            }
        }
        // ClosingDates on the control (corpus:"LT P119 RepFields Tests"/P119_ReportClosingDate,
        // pages/extensions/ZModifyControls.al:290) or on the source field (record/table-properties/
        // corpus:"LT X Table Props Tests"/TableExt_ModifyClosingDates_FormatAndValidate). A control that turns it off over a field that turns it on is not pinned.
        let closing_ctl = lit("closingdates").map(|v| is_true(&v));
        let closing_field = from_field("closingdates").is_some_and(|v| is_true(&v));
        if closing_ctl == Some(false) && closing_field {
            if let Value::Date(_, true) = self.control_value(st, idx)? {
                return unsupported("ClosingDates = false on a control whose field sets ClosingDates (not pinned)");
            }
        }
        f.closing_dates = closing_ctl.unwrap_or(closing_field);
        f.blank_zero = lit("blankzero")
            .or_else(|| from_field("blankzero"))
            .is_some_and(|v| is_true(&v));
        // A Decimal FlowFilter field shows nothing while it holds zero (corpus:"LT N582 Test Page Edges"/BR_Editable_FlowFilterControl,
        // BR_Editable_FlowFilterControl `card edit amtfilter value` ''; corpus:"LT N582 Test Page Edges"/BR_SetValue_FlowFilterControl after SetValue('7') it shows 7.00). Pinned for the
        // unset field only; SetValue('0') and other number types are docs/probes-needed.md.
        if field.as_ref().is_some_and(|f| {
            matches!(f.ty, RtType::Decimal)
                && f.properties
                    .iter()
                    .any(|(k, v)| k.eq_ignore_ascii_case("FieldClass") && v.trim().eq_ignore_ascii_case("FlowFilter"))
        }) {
            if st.borrow().set_controls.contains(&idx) {
                // Only the unset field is pinned: after an explicit SetValue a zero's text is not.
                if matches!(self.control_value(st, idx)?, Value::Decimal(d) if d.is_zero()) {
                    return unsupported(
                        "the text of a Decimal FlowFilter control after SetValue gave it zero (not pinned)",
                    );
                }
            } else {
                f.blank_zero = true;
            }
        }
        if let Some(b) = lit("blanknumbers").or_else(|| from_field("blanknumbers")) {
            f.blank = Blank::parse(&b).unwrap_or_default();
        }
        f.option_captions = lit("optioncaption").map(|c| unquote(&c).split(',').map(str::to_string).collect());
        // OptionCaptionML on the control, else on the table field: the captions of the language the page opened in, over the
        // table field's OptionCaption. A page opened in 1033 keeps One, Two, Three after GlobalLanguage(1031) and (1036)
        // (corpus:"LT AA Field Tests"/AA_OptionCaptionML_PageField line 179); one opened in 1031 shows Zwei
        // (pages/extensions/ZModifyControls.al:322-360 on the control, record/table-properties/
        // corpus:"LT X Table Props Tests"/OptionCaptionML_Field_CaptionPerLanguage on the field); 1036 falls back to ENU. Other languages are refused.
        if f.option_captions.is_none() {
            if let Some(ml) = lit("optioncaptionml").or_else(|| from_field("optioncaptionml")) {
                let Some(language) = st.borrow().open_language else {
                    return unsupported("OptionCaptionML on a page that has not opened");
                };
                let list = al_builtins::format::ml_text_in_language(&ml, language)
                    .map_err(|e| Signal::unsupported(format!("OptionCaptionML on a page field {e}")))?;
                f.option_captions = Some(list.split(',').map(str::to_string).collect());
            }
        }
        if f.option_captions.is_none() {
            f.option_captions =
                from_field("optioncaption").map(|c| unquote(&c).split(',').map(str::to_string).collect());
        }
        if f.option_captions.is_none() {
            if let Some(c) = var_captions {
                f.option_captions = Some(unquote(&c).split(',').map(str::to_string).collect());
            }
        }
        if f.option_captions.is_none() {
            // Without captions an option shows its member names, a blank member as nothing.
            f.option_captions = from_field("optionmembers").map(|c| {
                unquote(&c)
                    .split(',')
                    .map(|m| m.trim().trim_matches('"').to_string())
                    .collect()
            });
        }
        Ok(f)
    }

    /// The option list of an Enum control where it is not the enum's captions one by one, with whether it is the control's own
    /// OptionCaption. The client keeps one comma-separated list and the value at position i of the enum (declaration order) stands
    /// for entry i:
    /// - the control's OptionCaption: on an enum with ordinals 0, 1, 4, 5 and `' ,c1,,,c4,c5'` the values show ` `, `c1`, `4`, `5`
    ///   (an empty entry shows the ordinal) and SetValue takes ` ` and `c1` only (corpus:"Test Page Enum Field Tests"/Enum_SparseOrdinals_PageOptionCaption,
    ///   corpus:"Test Page Enum Field Tests"/Enum_SparseOrdinals_PageOptionCaption_SetValue);
    /// - the enum's captions joined, when one holds a comma: `Diamond Level, with bonus` is two entries, so `with bonus` selects the
    ///   value at position 2 and shows as ` with bonus` (testpage/CvEnumCaptionComma.al:150-174).
    ///
    /// Both are pinned on a control bound to a table field; OptionCaptionML or a table field's OptionCaption on an Enum, and a control
    /// bound to a variable, are refused. `Ok(None)`: the captions one by one.
    pub(super) fn enum_option_list(&self, st: &St, idx: usize, id: u32) -> Result<Option<(Vec<String>, bool)>, Signal> {
        let engine = self.engine();
        let ctl = &page_of(&engine, st).controls[idx];
        let field = self.control_field(st, idx);
        let field_has = |n: &str| {
            field
                .as_ref()
                .is_some_and(|f| f.properties.iter().any(|(k, _)| k.eq_ignore_ascii_case(n)))
        };
        if ctl.prop("optioncaptionml").is_some() || field_has("optioncaptionml") || field_has("optioncaption") {
            return unsupported("OptionCaptionML, or a table field's OptionCaption, on an Enum control (not pinned)");
        }
        let rec_bound = matches!(ctl.binding, ir::Binding::Field(_));
        if let Some(prop) = ctl.prop("optioncaption") {
            let ir::PropVal::Lit(v) = prop else {
                return unsupported("an OptionCaption that is not a literal on an Enum control");
            };
            if !rec_bound {
                return unsupported("OptionCaption on an Enum control bound to a variable (not pinned)");
            }
            return Ok(Some((unquote(v).split(',').map(str::to_string).collect(), true)));
        }
        let o = &engine.program.objects[id as usize];
        let shown: Vec<&str> = o
            .enum_values
            .iter()
            .map(|(v, name)| {
                o.enum_captions
                    .iter()
                    .find(|(c, _)| c == v)
                    .map_or(name.as_str(), |(_, c)| c.as_str())
            })
            .collect();
        if !shown.iter().any(|c| c.contains(',')) {
            return Ok(None);
        }
        if !rec_bound {
            return unsupported("an Enum control bound to a variable whose captions hold a comma (not pinned)");
        }
        Ok(Some((shown.join(",").split(',').map(str::to_string).collect(), false)))
    }

    /// The text an Enum control with an option list ([`Self::enum_option_list`]) shows for `ordinal`.
    fn enum_list_text(&self, id: u32, ordinal: i32, list: &[String], from_control: bool) -> Result<String, Signal> {
        let engine = self.engine();
        let at = engine.program.objects[id as usize]
            .enum_values
            .iter()
            .position(|(v, _)| *v == ordinal);
        match at.and_then(|p| list.get(p)) {
            // An empty OptionCaption entry shows the ordinal (corpus:"Test Page Enum Field Tests"/Enum_SparseOrdinals_PageOptionCaption).
            Some(e) if e.is_empty() && from_control => Ok(ordinal.to_string()),
            Some(e) if e.is_empty() => unsupported("an empty entry of an Enum's comma-split captions (not pinned)"),
            Some(e) => Ok(e.clone()),
            None => unsupported("an Enum value past the end of its control's option list (not pinned)"),
        }
    }

    /// The places a decimal control with `AutoFormatType` 1, 2, 4 or 5 shows (corpus format-evaluate/autoformat/PWAutoFormatTypes.al,
    /// BC 27.5; the setup does not matter in any of the three setups probed, so General Ledger Setup is not read):
    /// 1 and 4 are amounts, 2 and 5 unit amounts. A blank expression gives 2:2 for an amount and 2:5 for a unit
    /// amount (:98-175). A currency code that exists gives the currency's "Amount Decimal Places" or
    /// "Unit-Amount Decimal Places" (:177-195), both empty gives 2:2 (:197-217), and a code that is no
    /// currency gives the places of General Ledger Setup: 2:5 for all four under a setup of 2:5 and 2:5 (:263-290), 2:2 for
    /// an amount and 2:5 for a unit amount under 2:2 and 2:5 (corpus:"LT QI Table Field AutoFormat"/QI_TableFieldExpression_Card_ShowCurrencyNever
    /// `nocur_t1` 1,234.57, `nocur_t2` 1,234.56789). A currency with only one of the two places empty, and a code that is
    /// no currency without a General Ledger Setup row or with its places empty, are not pinned.
    /// `Format` in code of the field numbered `field_no` of `record`, a Decimal table field whose AutoFormatExpression is an expression: BC
    /// applies the field's AutoFormat outside a page too (corpus:"LT QI Table Field AutoFormat"/QI_TableFieldExpression_FormatInCode
    /// QI_TableFieldExpression_FormatInCode: a field of the row for types 1 and 2, the places of its currency; a procedure for
    /// type 10, the precision of the format it answers). Types 4 and 5 with a field of the row, 1 and 2 with a constant
    /// currency code, and 2, 4 and 5 without an expression are pinned by corpus:"LT SA UA Tests"
    /// (1 and 4 amounts, 2 and 5 unit amounts). The lowering sends only those shapes here.
    pub(crate) fn auto_format_field_places_of(&mut self, record: &Value, field_no: usize) -> Result<String, Signal> {
        let Value::Record(rec) = record else {
            return unsupported("Format of an AutoFormat field of something that is no record");
        };
        let engine = self.engine();
        let table = rec.borrow().table as usize;
        let Some(f) = engine.program.objects[table]
            .table
            .as_ref()
            .and_then(|t| t.fields.iter().find(|f| f.id as usize == field_no))
            .cloned()
        else {
            return unsupported("Format of an AutoFormat field the table does not have");
        };
        if let Some(why) = f.auto_format_refusal.clone() {
            return unsupported(why);
        }
        let kind = f
            .properties
            .iter()
            .find(|(k, _)| k.eq_ignore_ascii_case("AutoFormatType"))
            .map(|(_, v)| v.trim().to_string())
            .unwrap_or_default();
        if kind == "11" {
            return self.auto_format_type11_string(&f, rec);
        }
        // No currency (no expression, or one that gives a blank code): the places of General Ledger Setup, run only while it holds
        // the places the probe measured (2:2 for an amount, 2:5 for a unit amount; corpus:"LT SA UA Tests" SetSetup). Under other
        // places BC keeps the setup it read first in the session (the file's header), which is not modelled.
        let unit = matches!(kind.as_str(), "2" | "5");
        let measured = if unit { (2, 5) } else { (2, 2) };
        let setup_measured = |this: &mut Self, why: &str| -> Result<String, Signal> {
            let places = this.setup_places(unit, "")?;
            if places != measured {
                return unsupported(format!(
                    "Format of field {} with AutoFormatType {kind} and {why} under General Ledger Setup places {}:{} (only {}:{} is measured)",
                    f.name, places.0, places.1, measured.0, measured.1
                ));
            }
            Ok(format!("{}:{}", measured.0, measured.1))
        };
        let Some(text) = f
            .properties
            .iter()
            .find(|(k, _)| k.eq_ignore_ascii_case("AutoFormatExpression"))
            .map(|(_, v)| v.trim().to_string())
        else {
            return setup_measured(self, "no AutoFormatExpression");
        };
        // A constant currency code (a text literal) of an amount or unit amount: that currency's places (corpus:"LT SA UA Tests"
        // `A1Lit`, `A2Lit`).
        if matches!(kind.as_str(), "1" | "2" | "4" | "5")
            && text.len() > 2
            && text.starts_with('\'')
            && text.ends_with('\'')
        {
            let code = text[1..text.len() - 1].replace("''", "'");
            // Types 4 and 5 with a code that is no currency take the places of an amount and a unit amount: `GBP` gives
            // `1,234.57` and `1,234.56789` (format-evaluate/AxFillerBuilderAutoFormat.al:193-260). A currency that
            // exists is not pinned for them.
            if matches!(kind.as_str(), "4" | "5") && self.currency_row_exists(&code)? {
                return unsupported(format!(
                    "Format of field {} with AutoFormatType {kind} and the existing currency `{code}` (not pinned)",
                    f.name
                ));
            }
            let (min, max) = self.auto_format_places(&kind, &code)?;
            return Ok(format!("{min}:{max}"));
        }
        // A procedure of the table under types 1 and 2: BC calls it once per Format (StrSubstNo and Format(x, 0, n) too) on the
        // formatted record itself, a local one too; the record variable's table globals keep their values between calls, and
        // an error in it is the error of the Format (corpus:"LT Y17 AF Procedure"/AF_Proc_T1_Header, corpus:"LT Y17 AF Procedure"/AF_Proc_T2_Header, corpus:"LT Y17 AF Procedure"/AF_Proc_T2_LocalProcedure, corpus:"LT Y17 AF Procedure"/AF_Proc_T1_SetupCached,
        // corpus:"LT Y17 AF Procedure"/AF_Proc_StrSubstNo, corpus:"LT Y17 AF Procedure"/AF_Proc_Error).
        let procedure = !is_field_reference(&text) && text.contains('(');
        let pinned = match kind.as_str() {
            "1" | "2" => is_field_reference(&text) || procedure,
            "4" | "5" => is_field_reference(&text),
            "10" => procedure,
            _ => false,
        };
        if !pinned {
            return unsupported(format!(
                "Format in code of field {} with AutoFormatType {kind} and the AutoFormatExpression `{text}` (only a field of the row for types 1, 2, 4 and 5 and a procedure for types 1, 2 and 10 are pinned)",
                f.name
            ));
        }
        let Some((object, routine)) = f.auto_format_expression else {
            return unsupported(format!(
                "Format of field {} whose AutoFormatExpression is an expression that did not compile",
                f.name
            ));
        };
        let on = if procedure && kind != "10" {
            rec.clone()
        } else {
            Rc::new(RefCell::new(rec.borrow().working_copy()))
        };
        let expr = match self.call_on_record(object, routine, on, None, Vec::new())?.0 {
            Value::Text(t) | Value::Code(t) => t.into_string(),
            other => {
                return unsupported(format!(
                    "the AutoFormatExpression of field {} gave a {}",
                    f.name,
                    other.describe()
                ));
            }
        };
        if kind != "10" && expr.trim().is_empty() {
            return setup_measured(self, "a blank currency code");
        }
        let (min, max) = if kind == "10" {
            match pagefmt::parse_precision(&expr) {
                Some(p) => p,
                None => {
                    return unsupported(format!(
                        "Format of field {} whose AutoFormatExpression of type 10 gave `{expr}` (only a precision is pinned)",
                        f.name
                    ));
                }
            }
        } else {
            self.auto_format_places(&kind, &expr)?
        };
        Ok(format!("{min}:{max}"))
    }

    /// Whether the Currency table (4) holds a row of the code `code`; `true` when that cannot be told, so a caller refuses.
    fn currency_row_exists(&mut self, code: &str) -> Result<bool, Signal> {
        let engine = self.engine();
        let Some(oi) = engine
            .program
            .objects
            .heads()
            .iter()
            .position(|o| o.id == Some(4) && o.table.is_some())
        else {
            return Ok(true);
        };
        let Some(t) = engine.tables[oi].clone() else {
            return Ok(true);
        };
        let Ok(key) = ops::convert(Value::Text(code.to_string().into()), &t.fields[0].ty) else {
            return Ok(true);
        };
        let row = self
            .store
            .get(&self.cx, &t, &[key])
            .map_err(|e| Signal::unsupported(format!("store error {e}")))?;
        Ok(row.is_some())
    }

    pub(super) fn auto_format_places(&mut self, kind: &str, expr: &str) -> Result<(u32, u32), Signal> {
        let unit = matches!(kind, "2" | "5");
        if expr.trim().is_empty() {
            return Ok(if unit { (2, 5) } else { (2, 2) });
        }
        let engine = self.engine();
        let Some(oi) = engine
            .program
            .objects
            .heads()
            .iter()
            .position(|o| o.id == Some(4) && o.table.is_some())
        else {
            return unsupported(format!(
                "AutoFormatType {kind} with the currency `{expr}`: the Currency table is not in the program (not pinned)"
            ));
        };
        let Some(t) = engine.tables[oi].clone() else {
            return unsupported("AutoFormatType with a currency: the Currency table did not compile");
        };
        let field = |name: &str| t.fields.iter().position(|f| f.name.eq_ignore_ascii_case(name));
        let (Some(amount_at), Some(unit_at)) = (field("Amount Decimal Places"), field("Unit-Amount Decimal Places"))
        else {
            return unsupported("AutoFormatType with a currency: the Currency table has no decimal places fields");
        };
        let row = match ops::convert(Value::Text(expr.to_string().into()), &t.fields[0].ty) {
            Ok(key) => self
                .store
                .get(&self.cx, &t, &[key])
                .map_err(|e| Signal::unsupported(format!("store error {e}")))?,
            Err(_) => None,
        };
        let Some(row) = row else {
            return self.setup_places(unit, expr);
        };
        let text = |at: usize| {
            al_builtins::native::text_of(&row[at])
                .unwrap_or_default()
                .trim()
                .to_string()
        };
        let (amount, unit_places) = (text(amount_at), text(unit_at));
        let wanted = if unit { unit_places } else { amount };
        // An empty places field of the currency shows two places, whatever the places of General Ledger Setup are, whether the other
        // field is empty or not (corpus:"LT P166 AutoFormat" Currency_AmountPlacesOnly_DefaultSetup,
        // _UnitPlacesOnly_DefaultSetup, and the _OtherSetup twins).
        if wanted.is_empty() {
            return Ok((2, 2));
        }
        match pagefmt::parse_decimal_places(&wanted) {
            // Fewer places allowed than required shows the allowed ones: `2:0` gives `111` and `1,235`
            // (corpus:"LT P166 AutoFormat" Currency_ZeroAndMixedPlaces, `mixed_*_t2`).
            Some((min, max)) => Ok((min.min(max), max)),
            _ => unsupported(format!(
                "AutoFormatType {kind} with the currency `{expr}`, whose places are `{wanted}` (not pinned)"
            )),
        }
    }

    /// The places of General Ledger Setup (table 98) for an amount or a unit amount whose currency code `expr` is no
    /// currency (see [`Self::auto_format_places`]). A missing table, row or empty places are refused.
    fn setup_places(&mut self, unit: bool, expr: &str) -> Result<(u32, u32), Signal> {
        let refused = |why: &str| {
            unsupported(format!(
                "AutoFormatType with the currency `{expr}`, which is no currency: {why} (not pinned)"
            ))
        };
        let engine = self.engine();
        let Some(oi) = engine
            .program
            .objects
            .heads()
            .iter()
            .position(|o| o.id == Some(98) && o.table.is_some())
        else {
            return refused("the General Ledger Setup table is not in the program");
        };
        let Some(t) = engine.tables[oi].clone() else {
            return refused("the General Ledger Setup table did not compile");
        };
        let name = if unit {
            "Unit-Amount Decimal Places"
        } else {
            "Amount Decimal Places"
        };
        let Some(at) = t.fields.iter().position(|f| f.name.eq_ignore_ascii_case(name)) else {
            return refused("General Ledger Setup has no decimal places fields");
        };
        let Ok(key) = ops::convert(Value::Text(String::new().into()), &t.fields[0].ty) else {
            return refused("the key of General Ledger Setup is not a text");
        };
        let row = self
            .store
            .get(&self.cx, &t, &[key])
            .map_err(|e| Signal::unsupported(format!("store error {e}")))?;
        let Some(row) = row else {
            return refused("General Ledger Setup has no row");
        };
        let wanted = al_builtins::native::text_of(&row[at])
            .unwrap_or_default()
            .trim()
            .to_string();
        match pagefmt::parse_decimal_places(&wanted) {
            Some(p) if !wanted.is_empty() => Ok(p),
            _ => refused(&format!("General Ledger Setup's {name} is `{wanted}`")),
        }
    }

    pub(super) fn control_text(&mut self, st: &St, idx: usize, v: &Value) -> Result<String, Signal> {
        self.control_text_for(st, idx, v, ControlRead::Other)
    }

    /// [`Session::control_text`] for the read `read`.
    pub(super) fn control_text_for(
        &mut self,
        st: &St,
        idx: usize,
        v: &Value,
        read: ControlRead,
    ) -> Result<String, Signal> {
        // Rendered content is shown only to `TestField.Value()`: every other reader of a control's text compares, parses or prints it.
        self.rendered_text_shows(st, idx, v, read)?;
        // A placeholder's size shows its digits (ADR-040 amendment 2026-11-12b, point 4).
        al_builtins::placeholder_output::size_read(v, "a page control showing the value")?;
        // A Media control shows the id of its media, a MediaSet control the id of the first media
        // of its set; lowercase, no braces, empty when there is none
        // (the file header of corpus:"TPF Tests", corpus:"TPF Tests"/Value_Media_NoMedia, corpus:"TPF Media Filled Tests").
        if let (Some(RtType::Library(n)), Value::Guid(id)) = (self.control_type(st, idx, v), v) {
            let shown = if n.eq_ignore_ascii_case("Media") {
                Some(*id)
            } else if n.eq_ignore_ascii_case("MediaSet") {
                self.media.sets.borrow().get(id).and_then(|m| m.first().copied())
            } else {
                None
            };
            if n.eq_ignore_ascii_case("Media") || n.eq_ignore_ascii_case("MediaSet") {
                return Ok(match shown {
                    Some(g) if g != [0; 16] => al_builtins::pagefmt::guid_text(&g)
                        .trim_matches(['{', '}'])
                        .to_lowercase(),
                    _ => String::new(),
                });
            }
        }
        if let Value::Library(name, _) = v {
            return unsupported(format!("control text of a {name} value"));
        }
        // A control with HideValue = true shows no value (corpus:"PA Page Handler Contracts":
        // TestPage_Members_ShowMandatoryHideValue_Defaults, `hidevalue_field_value` is empty).
        {
            let engine = self.engine();
            // A label keeps showing its caption (corpus:"LT P119 HideValue Tests"/P119_HideValue `label-value`).
            let is_label = matches!(page_of(&engine, st).controls[idx].binding, ir::Binding::Caption);
            // HideValue may name a variable: `HideValue = HideName` set in OnAfterGetRecord hides the value of that row
            // (corpus:"LT P119 HideValue Tests"/P119_HideValue `name-value`).
            if !is_label
                && page_of(&engine, st).controls[idx].prop("hidevalue").is_some()
                && self.prop_bool_now(st, idx, "hidevalue", false)?
            {
                return Ok(String::new());
            }
        }
        let f = self.control_format_for(st, idx, read)?;
        let engine = self.engine();
        let caption = move |id: u32, ordinal: i32| {
            let o = &engine.program.objects[id as usize];
            o.enum_captions
                .iter()
                .find(|(v, _)| *v == ordinal)
                .or_else(|| o.enum_values.iter().find(|(v, _)| *v == ordinal))
                .map(|(_, c)| c.clone())
                .unwrap_or_else(|| ordinal.to_string())
        };
        let mut listed = None;
        if let Value::Enum(id, ordinal) = v {
            self.note_enum(*id);
            if let Some(why) = self.enum_ml_unpinned(*id, Some(*ordinal), "the Value of an enum control") {
                return unsupported(why);
            }
            if let Some((list, from_control)) = self.enum_option_list(st, idx, *id)? {
                listed = Some(self.enum_list_text(*id, *ordinal, &list, from_control)?);
            }
        }
        let mut text = match listed {
            Some(t) => t,
            None => pagefmt::control_text(v, &f, &caption),
        };
        // ExtendedDatatype = Ratio shows a percentage: zero is `0%` (corpus:"LT P119 Fields Tests"/P119_FieldState); another
        // value is not pinned.
        {
            let ext = self
                .control_field(st, idx)
                .and_then(|fl| {
                    fl.properties
                        .iter()
                        .find(|(k, _)| k.eq_ignore_ascii_case("ExtendedDatatype"))
                        .map(|(_, v)| v.clone())
                })
                .or_else(
                    || match page_of(&self.engine(), st).controls[idx].prop("extendeddatatype") {
                        Some(ir::PropVal::Lit(l)) => Some(l.clone()),
                        _ => None,
                    },
                );
            // ExtendedDatatype = Masked shows ten bullets for any text that is not empty, whatever its length, on a field (Text or
            // Code, the property on the page or on the table field) and on a page variable; the empty text shows empty
            // (corpus:"LT Y72 Masked Short Text" header, Masked_LengthSweep_Field, Masked_PageVariable_Short;
            // corpus:"LT P119 Fields Tests"/P119_SetValues `secret`).
            if ext.as_ref().is_some_and(|e| e.trim().eq_ignore_ascii_case("masked"))
                && let Value::Text(t) | Value::Code(t) = v
                && !t.is_empty()
            {
                text = "\u{2022}".repeat(10);
            }
            if ext.is_some_and(|e| e.trim().eq_ignore_ascii_case("ratio")) {
                match v {
                    Value::Decimal(d) if d.is_zero() => text = "0%".to_string(),
                    Value::Decimal(_) => {
                        return unsupported("a Ratio control that shows a value other than zero (not pinned)");
                    }
                    _ => {}
                }
            }
        }
        // A DateTime control writes a plain space before AM / PM on every version (the corpus re-pinned it for the newer
        // service image: corpus:"LT P82 TestField" `dt-value`, pages/parts/
        // corpus:"LT P106 TestField AsDateTime"/P106_AsDateTime_Values; the older pin with a narrow no-break space is gone).
        Ok(self.line_breaks_shown(st, idx, v, read, text))
    }

    /// The type of the value a control holds.
    pub(super) fn control_type(&self, st: &St, idx: usize, v: &Value) -> Option<RtType> {
        if let Some(f) = self.control_field(st, idx) {
            return Some(f.ty);
        }
        let engine = self.engine();
        let ctl = &page_of(&engine, st).controls[idx];
        if let Some((slot, owner)) = ctl.binding.var_slot(ctl.owner) {
            let object = owner.unwrap_or(st.borrow().object as usize);
            return Some(engine.program.objects[object].globals[slot].ty.clone());
        }
        // A control bound to an expression has the type of the value the expression gives now (its routine returns a
        // Variant); only the plain kinds, and only when the expression can be written.
        if matches!(ctl.binding, ir::Binding::Expr(_))
            && ctl.trigger("__sourceset").is_some()
            && (self.has_source(st) || self.is_request_page(st))
        {
            return match v {
                Value::Decimal(_) => Some(RtType::Decimal),
                Value::Integer(_) => Some(RtType::Integer),
                Value::BigInteger(_) => Some(RtType::BigInteger),
                Value::Boolean(_) => Some(RtType::Boolean),
                Value::Date(..) => Some(RtType::Date),
                Value::Text(_) => Some(RtType::Text(None)),
                Value::Code(_) => Some(RtType::Code(None)),
                _ => None,
            };
        }
        None
    }

    /// corpus:"TPD Dec Tests"/TestPageField_AssertEquals_WrongDecimalOverOneThousand_Fails, corpus:"PVN Variable Control Tests"/PageVariableControl_AssertEquals_Mismatch_NamesTheControl:
    /// `AssertEquals for Field: <control> Expected = '<expected>', Actual = '<actual>'`.
    pub(super) fn control_assert_equals(&mut self, st: &St, idx: usize, args: &mut [Value]) -> Result<Value, Signal> {
        let actual = self.control_value(st, idx)?;
        let no_row = self.shows_no_row(st, idx) && !self.emptied_list_shows_value(st, idx);
        let actual_text = if no_row || self.failed_step_reads_blank(st, idx) || self.no_row_reads_blank(st, idx) {
            String::new()
        } else {
            self.control_text_for(st, idx, &actual, ControlRead::AssertEquals)?
        };
        let expected = args.first().cloned().unwrap_or(Value::Null);
        let refused_option = match &expected {
            Value::Text(_) | Value::Code(_) => self.request_refused_option_text(st, idx, &actual),
            _ => None,
        };
        let actual_text = refused_option.unwrap_or(actual_text);
        // A text is compared as written; any other value is converted to the field's type and
        // spelled through the control (corpus:"TPF Tests").
        let expected_text = match &expected {
            Value::Text(t) | Value::Code(t) => t.clone(),
            other => {
                let converted = match self.control_type(st, idx, &actual) {
                    Some(RtType::Text(_) | RtType::Code(_)) if matches!(other, Value::Enum(..)) => {
                        return unsupported(
                            "AssertEquals of an Enum on a text control (how BC writes it is not pinned)",
                        );
                    }
                    // A number on a Text or Code control is spelled and compared with the control's text: an Integer in plain digits
                    // (corpus:"LT N582 Test Page Edges"/N582_AssertEquals_NumberOnTextControl_Integer: 10, 1234567, -5, -1234; '1,234,567' differs), a Decimal as Format shows it, with
                    // group separators from 1000 on and no trailing zeros (same file corpus:"LT N582 Test Page Edges"/N582_AssertEquals_NumberOnTextControl_Decimal, corpus:"LT N582 Test Page Edges"/N582_Editable_FlowFieldNotEditable: 1,000, 1,234.5, -1,234.5, 999.99, 1.5, 0), and
                    // 0, 5, 6, BigInteger 5, Decimal 5.5 and 5.0 against '5.5', '5', '05' (testpage/
                    // corpus:"LT TAO Tests"/AssertEquals_TextControl_NumbersAndText, AssertEquals_CodeControl_NumbersAndText). A BigInteger
                    // outside 0 to 9 is not pinned. A Boolean goes through ops::convert (pinned in the same tests).
                    Some(RtType::Text(_) | RtType::Code(_))
                        if matches!(other, Value::Integer(_) | Value::BigInteger(_) | Value::Decimal(_)) =>
                    {
                        match other {
                            Value::Integer(n) => Value::Text(n.to_string().into()),
                            Value::BigInteger(n) => {
                                if !(0..10).contains(n) {
                                    al_builtins::assumptions::assume(
                                        al_builtins::assumptions::Assumption::TestPageAssertEqualsIntegerOnTextControl,
                                    );
                                }
                                Value::Text(n.to_string().into())
                            }
                            Value::Decimal(d) => Value::Text(
                                al_builtins::format::try_format(&Value::Decimal(d.normalize()), 0, 0, self)
                                    .map_err(Signal::unsupported)?
                                    .into(),
                            ),
                            _ => unreachable!(),
                        }
                    }
                    Some(rt) => ops::convert(other.clone(), &rt)?,
                    None => other.clone(),
                };
                self.control_text(st, idx, &converted)?.into()
            }
        };
        // A text on a Code control is compared in upper case: 'abc' against 'ABC' passes
        // (corpus:"LT TAO Tests"/AssertEquals_CodeControl_NumbersAndText). The error shows the expected
        // text as written ('Wrong' against an empty Code control, corpus:"RPN Request Page Control Name"/PrecompiledReportExtension_TextControl_AssertEquals_Mismatch_NamesTheControl, corpus:"RPN Request Page Control Name"/Ext5803Handler).
        let on_code = matches!(&expected, Value::Text(_) | Value::Code(_))
            && matches!(self.control_type(st, idx, &actual), Some(RtType::Code(_)));
        // On a request page control over a variable the letter case counts (`request_code_keeps_case`).
        if expected_text != actual_text
            && !(on_code && expected_text.to_uppercase() == actual_text && !self.request_code_keeps_case(st, idx))
        {
            let engine = self.engine();
            let name = page_of(&engine, st).controls[idx].name.clone();
            // corpus:"LT PnG Temp Control"/AssertEqualsThroughTheControls and corpus:"LT P82 TestField":
            // the error code is TestAssertEquals.
            return Err(error_code(
                format!("AssertEquals for Field: {name} Expected = '{expected_text}', Actual = '{actual_text}'"),
                "TestAssertEquals",
            ));
        }
        Ok(Value::Null)
    }

    /// The control's caption: its own `CaptionClass` or `Caption`, else the source field's `CaptionClass` or `Caption`,
    /// else its name.
    pub(super) fn control_caption(&mut self, st: &St, idx: usize) -> Result<String, Signal> {
        let engine = self.engine();
        let ctl = &page_of(&engine, st).controls[idx];
        match self.control_caption_translation(st, idx)? {
            super::caption_translation::ControlCaption::Text(t) => return Ok(t),
            super::caption_translation::ControlCaption::Source => {}
            super::caption_translation::ControlCaption::Legacy => {
                if let Some(why) = self.control_caption_refusal(st, idx) {
                    return unsupported(why);
                }
            }
        }
        // CaptionClass `3,<text>` is a caption the platform resolves to <text>
        // (corpus:"AFT Expression Timing Tests", WorkingCaptionClass_OpensAndReadsItsCaption).
        let class = match ctl.prop("captionclass") {
            Some(ir::PropVal::Lit(c)) => Some(unquote(c)),
            Some(routine) => match self.prop_routine_value(st, idx, routine)? {
                Some(v) => {
                    Self::refuse_rendered_caption_class(&v)?;
                    match v {
                        Value::Text(t) | Value::Code(t) => Some(t.into_string()),
                        _ => None,
                    }
                }
                None => None,
            },
            None => None,
        };
        if let Some(c) = class {
            // The page resolved it when it filled; a read takes that caption and raises no event
            // (corpus:"W2 Caption Tests"/ClaimedArea_CaptionReadTwice claimed, corpus:"W2 Caption Tests"/UnclaimedArea_CaptionReadTwice unclaimed, corpus:"W2 Caption Tests"/ExpressionFromPageVariable_FollowsTheVariable an expression).
            let cached = st
                .borrow()
                .control_captions
                .iter()
                .find(|(i, t, _)| *i == idx && *t == c)
                .map(|(_, _, caption)| caption.clone());
            if let Some(caption) = cached {
                if let Some((_, why)) = st.borrow().caption_refusals.iter().find(|(i, _)| *i == idx) {
                    return unsupported(why.clone());
                }
                return Ok(caption);
            }
            // A class text that changed since the page last filled: whether BC resolves it at the read is not pinned.
            if raises_resolve(&c) && st.borrow().control_captions.iter().any(|(i, _, _)| *i == idx) {
                return unsupported(
                    "Caption() of a CaptionClass expression that changed since the page filled (whether BC resolves it again is not pinned)",
                );
            }
            return self.caption_class_text_for(st, idx, &c);
        }
        self.control_caption_plain(st, idx)
    }

    /// The control's caption with no CaptionClass of its own: its `Caption`, else the source field's `CaptionClass` or
    /// `Caption`, else its name.
    pub(super) fn control_caption_plain(&mut self, st: &St, idx: usize) -> Result<String, Signal> {
        let engine = self.engine();
        let ctl = &page_of(&engine, st).controls[idx];
        let own_caption = match ctl.prop("caption") {
            Some(ir::PropVal::Lit(c)) => Some(unquote(c)),
            _ => None,
        };
        let field = self.control_field(st, idx);
        let field_prop = |n: &str| {
            field.as_ref().and_then(|f| {
                f.properties
                    .iter()
                    .find(|(k, _)| k.eq_ignore_ascii_case(n))
                    .map(|(_, v)| unquote(v))
            })
        };
        // The source field's CaptionClass beats its Caption (pages/extensions/TableExtCaptionClass.al:69). A literal one the open
        // resolved is read from the session's translations (`own_area_caption.rs`); on other pages it is resolved at the first
        // read. Whether a Caption on the control beats it is not pinned.
        if let Some(why) = field.as_ref().and_then(|f| f.caption_class_refusal.clone()) {
            return unsupported(why);
        }
        // A CaptionClass of the source field that is an expression ran when the page filled (`fill_field_caption_expressions`);
        // the read takes that caption and runs nothing (record/captions/QdCaptionClassAreas.al:422-481
        // Page_ControlCaptions, `exprId_again`; pages/extensions/TableExtCaptionClass.al:124-149).
        if let Some(raw) = field.as_ref().and_then(|f| {
            f.properties
                .iter()
                .find(|(k, _)| k.eq_ignore_ascii_case("captionclass"))
                .map(|(_, v)| v.trim().to_string())
        }) {
            if crate::recmeta::string_literal(&raw).is_none() {
                if own_caption.is_some() {
                    return unsupported(
                        "a control Caption over its source field's CaptionClass (which one BC shows is not pinned)",
                    );
                }
                let filled = st.borrow().field_captions.iter().find(|(i, ..)| *i == idx).cloned();
                return match filled {
                    Some((_, caption, own_area)) => {
                        if own_area {
                            let name = field.as_ref().map_or(ctl.name.as_str(), |f| f.name.as_str());
                            self.refuse_own_area_expression_read(st, name)?;
                        }
                        Ok(caption)
                    }
                    None => unsupported(
                        "Caption() of a control over a field whose CaptionClass is an expression, before the page filled a row",
                    ),
                };
            }
        }
        if let Some(c) = field_prop("captionclass") {
            if own_caption.is_some() {
                return unsupported(
                    "a control Caption over its source field's CaptionClass (which one BC shows is not pinned)",
                );
            }
            if raises_resolve(&c) {
                if let Some(caption) = self.literal_field_caption_after_open(st, &c) {
                    return caption;
                }
                return self.read_literal_field_caption(st, idx, c);
            }
            return self.caption_class_text(st, &c);
        }
        if let Some(c) = own_caption {
            return Ok(c);
        }
        if let Some(c) = field_prop("caption") {
            return Ok(c);
        }
        if let Some(f) = field {
            return Ok(f.name);
        }
        Ok(ctl.name.clone())
    }

    /// Resolve a control's CaptionClass as the page fills and keep the caption for `Caption()`. A class text the control
    /// already resolved raises no event again: after a SetValue only the expression whose text changed is resolved
    /// (corpus:"W2 Caption Tests"/OpenPage_WhatTheEventSees at open, corpus:"W2 Caption Tests"/ExpressionFromPageVariable_FollowsTheVariable after SetValue).
    pub(super) fn fill_caption_class(&mut self, st: &St, idx: usize, text: &str) -> Result<(), Signal> {
        if st
            .borrow()
            .control_captions
            .iter()
            .any(|(i, t, _)| *i == idx && t == text)
        {
            // A later fill with the same class text keeps the caption and raises no OnResolveCaptionClass: the session keeps
            // what it translated (types/PSCaptionClass.al:94-115; corpus:"W2 Caption Tests"/ExpressionFromPageVariable_FollowsTheVariable pins that a changed text is
            // resolved again).
            return Ok(());
        }
        let (caption, unknown) = self.caption_class_text_deferring_for(st, idx, text)?;
        // A caption whose text the runtime cannot know is refused where the text is read (`control_caption`), unless another
        // app's resolver could have changed state at the open (runner issue 6794).
        if let Some(why) = &unknown {
            if self.foreign_caption_class_subscriber() {
                return unsupported(why.clone());
            }
        }
        let mut s = st.borrow_mut();
        s.control_captions.retain(|(i, _, _)| *i != idx);
        s.control_captions.push((idx, text.to_string(), caption));
        s.caption_refusals.retain(|(i, _)| *i != idx);
        if let Some(why) = unknown {
            s.caption_refusals.push((idx, why));
        }
        Ok(())
    }

    /// After a SetValue the client evaluates the CaptionClass expressions again and resolves the ones whose text changed
    /// (corpus:"W2 Caption Tests"/ExpressionFromPageVariable_FollowsTheVariable, `set_events`).
    pub(super) fn refresh_caption_classes(&mut self, st: &St) -> Result<(), Signal> {
        if !st.borrow().open {
            return Ok(());
        }
        let engine = self.engine();
        let page = page_of(&engine, st);
        for (idx, c) in page.controls.iter().enumerate() {
            let Some(routine @ (ir::PropVal::Routine(_) | ir::PropVal::Ext(..))) = c.prop("captionclass") else {
                continue;
            };
            let v = self.prop_routine_value(st, idx, routine)?;
            if let Some(v) = &v {
                Self::refuse_rendered_caption_class(v)?;
            }
            if let Some(Value::Text(t) | Value::Code(t)) = v {
                if !t.starts_with("3,") {
                    self.fill_caption_class(st, idx, &t)?;
                }
            }
        }
        Ok(())
    }

    /// A boolean control property, evaluated now: a literal, a routine, or `default`.
    pub(super) fn prop_bool_now(&mut self, st: &St, idx: usize, name: &str, default: bool) -> Result<bool, Signal> {
        match self.control_expression_prop(st, idx, name) {
            None => Ok(default),
            Some(ir::PropVal::Lit(v)) => lit_bool(name, &v),
            Some(routine) => match self.prop_routine_value(st, idx, &routine)? {
                Some(v) => ops::truthy(&v),
                None => Ok(default),
            },
        }
    }

    /// The caption of the page: what `CurrPage.Caption := x` set, else its `Caption` property, else the page name. No
    /// translation file changes it (`page_caption_read`).
    pub(super) fn page_caption(&self, st: &Rc<RefCell<PageState>>) -> String {
        if let Some(c) = &st.borrow().caption {
            return c.clone();
        }
        self.declared_page_caption(st.borrow().object as usize)
    }

    /// The caption page `object` declares: its `Caption` property, else the ENU text of its `CaptionML`, else its name.
    pub(super) fn declared_page_caption(&self, object: usize) -> String {
        let engine = self.engine();
        let o = &engine.program.objects[object];
        o.properties
            .iter()
            .find(|(k, _)| k.eq_ignore_ascii_case("Caption"))
            .map(|(_, v)| unquote(v))
            // A page with CaptionML only shows its ENU text (corpus:"LT CapRead ML Tests"/P182b_Ml_BeforeRunAfterRunModal,
            // `[LT ML Caption]` before, during and after the run). A CaptionML without an ENU entry keeps the page name.
            .or_else(|| {
                let (_, v) = o.properties.iter().find(|(k, _)| k.eq_ignore_ascii_case("CaptionML"))?;
                let at = v.to_ascii_uppercase().find("ENU")?;
                let rest = v[at + 3..].trim_start().strip_prefix('=')?.trim_start();
                let rest = rest.strip_prefix('\'')?;
                Some(rest[..rest.find('\'')?].to_string())
            })
            .unwrap_or_else(|| o.name.clone())
    }

    /// The caption of a page with `DataCaptionExpression`: the page caption, ` - ` and the expression's value, evaluated now.
    /// Pinned on a card with a source table, standing on a stored row (corpus:page:"LT P113 Cap Card Expr",
    /// corpus:"LT P113 DataCaption"/P113_DC_DataCaptionExpression, P113_DC_DataCaptionExpression: `P113 Expr - EXPR-Alpha`, after GoToKey `P113 Expr - EXPR-Beta`). A page with
    /// no source table (al-runner issue 6320), a new row, no row, and an expression whose value is empty are not pinned
    /// and are refused. A list, worksheet or list part: `caption_expr_list.rs`.
    fn data_caption_expression_caption(&mut self, st: &St, base: String) -> Result<String, Signal> {
        if self.is_list(st) {
            return self.list_data_caption_expression_caption(st, base);
        }
        if !self.has_source(st) {
            return unsupported("the caption of a page with DataCaptionExpression and no source table (not pinned)");
        }
        {
            let s = st.borrow();
            if s.draft || s.mode == PageMode::New {
                return unsupported("the caption of a page with DataCaptionExpression on a new row (not pinned)");
            }
            if s.cursor == Cursor::None {
                // On no row the caption stands alone, the expression having run or not (corpus:"LT DCE Tests"
                // DCE_RunModal_TableProcedure_Empty `H open cap=LT DCE ctl=`, DCE_TestPage_OpenView_Empty).
                if self.card_with_data_caption_expression(st) {
                    return Ok(base);
                }
                return unsupported("the caption of a page with DataCaptionExpression and no row (not pinned)");
            }
        }
        // A card shows what the expression returned when the row arrived, and does not run it again
        // (DataCaptionExprOrder.al DCE_RunModal_TableProcedure_Rows: no `DC` between `OnAfterGetCurrRecord` and `H open`). The
        // caption has its trailing blanks cut (DCE_RunModal_NoFilter_Rows `cap=LT DCE - Cap ctl=`).
        let kept = st.borrow().data_caption_value.clone();
        if let Some(value) = kept {
            return Ok(format!("{base} - {value}").trim_end().to_string());
        }
        let value = self.data_caption_expression_value(st)?;
        if value.is_empty() {
            return unsupported("the caption of a page with DataCaptionExpression whose value is empty (not pinned)");
        }
        Ok(format!("{base} - {value}"))
    }

    /// The caption a TestPage shows: the page caption, then ` - ` and the values of the data caption fields of the row, joined
    /// by ` ∙ `, empty ones left out; a new record has `New - ` in front. A list shows its caption alone. The fields are the
    /// page's `DataCaptionFields` when it names some, else the table's. Pinned by pages/run-modal/
    /// corpus:"LT P113 DataCaption" (P113_DC_CardCaption, _CardNewRecord, _PageLevelDataCaptionFields, _EmptyDataCaptionFields, _ListCaption,
    /// _EmptyTable). A `DataCaptionExpression` is refused: the expression is not evaluated here.
    pub(super) fn test_page_caption(&mut self, st: &St) -> Result<String, Signal> {
        let caption = self.test_page_caption_from(st, true)?;
        // The stored row a Create action shows keeps `New - ` in front, on a list too, but not on a NavigatePage or a
        // StandardDialog (assumption run-page-mode-create-insert-off-first-row).
        let dialog = self.engine.object_facts[st.borrow().object as usize]
            .page_type
            .as_ref()
            .is_some_and(|t| super::dialog_open::DIALOGS.contains(t));
        Ok(match st.borrow().create_shown_row && !dialog {
            true => format!("New - {caption}"),
            false => caption,
        })
    }

    /// [`Self::test_page_caption`] without the prefix of a Create action; `extensions` false leaves out the caption the
    /// extensions of the page give it.
    pub(super) fn test_page_caption_from(&mut self, st: &St, extensions: bool) -> Result<String, Signal> {
        self.refuse_kept_open_caption(st)?;
        self.caption_setting_read(st)?;
        let object = st.borrow().object as usize;
        let assigned = st.borrow().caption.is_some();
        // An assigned caption stands, so the extensions' caption is not read (and leaves no assumption).
        let extended = (extensions && !assigned)
            .then(|| self.extension_caption_shown(object, &self.page_caption(st)))
            .flatten();
        let base = match &extended {
            Some(c) => c.clone(),
            None => self.page_caption_read(st),
        };
        let engine = self.engine();
        // A caption a translation file of the page's app could change in the language in force (ADR-053 step 1).
        if !assigned && extended.is_none() {
            if let Some(why) = self.page_caption_refusal(st) {
                return unsupported(why);
            }
        }
        let has_prop = |name: &str| {
            engine.program.objects[object]
                .properties
                .iter()
                .any(|(k, _)| k.eq_ignore_ascii_case(name))
        };
        // A part shows its own caption alone on the shapes `part_caption.rs` measures.
        if let Some(caption) = self.part_caption(st)? {
            return Ok(caption);
        }
        // A request page with a source table shows its caption alone on a stored row, whatever DataCaptionFields or
        // DataCaptionExpression say (corpus:"LT Y Request Page Tests"/SourceTableView_RequestPageRecord_HasTheView, corpus:"LT Y Request Page Tests"/DeleteAllowedModifyAllowed_False_Refuse, corpus:"LT Y Request Page Tests"/DeleteAllowedModifyAllowed_True_Succeed, corpus:"LT Y Request Page Tests"/DataCaptionFields_RequestPage_Caption, corpus:"LT Y Request Page Tests"/DataCaptionExpression_RequestPage_Caption, corpus:"LT Y Request Page Tests"/CardPageIdLinksAllowedPopulateAllFields_RequestPage_Opens, corpus:"LT Y Request Page Tests"/LinksAllowed_True_RequestPage_Opens). On a new
        // row it is not pinned.
        if self.is_request_page(st) {
            if st.borrow().draft {
                return unsupported("the caption of a request page on a new row (not pinned)");
            }
            return Ok(base);
        }
        // The caption of an API page is not pinned: real BC shows the page name alone (corpus:"LT U Page Props Tests"
        // ApiPage_PartAndReadOnlyIntent `page_caption = LT U Api Page`), where the data caption fields would add the key.
        if matches!(
            &self.engine.object_facts[object].page_type,
            Some(al_ir::PageType::Other(t)) if t == "api"
        ) {
            return unsupported("the caption of an API page (not pinned)");
        }
        // A DataCaptionExpression a page extension sets is not pinned (the corpus pins the page's own); the caption was shown
        // without it before, which is wrong on real BC (corpus:"LT U Page Props Tests" PageExt_PageLevel_Editable_And_DataCaptionExpression).
        if !has_prop("DataCaptionExpression") && effective_prop(&engine, object, "DataCaptionExpression")?.is_some() {
            return unsupported("the caption of a page whose DataCaptionExpression a page extension sets (not pinned)");
        }
        if let Some(caption) = self.caption_by_page_type(st, &base, has_prop("DataCaptionExpression"))? {
            return Ok(caption);
        }
        if has_prop("DataCaptionExpression") {
            return self.data_caption_expression_caption(st, base);
        }
        // A caption the page assigned still gets the record's values behind it (corpus:"LT P82 CurrPage":
        // Caption_ReadAndAssign: `Changed caption - A`); on no row it stands alone (corpus:"Test Page Caption Tests").
        if !self.has_source(st) {
            return Ok(base);
        }
        // A ListPart page opened by itself reads as a Card on the shapes `listpart_own_caption.rs` measures.
        if let Some(caption) = self.listpart_own_caption(st, &base)? {
            return Ok(caption);
        }
        if self.repeater_dialog_shows_data_caption(st) {
            assume(Assumption::OpenNewDialogFirstRow);
            return self.card_caption(st, base);
        }
        if self.is_list(st) {
            // A list (or worksheet, or list part) adds the one value its record is filtered to on each field the PAGE's
            // DataCaptionFields names, joined by ` ∙ ` (corpus:"LT Y37 Cap Tests"/LT_C313_PageDCF_SetRange `C313
            // Zone List - Z1`, corpus:"LT Y37 Cap Tests"/LT_C313_TwoDCF two fields, corpus:"LT Y37 Cap Tests"/LT_C313_Worksheet_PageDCF_SetRange a worksheet, corpus:"LT Y37 Cap Tests"/LT_C313_FilterGroup filter group 2, corpus:"LT Y37 Cap Tests"/LT_C313_TestPageFilter TestPage.Filter,
            // corpus:"LT Y37 Cap Tests"/LT_C313_PageDCF_FilterKinds `SetFilter('%1')`). A range, a list, a wildcard, `<>` or a blank value adds nothing (corpus:"LT Y37 Cap Tests"/LT_C313_PageDCF_FilterKinds); the
            // table's DataCaptionFields and the primary key do not count on a list (corpus:"LT Y37 Cap Tests"/LT_C313_NoDCF_FilterOnPK1, corpus:"LT Y37 Cap Tests"/LT_C313_TableDCF_SetRange, corpus:"LT Y37 Cap Tests"/LT_C313_Part_LinkOnPK a list part).
            let rec = self.page_rec(st);
            let table = self.table(&rec)?;
            let names = engine.program.objects[object]
                .properties
                .iter()
                .find(|(k, _)| k.eq_ignore_ascii_case("DataCaptionFields"))
                .map(|(_, v)| v.clone())
                .unwrap_or_default();
            let mut parts = Vec::new();
            for name in names
                .split(',')
                .map(|n| n.trim().trim_matches('"'))
                .filter(|n| !n.is_empty())
            {
                let Some(i) = table.fields.iter().position(|f| f.name.eq_ignore_ascii_case(name)) else {
                    return unsupported(format!("DataCaptionFields names `{name}`, not a field of the table"));
                };
                let filters: Vec<al_builtins::filter::FilterExpr> = rec
                    .borrow()
                    .filters
                    .iter()
                    .filter(|f| f.field == i)
                    .map(|f| f.expr.clone())
                    .collect();
                if filters.is_empty() {
                    continue;
                }
                let refused = || {
                    unsupported(
                        "the caption of a list whose record has a filter on a data caption field (not pinned, al-runner issue 5593)",
                    )
                };
                // Pinned on a Code field and on an Option field without OptionCaption (:404 `C313 Kind List - B`). A Date
                // field with one date filtered makes BC's test client fail (:370-391); other types and two filters on the
                // field (in two filter groups) are not pinned.
                let pinned_type = match &table.fields[i].ty {
                    RtType::Code(_) => true,
                    RtType::Option(_) => self.field_property(&table, i, "OptionCaption").is_none(),
                    _ => false,
                };
                if !pinned_type || filters.len() > 1 {
                    return refused();
                }
                let related = engine.program.objects[table.object as usize]
                    .table
                    .as_ref()
                    .and_then(|t| t.fields.get(i))
                    .is_none_or(|f| f.relation);
                let one = match &filters[0] {
                    al_builtins::filter::FilterExpr::Eq(v) => Some(v.clone()),
                    al_builtins::filter::FilterExpr::Range(Some(a), Some(b))
                        if ops::compare(a, b).ok() == Some(std::cmp::Ordering::Equal) =>
                    {
                        Some(a.clone())
                    }
                    _ => None,
                };
                // A field with a TableRelation adds what `related_caption_parts` says; a value no related record has drops the
                // suffix (corpus:"LT Y45 List Caption Relation"/List_Dcf_FilterRefNoMissingRef_Caption), pinned with no other caption field.
                if let (true, Some(v)) = (related, one.as_ref()) {
                    match self.related_caption_parts(&rec, i, v)? {
                        Some(mut more) => parts.append(&mut more),
                        None if names.split(',').filter(|n| !n.trim().is_empty()).count() == 1 => return Ok(base),
                        None => {
                            return unsupported(
                                "the caption of a list filtered to a value no related record has, with another data caption field (not pinned)",
                            );
                        }
                    }
                    continue;
                }
                let text = one
                    .map(|v| pagefmt::control_text(&v, &pagefmt::ControlFormat::default(), &|_, o| o.to_string()))
                    .unwrap_or_default();
                if !text.is_empty() {
                    parts.push(text);
                }
            }
            if parts.is_empty() {
                return Ok(base);
            }
            return Ok(format!("{base} - {}", parts.join(" \u{2219} ")));
        }
        self.card_caption(st, base)
    }

    /// The captions the page type decides for a page over a source table that assigned none (assumption
    /// page-caption-by-page-type): a NavigatePage shows `base` alone; a new record of a List or ListPlus that is not filtered
    /// has `New - ` in front of `base`; a ListPlus that is not filtered shows its stored row as a Card does, whatever its
    /// repeater. `None`: the other rules of `test_page_caption_from` answer.
    fn caption_by_page_type(&mut self, st: &St, base: &str, expression: bool) -> Result<Option<String>, Signal> {
        use al_ir::PageType as T;
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let (cursor, draft, new_record, assigned) = {
            let s = st.borrow();
            (
                s.cursor,
                s.draft,
                s.draft && s.mode == PageMode::New,
                s.caption.is_some(),
            )
        };
        if assigned || !self.has_source(st) {
            return Ok(None);
        }
        let page_type = engine.object_facts[object].page_type.clone();
        if page_type == Some(T::NavigatePage) {
            // Without a row and without an expression the answer is the one it had.
            if cursor != Cursor::None || expression {
                assume(Assumption::PageCaptionByPageType);
            }
            return Ok(Some(base.to_string()));
        }
        if !matches!(page_type, Some(T::List | T::ListPlus)) || !self.page_rec(st).borrow().filters.is_empty() {
            return Ok(None);
        }
        let plus = page_type == Some(T::ListPlus);
        let names_fields = effective_prop(&engine, object, "DataCaptionFields")?.is_some();
        if new_record && (plus || (!expression && !names_fields)) {
            assume(Assumption::PageCaptionByPageType);
            return Ok(Some(format!("New - {base}")));
        }
        if plus && !expression && !draft && cursor == Cursor::Row {
            assume(Assumption::PageCaptionByPageType);
            return self.card_caption(st, base.to_string()).map(Some);
        }
        Ok(None)
    }

    /// The caption of a page that is no list (`test_page_caption`): `base`, then ` - ` and the values of the data caption fields
    /// of the row, joined by ` ∙ `, empty ones left out; a new record has `New - ` in front.
    pub(super) fn card_caption(&mut self, st: &St, base: String) -> Result<String, Signal> {
        let (cursor, draft) = {
            let s = st.borrow();
            // A held dialog shows no row (`dialog_open.rs`, cells Try_Link_Err, Try_Link_Get).
            let cursor = if s.held_dialog { Cursor::None } else { s.cursor };
            (cursor, s.draft || s.mode == PageMode::New)
        };
        if cursor == Cursor::None {
            return Ok(base);
        }
        let caption = self.row_caption(st, base)?;
        if !draft {
            return Ok(caption);
        }
        // A StandardDialog has no `New - ` (assumption page-caption-by-page-type).
        let object = st.borrow().object as usize;
        if self.engine.object_facts[object].page_type == Some(al_ir::PageType::StandardDialog) {
            assume(Assumption::PageCaptionByPageType);
            return Ok(caption);
        }
        Ok(format!("New - {caption}"))
    }

    /// `card_caption` without its `New - `: `base`, then the values of the data caption fields of the page's record.
    pub(super) fn row_caption(&mut self, st: &St, base: String) -> Result<String, Signal> {
        let engine = self.engine();
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        let names_of = |props: &[(String, String)]| -> Option<String> {
            props
                .iter()
                .find(|(k, _)| k.eq_ignore_ascii_case("DataCaptionFields"))
                .map(|(_, v)| v.clone())
                .filter(|v| !v.trim().is_empty())
        };
        // The page's own DataCaptionFields (empty or naming a field) does not change the fields: the table's are shown
        // (P113_DC_PageLevelDataCaptionFields: `DataCaptionFields = Name` shows `C1 ∙ Alpha`).
        let names = names_of(&engine.program.objects[table.object as usize].properties);
        let mut parts = Vec::new();
        // Without DataCaptionFields the caption shows the primary key (pages/lt-page-runtime/P82RunModal*.al:RunModal_Number_OnCard
        // `LT P82 Card Caption - A`, P117 `LT P117 Card - 1`).
        let names = names.or_else(|| {
            let key: Vec<String> = table
                .keys
                .first()?
                .iter()
                .map(|&i| table.fields[i].name.clone())
                .collect();
            Some(key.join(","))
        });
        if let Some(names) = names {
            for name in names.split(',') {
                let name = name.trim().trim_matches('"');
                let Some(i) = table.fields.iter().position(|f| f.name.eq_ignore_ascii_case(name)) else {
                    return unsupported(format!("DataCaptionFields names `{name}`, not a field of the table"));
                };
                let v = rec.borrow().fields[i].clone();
                if let Some(why) = v.unknown() {
                    return unsupported(why.to_string());
                }
                let text = pagefmt::control_text(&v, &pagefmt::ControlFormat::default(), &|_, o| o.to_string());
                if !text.is_empty() {
                    parts.push(text);
                }
            }
        }
        let mut caption = base;
        if !parts.is_empty() {
            caption = format!("{caption} - {}", parts.join(" \u{2219} "));
        }
        Ok(caption)
    }

    pub(super) fn page_editable(&self, st: &St) -> bool {
        st.borrow().mode != PageMode::View && self.editable_as_a_whole(st)
    }

    /// `TestPage.OpenView` of a Worksheet, StandardDialog or NavigatePage opens editable (assumption
    /// open-view-editable-page-types). Only a test's `Editable()` asks, and records the assumption where its answer
    /// differs; the runtime's own steps keep asking `page_editable`: only the read is measured.
    pub(super) fn view_opens_editable(&self, st: &St) -> bool {
        use al_ir::PageType as T;
        let s = st.borrow();
        s.mode == PageMode::View
            && s.opened_by_test
            && !s.mode_switched_since_open
            && s.host.is_none()
            && matches!(
                self.engine.object_facts[s.object as usize].page_type,
                Some(T::Worksheet | T::StandardDialog | T::NavigatePage)
            )
    }

    /// `page_editable` apart from the open mode: neither the page's property, `CurrPage.Editable(false)` nor a lookup lock says no.
    pub(super) fn editable_as_a_whole(&self, st: &St) -> bool {
        // What lookup mode locks depends on the page type (`lookup_lock`).
        !(st.borrow().editable_off && self.open_lock(st) != Some(PageMode::New))
            && matches!(self.lookup_lock(st), Some(LookupLock::Nothing) | None)
            && !self.says_editable_false(st)
    }

    /// Whether page `st` says `Editable = false`, its extensions included (`editable_says_false`).
    pub(super) fn says_editable_false(&self, st: &St) -> bool {
        editable_says_false(&self.engine(), st.borrow().object as usize)
    }

    /// The open mode, when the page is read-only only because its OnOpenPage called `CurrPage.Editable(false)`. What that
    /// does depends on the mode: OpenEdit locks every control (corpus:"CER Tests"/CurrPageEditableFalse_OpenEdit); OpenView
    /// leaves a page-variable control editable (corpus:"LT CD TestPage Leads"/Item49_LockCard_OpenView, Item49_LockCard_OpenView);
    /// OpenNew keeps the page editable and locks the Rec controls (corpus:"LT CD TestPage Leads"/Item49_LockCard_OpenNew, Item49_LockCard_OpenNew).
    pub(super) fn open_lock(&self, st: &St) -> Option<PageMode> {
        let s = st.borrow();
        if !(s.editable_off && s.editable_off_in_open) {
            return None;
        }
        // The stored row a Create action shows locks as a new row does, not on a dialog (assumption
        // open-editable-false-new-row).
        use al_ir::PageType as T;
        let as_new = s.create_shown_row
            && matches!(
                self.engine.object_facts[s.object as usize].page_type,
                Some(T::Card | T::Document | T::List | T::ListPlus)
            );
        Some(if as_new { PageMode::New } else { s.mode })
    }

    /// Editable and Enabled follow the page state live (corpus
    /// corpus:"TPCL Tests"/AfterTheGlobalChanges_EditableAndEnabledFollowIt, corpus:"Test Page Editable Tests").
    pub(super) fn control_editable(&mut self, st: &St, idx: usize) -> Result<bool, Signal> {
        self.control_editable_for(st, idx, false)
    }

    /// `control_editable`; `test_read`: a test's `Editable()` asks (`view_opens_editable`).
    pub(super) fn control_editable_for(&mut self, st: &St, idx: usize, test_read: bool) -> Result<bool, Signal> {
        self.refuse_unpinned_lookup_editable(st)?;
        if self.failed_step_reads_blank(st, idx) {
            return Ok(false);
        }
        // A control bound to an element of a page array answers as one bound to a plain page variable, in the states probe
        // corpus PR 2144 measured (`array_element_editable`); in any other state it is refused.
        let element = self.array_element_editable(st, idx);
        if element == ArrayElementEditable::Unmeasured {
            return unsupported(
                "Editable() of a control bound to an element of a page array, on a page or route no probe measured (not pinned)",
            );
        }
        // A control bound to a page variable stays editable on a read-only page (corpus
        // corpus:"RSV Tests"/OpenView_PageVariableControl_StaysEditable).
        let engine = self.engine();
        let var_bound = element == ArrayElementEditable::AsVariable
            || matches!(
                page_of(&engine, st).controls[idx].binding,
                ir::Binding::Var(_) | ir::Binding::BaseVar(_)
            );
        let open_lock = self.open_lock(st);
        // A new row of a page whose OnOpenPage called `CurrPage.Editable(false)` reads page-variable controls No
        // (assumption open-editable-false-new-row); another page type is not.
        if var_bound && open_lock == Some(PageMode::New) {
            use al_ir::PageType as T;
            if !matches!(
                self.engine.object_facts[st.borrow().object as usize].page_type,
                None | Some(T::Card | T::Document | T::List | T::ListPlus)
            ) {
                return unsupported(
                    "Editable() of a page-variable control on a page opened with OpenNew whose OnOpenPage called \
                     CurrPage.Editable(false) (not pinned)",
                );
            }
            assume(Assumption::OpenEditableFalseNewRow);
        }
        // A page whose property says `Editable = false` makes its page-variable controls read No as well, also one with its own
        // `Editable = true` and one in a group outside the repeater: pinned for a List and a Card, opened for edit, for view, by
        // Page.Run and run modally (corpus:"LT RM Ro Var Control Tests"/RM_List_OpenEdit, corpus:"LT RM Ro Var Control Tests"/RM_List_OpenView, corpus:"LT RM Ro Var Control Tests"/RM_List_PageRun, corpus:"LT RM Ro Var Control Tests"/RM_List_RunModal, corpus:"LT RM Ro Var Control Tests"/ListModalHandler, corpus:"LT RM Ro Var Control Tests"/RM_List_EmptyTable_OpenEdit, corpus:"LT RM Ro Var Control Tests"/RM_Card_OpenEdit, corpus:"LT RM Ro Var Control Tests"/RM_Card_OpenView, corpus:"LT RM Ro Var Control Tests"/RM_Card_RunModal). The other page types with fields are the
        // assumption readonly-page-variable-control-page-types.
        let page_says_read_only = self.says_editable_false(st);
        if var_bound && page_says_read_only && !self.is_request_page(st) && !self.is_list_page(st) && !self.is_card(st)
        {
            use al_ir::PageType as T;
            if !matches!(
                self.engine.object_facts[st.borrow().object as usize].page_type,
                Some(T::Document | T::ListPlus | T::Worksheet | T::StandardDialog | T::NavigatePage)
            ) {
                return unsupported(
                    "Editable() of a page-variable control on a page that says Editable = false, of a page type not pinned",
                );
            }
            assume(Assumption::ReadonlyPageVariableControlPageTypes);
        }
        let rec_bound = !var_bound
            || (page_says_read_only && !self.is_request_page(st))
            || self.lookup_lock(st) == Some(LookupLock::Everything)
            || (st.borrow().editable_off && open_lock != Some(PageMode::View))
            // A request page that says `Editable = false` makes its variable-bound fields read No too
            // (corpus:"PS Rp Editable Probe" Editable_RequestPageEditableFalse).
            || (self.is_request_page(st) && !self.page_editable(st));
        // A label is never editable (corpus:"Probe Page Label Control"). A cuegroup with
        // `Editable = false` makes its fields read No (corpus:"Probe Cue Fixed Grid":
        // CueGroup_SetValue_IsSilentlyIgnored).
        if matches!(page_of(&engine, st).controls[idx].binding, ir::Binding::Caption) {
            return Ok(false);
        }
        // A control bound to a field of another record variable of the page follows the control, not the field's Editable = false
        // (corpus:"LT SA OR Tests"/SA_Editable_Visible `edit-GLocked` Yes, `edit-GNotEditable`
        // No). A control bound to another expression (`Format(Settings."Avail. Filter")`) reads No there (`edit-GOptText`), which
        // one shape does not pin for every expression: refused.
        if matches!(page_of(&engine, st).controls[idx].binding, ir::Binding::Expr(_))
            && page_of(&engine, st).controls[idx].var_field.is_none()
            && element == ArrayElementEditable::NotElement
        {
            return unsupported("Editable() of a control bound to an expression (not pinned)");
        }
        let mut cue = page_of(&engine, st).controls[idx].parent;
        while let Some(p) = cue {
            // A group (a grid is one) with `Editable = false` does the same (corpus:"LT P115 Grid Label Test":
            // P115_GridAndLabel_Editable `ro-grid-field-editable = No`).
            if matches!(
                page_of(&engine, st).controls[p].kind,
                ir::ControlKind::CueGroup | ir::ControlKind::Group
            ) && !self.prop_bool_now(st, p, "editable", true)?
            {
                return Ok(false);
            }
            // A repeater whose Editable is false, the literal or a page variable, makes its fields read No; a variable that is
            // true leaves them as they were (pages/readonly-repeater/Y65ReadOnlyRepeater.al:255, :297, :339, :422, :443).
            if page_of(&engine, st).controls[p].kind == ir::ControlKind::Repeater
                && self.repeater_line(st)? == super::open::RepeaterLine::Denied
            {
                return Ok(false);
            }
            cue = page_of(&engine, st).controls[p].parent;
        }
        // A page that opened for edit over an empty view shows no row, and its fields read No (pages/properties/
        // corpus:"LT PTE Tests"/Card_OpenEdit_EmptyTable `codeEditable`).
        // A list's blank record keeps the repeater's Editable (R11, corpus PR 2392 TestBlankRowListInsertNotAllowed);
        // a held one is not editable.
        if let Some(editable) = self.blank_field_editable(st, idx) {
            return Ok(editable);
        }
        // ModifyAllowed = false makes the fields of a row read-only (`modify_locks_fields`).
        if matches!(page_of(&engine, st).controls[idx].binding, ir::Binding::Field(_))
            && self.modify_locks_fields(st)?
        {
            return Ok(false);
        }
        // A field whose source table field says `Editable = false` and whose control declares no Editable of its
        // own is not editable (pinned for a stored field: corpus:"LT PFE Tests":
        // Card_OpenEdit_FieldEditable `lockedNoProp`; a control with its own Editable = true is editable there
        // `lockedEditableTrue`). A FlowField is pinned too (below); a FlowFilter field is not
        // (assumption page-field-follows-source-field-editable-false).
        if page_of(&engine, st).controls[idx].prop("editable").is_none() {
            if let Some(f) = self.control_field(st, idx) {
                if f.properties
                    .iter()
                    .any(|(k, v)| k.eq_ignore_ascii_case("Editable") && v.trim().eq_ignore_ascii_case("false"))
                {
                    // A FlowField is pinned (corpus:"LT N582 Test Page Edges"/N582_Editable_FlowFieldNotEditable: Editable()
                    // No on a card, a list and a view page); a FlowFilter field is the assumption.
                    let flow_field = f.properties.iter().any(|(k, v)| {
                        k.eq_ignore_ascii_case("FieldClass") && v.trim().eq_ignore_ascii_case("FlowField")
                    });
                    if !f.stored && !flow_field {
                        al_builtins::assumptions::assume(
                            al_builtins::assumptions::Assumption::PageFieldFollowsSourceFieldEditableFalse,
                        );
                    }
                    return Ok(false);
                }
            }
        }
        let locked = rec_bound && open_lock == Some(PageMode::New);
        let kept = self.page_editable(st);
        let view_opens = test_read && !kept && self.view_opens_editable(st) && self.editable_as_a_whole(st);
        // A Worksheet opened for view answers the Editable expression of a repeater control, read-only as the page is
        // (corpus:"LT RT Ed Tests"/RT_EdWs_OpenView_GoToRecord_AB
        // RT_EdWs_OpenView_GoToRecord_AB `A:No/No`, `B:Yes/Yes`). Only that reason for a read-only page is pinned.
        let view_expression = rec_bound && !(kept && !locked) && self.view_worksheet_expression(st, idx);
        let allows = |page_editable: bool| !rec_bound || (page_editable && !locked) || view_expression;
        if !allows(kept || view_opens) {
            return Ok(false);
        }
        let answer = self.row_prop_bool(st, idx, "editable", true)?;
        if answer && !allows(kept) {
            assume(Assumption::OpenViewEditablePageTypes);
        }
        Ok(answer)
    }

    /// A repeater control with an Editable expression of the page's own variables, on a Worksheet opened for view that is
    /// read-only for that reason alone (see `control_editable`).
    fn view_worksheet_expression(&self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let s = st.borrow();
        let only_view = s.mode == PageMode::View && !s.editable_off && !s.lookup;
        drop(s);
        only_view
            && engine.object_facts[object].page_type == Some(al_ir::PageType::Worksheet)
            && !self.says_editable_false(st)
            && self.in_repeater(st, idx)
            && self.prop_global_slots(st, idx, "editable").is_some()
    }

    /// The Editable or Enabled expression `name` of control `idx`, for the row the TestPage stands on. On a repeater row other
    /// than the one OnAfterGetRecord ran with last, BC answers with the page variables as that row's OnAfterGetRecord left them
    /// (corpus:"LT RT Ed Tests"/RT_EdWs_OpenEdit_GoToRecord_AB
    /// RT_EdWs_OpenEdit_GoToRecord_AB `A:No/No`, `B:Yes/Yes`, corpus:"LT RT Ed Tests"/RT_EdWs_OpenEdit_GoToRecord_BA the other order, corpus:"LT RT Ed Tests"/RT_EdWs_OpenEdit_GoToRecord_Swapped_AB swapped data, corpus:"LT RT Ed Tests"/RT_EdWs_OpenEdit_GoToKey GoToKey, corpus:"LT RT Ed Tests"/RT_EdWs_OpenEdit_NextPreviousFirstLast Next,
    /// Previous, First and Last, corpus:"LT RT Ed Tests"/RT_EdWs_OpenView_GoToRecord_AB OpenView, corpus:"LT RT Ed Tests"/RT_EdList_OpenEdit_GoToRecord_AB a List); the Card is pinned (corpus:"Test Page Editable Tests"/EditableBoundToPageVariable_FollowsTheRow). An
    /// expression that calls code or reads other than the page's own variables, and a page with OnAfterGetCurrRecord, are not
    /// pinned there: refused. A row OnAfterGetRecord never ran with (a line the test added) reads the variables as they are:
    /// kept, not pinned (Tests-ERM 134117 T200_WorkTypeVariantCodeOnSalesPriceListLineResource,
    /// T205_WorkTypeVariantCodeOnPurchasePriceListLineResource read it on a line added with New and Lookup).
    pub(super) fn row_prop_bool(&mut self, st: &St, idx: usize, name: &str, default: bool) -> Result<bool, Signal> {
        if matches!(self.control_expression_prop(st, idx, name), Some(p) if !matches!(p, ir::PropVal::Lit(_)))
            && self.in_repeater(st, idx)
            && self.declares(st, "onaftergetrecord")
            && st.borrow().cursor == Cursor::Row
            && !st.borrow().draft
        {
            let key = self.row_key(&self.page_rec(st))?;
            let s = st.borrow();
            let ran_for_it = s.agr_rows.contains(&key);
            let last = s.agr_row.as_ref().is_some_and(|k| Self::same_key(k, &key));
            drop(s);
            if ran_for_it && !last {
                let held = match self.prop_global_slots(st, idx, name) {
                    Some(slots) if !self.declares(st, "onaftergetcurrrecord") => {
                        let s = st.borrow();
                        s.row_prop_vars
                            .get(&key)
                            .cloned()
                            .filter(|v| slots.iter().all(|slot| v.iter().any(|(n, _)| n == slot)))
                    }
                    _ => None,
                };
                let Some(held) = held else {
                    return unsupported(format!(
                        "{name} of a repeater control with an expression, on a row other than the one OnAfterGetRecord ran with last (not pinned)"
                    ));
                };
                let inst = self.owner_instance(st, None);
                let saved: Vec<(usize, Value)> = held
                    .iter()
                    .map(|(slot, _)| (*slot, inst.borrow().globals[*slot].clone()))
                    .collect();
                for (slot, v) in held {
                    inst.borrow_mut().globals[slot] = v;
                }
                let r = self.prop_bool_now(st, idx, name, default);
                for (slot, v) in saved {
                    inst.borrow_mut().globals[slot] = v;
                }
                return r;
            }
        }
        self.prop_bool_now(st, idx, name, default)
    }

    /// Whether control `idx` sits inside a `cuegroup`.
    pub(super) fn in_cue_group(&self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let mut at = page.controls[idx].parent;
        while let Some(p) = at {
            if page.controls[p].kind == ir::ControlKind::CueGroup {
                return true;
            }
            at = page.controls[p].parent;
        }
        false
    }

    pub(super) fn control_enabled(&mut self, st: &St, idx: usize) -> Result<bool, Signal> {
        // A field in a group with `Enabled = false` reads No on a request page (misc/lt-object-properties-runtime-effect/
        // corpus:"LT P194 ReqGroup Test"/P194_ReportGroup_EditableEnabled, `disabled_enabled = No`), and so does a card's field
        // without an Enabled of its own in a group with `Enabled = false` (corpus:"LT AP TestPage Tests"/Ap16_GroupEnabledFalse_Card
        // Ap16_GroupEnabledFalse_Card, corpus:page:"LT AP Card"), and a card's field with `Enabled = true` or an expression of its own,
        // also inside an inner group with `Enabled = true` (ApTestPageTests.al:1082 Ap16_GroupEnabledFalse_FieldEnabledTrue). Another
        // page type or a group whose Enabled is an expression: the same (assumption `group-enabled-disables-field`).
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let pinned_shape =
            self.is_request_page(st) || engine.object_facts[object].page_type == Some(al_ir::PageType::Card);
        let mut at = page_of(&engine, st).controls[idx].parent;
        while let Some(p) = at {
            if page_of(&engine, st).controls[p].kind == ir::ControlKind::Group
                && !self.prop_bool_now(st, p, "enabled", true)?
            {
                let literal = matches!(
                    page_of(&engine, st).controls[p].prop("enabled"),
                    Some(ir::PropVal::Lit(_))
                );
                if !(pinned_shape && (literal || self.is_request_page(st))) {
                    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::GroupEnabledDisablesField);
                }
                return Ok(false);
            }
            at = page_of(&engine, st).controls[p].parent;
        }
        self.row_prop_bool(st, idx, "enabled", true)
    }

    pub(super) fn control_visible(&mut self, st: &St, idx: usize) -> Result<bool, Signal> {
        let engine = self.engine();
        let page = page_of(&engine, st);
        // Own Visible is the open-time value; a group's and a part's are live (a part: pages/lt-page-filtergroup-assumptions/
        // corpus:"LT P99 InvisiblePart"/P99_FlagTrueInOnAfterGetCurrRecord) and so are the groups around the
        // control (corpus:"TPCL Tests"/AfterTheGlobalChanges_TheControlsOwnVisibleIsUnchanged). An action's is live too: after an action set
        // its variable to false it reads No, with or without CurrPage.Update, while a field keeps its open-time value
        // (corpus:"LT CD TestPage Leads"/Item51_VisibleVariables_ActionWithoutUpdate, corpus:"LT CD TestPage Leads"/Item51_VisibleVariables_ActionWithUpdate, Item51_VisibleVariables_*).
        let own = if matches!(
            page.controls[idx].kind,
            ir::ControlKind::Group | ir::ControlKind::CueGroup | ir::ControlKind::Part | ir::ControlKind::Action
        ) {
            self.prop_bool_now(st, idx, "visible", true)?
        } else if let Some(row_state) = self.cue_part_field_visible(st, idx)? {
            // A field in a cuegroup of a CardPart on BC 29 shows the row's state (`cue_part_visible.rs`).
            row_state
        } else if self.visible_reads_row(st, idx) {
            // A field control bound to no field of the source table whose own Visible names a field of the record reads Yes
            // on a Card, whatever the row holds (al-runner issue 8660, pages/controls/VisibleExpressionSource.al). On a route
            // no probe measured only this read is refused; the open and the other controls run (`freeze_visible`).
            if st.borrow().visible_route_unmeasured {
                return unsupported(UNMEASURED_ROUTE);
            }
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::VisibleNamesRowFieldReadsYes);
            true
        } else {
            self.ext_column_shown(st, idx) || st.borrow().frozen_visible.get(idx).copied().unwrap_or(true)
        };
        Ok(self.groups_visible(st, idx)? && own)
    }

    /// Evaluates every control's Visible once, at open (`PageState::frozen_visible`), after OnOpenPage and before the first row's
    /// OnAfterGetRecord. A Card with a control that `Control::visible_row_field` marks: where
    /// `al_version::visible_names_row_field_reads_yes` answers `false`, a TestPage's OpenEdit, OpenView or OpenNew raises
    /// "The identifier '<field>' could not be found." (code Expression:Argument) for the first such control's field
    /// (pages/controls/VisibleExpressionSource.al, al-runner issue 8660); where it answers `true` the control reads Yes
    /// (`visible_reads_row`). Another way to open it (`visible_route_measured`) is refused: at the open where it raises, since
    /// BC raises there; where it reads Yes only at the Visible read of such a control (`visible_route_unmeasured`), so a test
    /// that never reads it runs as main. A major the probe did not measure takes the nearest measured one's answer (flagged).
    pub(super) fn freeze_visible(&mut self, st: &St) -> Result<(), Signal> {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let first = (0..page.controls.len()).find_map(|i| self.visible_row_field_on_card(st, i));
        match first.map(|field| (field, self.visible_row_field_reads_yes())) {
            None => {}
            Some((_, true)) => st.borrow_mut().visible_route_unmeasured = !self.visible_route_measured(st, true),
            Some((field, false)) if self.visible_route_measured(st, false) => {
                // Not pinned yet: the probe's open PR is the only evidence, so a test that expects this error is a flagged pass.
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::VisibleNamesRowFieldReadsYes);
                return Err(error_code(
                    format!("The identifier '{field}' could not be found."),
                    "Expression:Argument",
                ));
            }
            Some(_) => {
                return unsupported(UNMEASURED_ROUTE);
            }
        }
        let mut frozen = Vec::new();
        for i in 0..page.controls.len() {
            // A Visible with arithmetic is not evaluated (`client_arithmetic.rs`).
            frozen.push(match self.client_arithmetic_visible(st, i)? {
                Some(v) => v,
                None => self.prop_bool_now(st, i, "visible", true)?,
            });
        }
        st.borrow_mut().frozen_visible = frozen;
        Ok(())
    }

    /// Whether this open of a Card with a `Control::visible_row_field` control is one the probe measured, on a major where
    /// the control reads Yes (`reads_yes`) or the open raises (pages/controls/VisibleExpressionSource.al): a TestPage's own
    /// OpenEdit, OpenView or OpenNew, and a `Trap` of `Page.Run(Id, Rec)`, on every major; where it reads Yes, a static
    /// `Page.RunModal(Id, Rec)` answered by a ModalPageHandler, as a statement, with a field argument
    /// (`Page.RunModal(Id, Rec, Field)`), through the table's lookup page (`Page.RunModal(0, Rec)`) or with its return value
    /// used, each alone (VisibleExpressionSource.al round 2); a mix of two of those is not measured. Where the open raises, that modal run raises the same error before
    /// the handler runs (corpus PR 1504's observe run), but no test can pin it: its handler never runs.
    fn visible_route_measured(&self, st: &St, reads_yes: bool) -> bool {
        let s = st.borrow();
        let trapped = s.caught_by_trap && s.trapped_run == Some(super::page_run_close::PageRunCall::StaticWithRecord);
        let field = s.static_run_record && !s.static_run_record_only;
        let used = s.lookup_kind == LookupKind::StaticRunModal;
        let modal = s.modal
            && s.modal_run == ModalRun::Static
            && s.static_run_record
            && (s.lookup == used)
            && u8::from(field) + u8::from(used) + u8::from(s.lookup_page_from_table) <= 1;
        s.opened_by_test || trapped || (reads_yes && modal)
    }

    /// Whether control `idx` reads Yes by `Control::visible_row_field` on this page and BC major.
    fn visible_reads_row(&self, st: &St, idx: usize) -> bool {
        self.visible_row_field_on_card(st, idx).is_some() && self.visible_row_field_reads_yes()
    }

    /// `al_version::visible_names_row_field_reads_yes` on the run's target, read only for a Card with such a control: a value a
    /// major the probe did not measure inherits marks the read (`al_builtins::assumptions::inherited_in`).
    fn visible_row_field_reads_yes(&self) -> bool {
        let target = self.engine.target.as_ref();
        al_builtins::assumptions::inherited_in(target, al_version::visible_names_row_field_reads_yes(target))
    }

    fn visible_row_field_on_card(&self, st: &St, idx: usize) -> Option<String> {
        let engine = self.engine();
        if engine.object_facts[st.borrow().object as usize].page_type != Some(al_ir::PageType::Card) {
            return None;
        }
        page_of(&engine, st).controls[idx].visible_row_field.clone()
    }
}
/// The refusal of a Card with a `Control::visible_row_field` control on a route or a major no probe measured (`freeze_visible`,
/// `control_visible`).
const UNMEASURED_ROUTE: &str = "a Card with a field control bound to no field whose Visible names a field of the record, opened in a way the probe did not measure (a TestPage's OpenEdit, OpenView or OpenNew, a Trap of Page.Run(Id, Rec), and where the control reads Yes a static Page.RunModal(Id, Rec) answered by a ModalPageHandler, as a statement, with a field argument, through the table's lookup page or with its return value used, one of these at a time), or on a BC version the probe did not measure (al-runner issue 8660)";

/// The text of the `ENU = '...'` entry of a `...ML` property value.
/// The class text goes to OnResolveCaptionClass (see `caption_class_text`): not area 3, not a numeric or empty area, and with a comma.
pub(super) fn raises_resolve(text: &str) -> bool {
    match text.split_once(',') {
        Some((area, _)) => area != "3" && !area.is_empty() && area.trim().parse::<u32>().is_err(),
        None => false,
    }
}

/// Whether an AutoFormatExpression is a plain field of the row: `Rec."Currency Code"`, `"Currency Code"`, `Rec.Code`, `Code`.
fn is_field_reference(text: &str) -> bool {
    let t = text.trim();
    let t = match t.get(..4) {
        Some(p) if p.eq_ignore_ascii_case("rec.") => &t[4..],
        _ => t,
    };
    if let Some(inner) = t.strip_prefix('"').and_then(|s| s.strip_suffix('"')) {
        return !inner.is_empty() && !inner.contains('"');
    }
    let mut chars = t.chars();
    chars.next().is_some_and(|c| c.is_ascii_alphabetic() || c == '_')
        && chars.all(|c| c.is_ascii_alphanumeric() || c == '_')
}
