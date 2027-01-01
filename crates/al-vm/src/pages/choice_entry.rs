//! What a TestPage SetValue makes of the entry on an Enum or Option control, before the generic conversion: a Text handed in a
//! Variant, and the entries a request page control bound to an Option or Enum field of a global record takes (moved out of
//! controls.rs; al-runner issue 7376), and a text of spaces on an Enum page or report variable (al-runner issues 12433 and 12520).

use super::PageMode;
use super::*;

/// The Option or Enum field a report's request page control is bound to, when the control has the shape
/// corpus:"RPT RpOpt Tests" pins (corpus:report:"RPT RpOpt List", BC 27.5, 28.5 and 29.0): the report's own field
/// control, directly in the content area, with no property but ApplicationArea and no trigger of its own, bound to an Option or
/// Enum field of a global record variable of the report that is not temporary and is no data item (`MySetup."Logo Position"`),
/// or to an Option field of an element of a global record array (`SetupArr[2]."Logo Position"`; `array_element_field` is set
/// only for an array of records that are not temporary). This shape also has its own entries (`request_record_choice_entry`).
/// The declared type of the other measured controls is `request_binding`'s.
pub(super) fn record_choice_field(program: &ir::Program, report: usize, ctl: &ir::Control) -> Option<RtType> {
    let object = &program.objects[report];
    let items = &object.report.as_ref()?.items;
    let plain = ctl.kind == ir::ControlKind::Field
        && ctl.owner.is_none()
        && ctl.parent.is_none()
        && matches!(ctl.binding, ir::Binding::Expr(_))
        && matches!(ctl.triggers.as_slice(), [(n, _)] if n == "__sourceset")
        && ctl.ext_triggers.is_empty()
        && ctl.props.iter().all(|(n, _)| n == "applicationarea");
    if !plain {
        return None;
    }
    let field_type = |(t, p): (usize, usize)| program.objects[t].table.as_ref().map(|t| t.fields[p].ty.clone());
    if let (Some(at), Some(slot)) = (ctl.var_field, ctl.var_slot) {
        let global_record = matches!(object.globals.get(slot).map(|g| &g.ty), Some(RtType::Record(_, false)))
            && !items.iter().any(|i| i.slot == Some(slot));
        return field_type(at).filter(|ty| global_record && matches!(ty, RtType::Option(_) | RtType::Enum(_)));
    }
    field_type(ctl.array_element_field?).filter(|ty| matches!(ty, RtType::Option(_)))
}

/// A control over a variable of its declaring object with no property but those of `props`, no `modify` of an extension
/// and no trigger but OnValidate.
fn plain_variable_control(ctl: &ir::Control, props: &[&str]) -> bool {
    matches!(ctl.binding, ir::Binding::Var(_))
        && ctl.ext_triggers.is_empty()
        && ctl.ext_modifies.is_empty()
        && ctl.triggers.iter().all(|(n, _)| n == "onvalidate")
        && ctl.props.iter().all(|(n, _)| props.contains(&n.as_str()))
}

impl Session {
    /// The pages open for edit the spaces were measured on: a Card or List, with or without a source table, and without one
    /// also a StandardDialog, and a CardPart or ListPart hosted as a part (corpus probe EnumBlankPageVariable.al).
    fn page_measured_for_spaces(&self, st: &St) -> bool {
        use al_ir::PageType;
        let hosted = st.borrow().host.is_some();
        let fits = match self.page_type(st) {
            // A repeater is measured on a list with a source table, so a page of another shape with one is refused.
            Some(PageType::Card) => !hosted && !self.is_list(st),
            Some(PageType::List) => !hosted && (!self.is_list(st) || self.has_source(st)),
            Some(PageType::StandardDialog) => !hosted && !self.has_source(st) && !self.is_list(st),
            Some(PageType::Other(t)) if t == "cardpart" || t == "listpart" => {
                hosted && !self.has_source(st) && !self.is_list(st)
            }
            _ => false,
        };
        fits && st.borrow().mode == PageMode::Edit
    }

