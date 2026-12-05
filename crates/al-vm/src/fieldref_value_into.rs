//! `FieldRef.Value := V`: the value converted into the field's type, or the error BC raises (moved out of `refs.rs`).

use crate::Session;
use al_builtins::native::{Signal, unsupported};
use al_builtins::ops;
use al_builtins::value::{RtType, Value};
use al_data::TableDef;

impl Session {
    /// The value `v` for the field at `pos` of type `ty`: a Variant of a kind the field does not take converts or raises as
    /// `fieldref_variant_cells` says (`variant_into_field_cells`); a text that is no number raises its Evaluate error; a value into
    /// a Text or Code field is its Format text; anything else converts as an assignment does. An Integer into a Date field of
    /// a record in a measured state (`fieldref_reach.rs`) raises the date-format error of
    /// `fieldref_variant_cells::integer_into_date_field` (issue 9264).
    pub(crate) fn fieldref_value_into(
        &mut self,
        rec: &crate::records::Rec,
        t: &TableDef,
        pos: usize,
        fty: &RtType,
        v: &Value,
    ) -> Result<Value, Signal> {
        let from28 = self.has(al_version::Gate::FieldRefTextNumberEvaluateErrorFrom28);
        // `stored` is the field class Normal (al-sema `lower/tables.rs`); FlowFields and FlowFilters are not stored.
        let normal = t.fields[pos].stored;
        // The record state is read only for the one pair `integer_into_date_field` answers.
        let reach = match (v, fty) {
            (Value::Integer(_), RtType::Date) => self.measured_reach(rec, t, pos),
            _ => None,
        };
        let write = al_builtins::fieldref_variant_cells::FieldWrite {
            written: self.written_arg,
            normal_field: normal,
            reach,
        };
        if let Some(e) = al_builtins::fieldref_variant_cells::integer_into_date_field(
            v,
            fty,
            write,
            from28,
            self.supported_major(),
            self,
        ) {
            return Err(e);
        }
        if let Some(r) = self.variant_into_field_cells(t, pos, v, false)? {
            return r;
        }
        // A text that is no number into an Integer, BigInteger, Decimal or Boolean field raises the Evaluate error from BC 28 and
        // `The type Nav<Type> is unknown.` before; the field keeps its value (recordref-fieldref/fieldref/TestFieldRefValue.al:202
        // FieldRef_Value_TextIntoInteger_ErrorText, :229 FieldRef_Value_TextIntoNumberTypes): `abc` into each type, an
        // empty text into an Integer.
        if let Value::Text(s) | Value::Code(s) = v {
            let s = s.as_str();
            let letters = s.len() > 1 && s.bytes().all(|b| b.is_ascii_alphabetic());
            let (ty, nav, empty_pinned) = match fty {
                RtType::Integer => ("Integer", "NavInteger", true),
                RtType::BigInteger => ("BigInteger", "NavBigInteger", false),
                RtType::Decimal => ("Decimal", "NavDecimal", false),
                // `abc` and `true` into a Boolean field (TestFieldRefValue.al:282
                // FieldRef_Value_TextIntoBooleanDateGuidOption).
                RtType::Boolean => ("Boolean", "NavBoolean", false),
                // `abc` into an Option field that has no such member (same test; the split by version is
                // record/table-properties/UTableCdsOrdinals.al:170,175).
                // Any text that is not all digits fails, a member name and a blank one too (format-evaluate/format-matrix/
                // FMOptionBlankField.al `fr_empty`, `fr_sp`, `fr_A` in every OptionBlank_*_Field_Evaluate; UTableCdsOrdinals.al
                // `fieldref_set_alpha` names a member as well).
                RtType::Option(_) if !s.is_empty() && s.bytes().all(|b| b.is_ascii_digit()) => {
                    return unsupported(format!(
                        "FieldRef.Value := '{s}' on an Option field (an ordinal text is not pinned)"
                    ));
                }
                RtType::Option(_) => ("Option", "NavOption", true),
                _ => ("", "", false),
            };
            // A text of letters into a Date field: the date format error with code Evaluate:Conversion from BC 28,
            // a conversion error before (TestFieldRefValue.al:282 FieldRef_Value_TextIntoBooleanDateGuidOption,
            // `Date Field := abc`); the field keeps its value.
            if letters && matches!(fty, RtType::Date) {
                return Err(al_builtins::fieldref_variant_cells::temporal_value_error(
                    "NavText", s, fty, from28,
                ));
            }
            if !ty.is_empty() && (letters || s.is_empty() || ty == "Option") {
                if s.is_empty() && !empty_pinned {
                    return unsupported(format!("FieldRef.Value := '' on a {ty} field (not pinned)"));
                }
                let gate = if ty == "Option" {
                    al_version::Gate::OptionFieldRefSetEvaluateErrorFrom28
                } else {
                    al_version::Gate::FieldRefTextNumberEvaluateErrorFrom28
                };
                let (message, code) = if self.has(gate) {
                    (
                        format!("The value \"{s}\" can't be evaluated into type {ty}."),
                        "Evaluate:Format",
                    )
                } else {
                    (format!("The type {nav} is unknown."), "NotSupportedType")
                };
                return Err(al_builtins::native::Signal::Error(Box::new(
                    al_builtins::native::AlError {
                        message,
                        code: code.into(),
                        ..Default::default()
                    },
                )));
            }
        }
        match al_builtins::fieldref_value_text::variant_into_text_field(v, fty, self) {
            Some(r) => r,
            None => ops::convert(v.clone(), fty),
        }
    }
}