    /// Whether this is a plain variable control of a card without a source table, open for edit and no part: an Integer that
    /// is no value of its Enum or Option is refused there as on a card with a row, naming the held ordinal
    /// (corpus:"LT Y86 TestPage Values"/Y86_NoSourcePage_EnumAndOptionBlank `enum int 5`, `opt int 7`; negative and gap
    /// values, also run modally: corpus probe EnumBlankPageVariable.al, corpus pull request 3077).
    pub(super) fn sourceless_card_variable(&self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        let serves = st.borrow().mode == PageMode::Edit
            && st.borrow().host.is_none()
            && self.page_type(st) == Some(&al_ir::PageType::Card)
            && !self.has_source(st)
            && !self.is_list(st)
            && page_of(&engine, st).controls[idx].triggers.is_empty()
            && page_of(&engine, st).controls[idx].owner.is_none()
            && plain_variable_control(&page_of(&engine, st).controls[idx], &["applicationarea"]);
        if serves {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::PageVariableNoMemberInteger);
        }
        serves
    }

    /// Whether a text of spaces selects the blank member `member` on a control over a page or report variable, where
    /// `member` has the caption `' '` and is the only member that shows blank. Its name, ordinal, position and declaring
    /// object do not matter. The control has no property but
    /// ApplicationArea (on a request page also Caption and ToolTip), no `modify` of an
    /// extension names it, and it has no trigger but OnValidate. Measured:
    /// - a report's own request page without a source record (al-runner issue 12433; corpus probe EnumBlankRequestPage.al,
    ///   corpus pull request 3039), and there also a reportextension's control over its own variable (al-runner issue
    ///   12585; corpus probe EnumBlankRequestBindings.al, corpus pull request 3108);
    /// - a Card or List open for edit, or without a source table a StandardDialog or a part (al-runner issue 12520;
    ///   corpus:"LT Y86 TestPage Values"/Y86_NoSourcePage_EnumAndOptionBlank and Y86_SourceList_EnumAndOptionBlank; corpus probe
    ///   EnumBlankPageVariable.al, corpus pull request 3077).
    ///
    /// The empty text, a Text in a Variant and every other control keep the caller's refusal. `TestField.Value :=` reaches
    /// this gate too, as it does what SetValue does
    /// (corpus:"Probe Test Page Forms"/Value_AssignOnEditableField_VersusSetValue).
    pub(super) fn variable_takes_spaces(
        &self,
        st: &St,
        idx: usize,
        (id, member): (u32, i32),
        from_variant: bool,
    ) -> bool {
        use al_builtins::assumptions::{Assumption, assume};
        let request = self.is_request_page(st);
        let measured = if request {
            !self.has_source(st)
        } else {
            self.page_measured_for_spaces(st)
        };
        // Spaces on a variable of the requestpage section are not measured (al-runner issue 12585).
        if from_variant || !measured || self.over_section_variable(st, idx) {
            return false;
        }
        let engine = self.engine();
        let ctl = &page_of(&engine, st).controls[idx];
        let object = &engine.program.objects[id as usize];
        let blank = |text: &str| text.chars().all(|c| c == ' ');
        // What a member shows: its caption, else its name.
        let shows = |v: i32, name: &str| match object.enum_captions.iter().find(|(w, _)| *w == v) {
            Some((_, caption)) => blank(caption),
            None => blank(name),
        };
        let props: &[&str] = if request {
            &["applicationarea", "caption", "tooltip"]
        } else {
            &["applicationarea"]
        };
        // With an owner, a request page control over a Var is a reportextension's own over its own variable, also
        // one of its requestpage section (both measured).
        let declared_here = ctl.owner.is_none() || request;
        let serves = declared_here
            && plain_variable_control(ctl, props)
            && object.enum_captions.iter().any(|(v, c)| *v == member && c == " ")
            && object.enum_values.iter().filter(|(v, n)| shows(*v, n)).count() == 1;
        if serves {
            assume(if request {
                Assumption::RequestPageVariableEnumSpaces
            } else {
                Assumption::PageVariableEnumSpaces
            });
        }
        serves
    }

    /// The Option or Enum field of a request page control of the pinned shape (`record_choice_field`).
    pub(super) fn request_record_choice_type(&self, st: &St, idx: usize) -> Option<RtType> {
        if !self.is_request_page(st) {
            return None;
        }
        let engine = self.engine();
        let report = st.borrow().object as usize;
        record_choice_field(&engine.program, report, &page_of(&engine, st).controls[idx])
    }

    /// The entries such a request page control takes, as corpus:"RPT RpOpt Tests" pins them: an Integer (in a
    /// Variant or not, corpus:"RPT RpOpt Tests"/RequestPage_OptionFieldOfGlobalRecord_SetValueInteger, corpus:"RPT RpOpt Tests"/RequestPage_OptionFieldOfGlobalRecord_SetValueRefused, corpus:"RPT RpOpt Tests"/RequestPage_EnumFieldOfGlobalRecord_SetValueRefused), `true` in a Variant on an Option field (corpus:"RPT RpOpt Tests"/RequestPage_OptionFieldOfGlobalRecord_SetValueRefused `boolean value Left`), the Enum
    /// value itself in a Variant on an Enum field (corpus:"RPT RpOpt Tests"/RequestPage_EnumFieldOfGlobalRecord_SetValueForms), and a Text in a Variant (`variant_choice_text`). Anything else is
    /// refused. `true` becomes the ordinal 1.
    pub(super) fn request_record_choice_entry(
        &self,
        ty: &RtType,
        arg: &mut Value,
        from_variant: bool,
    ) -> Result<(), Signal> {
        if matches!((&*arg, ty), (Value::Boolean(true), RtType::Option(_))) && from_variant {
            *arg = Value::Integer(1);
            return Ok(());
        }
        let pinned = match (&*arg, ty) {
            (Value::Integer(_), _) => true,
            (Value::Enum(id, _), RtType::Enum(t)) => from_variant && id == t,
            (Value::Text(_) | Value::Code(_), _) => from_variant,
            _ => false,
        };
        if pinned {
            return Ok(());
        }
        unsupported(format!(
            "SetValue of {} on a request page control bound to an Option or Enum field of a global record (not pinned)",
            arg.describe()
        ))
    }

    /// A Text inside a Variant on an Enum or Option control goes by ordinal digits: '1' selects the value of ordinal 1, as an
    /// Integer does; ' ', '' and 'Alpha' fail to evaluate, the control keeps its value and holds no validation error. BC 27.5
    /// names NavOption instead (corpus:"LT BE Enum SetValue Tests"/SetValue_FCompat_VariantTexts_FromBlank table field, Enum with a blank
    /// caption; the FStrict, FPlain, FOpt and V* twins). Pinned on a card with a row for digits of a value and for empty,
    /// blank or all-letter texts. On a request page control bound to a field of a global record (`request_record_choice_type`)
    /// the digits of an Option value select it, and a text of letters fails to evaluate the same way: member names in any case,
    /// a prefix, a name with a space, a caption, the empty text (corpus:"RPT RpOpt Tests"/RequestPage_OptionFieldOfGlobalRecord_SetValueMemberNames, corpus:"RPT RpOpt Tests"/RequestPage_OptionFieldOfGlobalRecord_SetValueRefused,
    /// corpus:"RPT RpOpt Tests"/RequestPage_EnumFieldOfGlobalRecord_SetValueForms, corpus:"RPT RpOpt Tests"/RequestPage_EnumFieldOfGlobalRecord_SetValueRefused, corpus:"RPT RpOpt Tests"/RequestPage_OptionFieldOfArrayElement_AndPlainVariables_SetValue; words of ASCII letters with single spaces between them). Other texts (punctuation, other
    /// spacing) and other shapes are refused. Turns digits into the Integer.
    pub(super) fn variant_choice_text(&self, st: &St, idx: usize, ty: &RtType, arg: &mut Value) -> Result<(), Signal> {
        let t: String = match &*arg {
            Value::Text(t) | Value::Code(t) => t.to_string(),
            Value::Char(c) => match char::from_u32(*c as u32) {
                Some(c) => String::from(c),
                None => return Ok(()),
            },
            _ => return Ok(()),
        };
        // On an Enum control over a record field, an array element or a variable of the requestpage section a member name
        // fails to evaluate the same way (corpus pull request 3134, "LT RqM Tests" E3VariantName).
        let request = self.request_record_choice_type(st, idx).is_some()
            || (matches!(ty, RtType::Enum(_))
                && (self.over_section_variable(st, idx) || self.request_bound_type(st, idx).is_some()));
        if !request && !(self.has_source(st) && !self.is_list(st) && !self.shows_no_row(st, idx)) {
            return unsupported(
                "SetValue of a Text in a Variant on an Enum or Option control of a list or of a page without a row (not pinned)",
            );
        }
        if !t.is_empty() && t.chars().all(|c| c.is_ascii_digit()) {
            if request && !matches!(ty, RtType::Option(_)) {
                return unsupported(
                    "SetValue of a Variant holding digits on a request page Enum control bound to a field of a global record (not pinned)",
                );
            }
            let n: Option<i32> = t.parse().ok();
            let engine = self.engine();
            let is_value = match (ty, n) {
                (RtType::Enum(id), Some(n)) => engine.program.objects[*id as usize]
                    .enum_values
                    .iter()
                    .any(|(v, _)| i64::from(*v) == i64::from(n)),
                (RtType::Option(members), Some(n)) => usize::try_from(n).is_ok_and(|n| n < members.len()),
                _ => false,
            };
            return match n {
                Some(n) if is_value => {
                    *arg = Value::Integer(n);
                    Ok(())
                }
                _ => unsupported(
                    "SetValue of a Variant holding the digits of no value on an Enum or Option control (not pinned)",
                ),
            };
        }
        let fails = if request {
            t.is_empty()
                || t.split(' ')
                    .all(|w| !w.is_empty() && w.chars().all(|c| c.is_ascii_alphabetic()))
        } else {
            t.chars().all(|c| c == ' ') || t.chars().all(|c| c.is_ascii_alphabetic())
        };
        if !fails {
            return unsupported(
                "SetValue of a Variant holding a Text that is neither digits, blank nor letters on an Enum or Option control (not pinned)",
            );
        }
        Err(if self.has(al_version::Gate::ConversionErrorTextsFrom28) {
            error_code(
                format!("The value \"{t}\" can't be evaluated into type Option."),
                "Evaluate:Format",
            )
        } else {
            error_code("The type NavOption is unknown.".to_string(), "NotSupportedType")
        })
    }
}
