//! `FieldRef.Validate(Value)`.

use crate::Session;
use crate::blob_transfer::{BlobMove, Holder};
use al_builtins::describe::Describe;
use al_builtins::fieldref_variant_cells::{WrittenArg, text_evaluate_error};
use al_builtins::native::{AlError, Signal};
use al_builtins::ops;
use al_builtins::value::{RecordState, RtType, Value};
use al_data::TableDef;
use std::cell::RefCell;
use std::rc::Rc;

impl Session {
    /// `FieldRef.Validate` of the field at `pos`: validates the record's field. An Enum field given the caption of a member that
    /// is no member name raises the Evaluate error of an Option from BC 28 and `The type NavOption is unknown.` before, and keeps
    /// its value (corpus:"LT Y49 FieldRef Text"/FrEnum_RoundTripEvaluate, `fieldref validate text`). Another text into an
    /// Enum field is not pinned and is refused where it is converted.
    pub(crate) fn fieldref_validate(
        &mut self,
        rec: &Rc<RefCell<RecordState>>,
        t: &TableDef,
        pos: usize,
        args: &[Value],
        written: Option<WrittenArg>,
    ) -> Result<Value, Signal> {
        let boolean = args
            .first()
            .and_then(|v| self.typed_boolean_write(rec, t, pos, v, written))
            .transpose()?;
        let mut a = match boolean {
            Some(v) => vec![Value::Integer(pos as i32), v],
            None => self.variant_validate_args(rec, t, pos, args, written)?,
        };
        crate::blob_transfer::validated_through_fieldref(&mut rec.borrow_mut());
        // A Blob is validated as a copy (`blob_transfer::moved`).
        if let Some(v @ Value::Blob(_)) = a.get_mut(1) {
            let cur = rec.borrow().fields[pos].clone();
            let kind = || self.blob_field_kind(t.object as usize, pos);
            *v = crate::blob_transfer::moved(Some(&cur), v.clone(), BlobMove::FieldRefValidate, Holder::Other, kind)?;
        }
        self.validate_at(crate::records::ValidateSite::FieldRef, rec, &mut a)
    }

    /// `Record.Validate(Field, V)` with `V` written as a Variant (lowering picks `Record.ValidateVariant#1`): the value converts
    /// into the field as `FieldRef.Validate` converts it, in all 192 cells of the matrix of the field types and the kinds a Variant
    /// holds (corpus:"REC Validate Variant Tests", every test, against
    /// corpus:"LT Y67 FV Tests";
    /// al-runner issue 6975: a Variant holding an Enum goes into a Text field as its name).
    pub(crate) fn record_validate_variant(
        &mut self,
        rec: &Rc<RefCell<RecordState>>,
        args: &mut [Value],
    ) -> Result<Value, Signal> {
        let pos = match args.first() {
            Some(Value::Integer(p)) => *p as usize,
            other => {
                return Err(Signal::unsupported(format!(
                    "Record.Validate field argument {}",
                    other.map_or("none".into(), |v| v.describe())
                )));
            }
        };
        let table = rec.borrow().table as usize;
        let t = self.engine.tables[table]
            .clone()
            .ok_or_else(|| Signal::Unsupported("Record.Validate of a table without a schema".into()))?;
        let mut a = self.variant_validate_args(rec, &t, pos, &args[1..], Some(WrittenArg::RecordVariant))?;
        self.validate_at(crate::records::ValidateSite::AlRecordValidateVariant, rec, &mut a)
    }

    /// The arguments of a record Validate (field position first) for `FieldRef.Validate(args)` of the field at `pos`.
    fn variant_validate_args(
        &mut self,
        rec: &Rc<RefCell<RecordState>>,
        t: &TableDef,
        pos: usize,
        args: &[Value],
        written: Option<WrittenArg>,
    ) -> Result<Vec<Value>, Signal> {
        if let (RtType::Enum(_), Some(Value::Text(s) | Value::Code(s))) = (&t.fields[pos].ty, args.first()) {
            let s = s.as_str();
            if let Some((_, members)) = self.members_of_field(t, pos)? {
                let is_name = members.iter().any(|(_, name, _)| name.eq_ignore_ascii_case(s));
                if !is_name && members.iter().any(|(_, _, caption)| caption == s) {
                    let (message, code) = if self.has(al_version::Gate::EnumFieldRefValidateCaptionEvaluateErrorFrom28)
                    {
                        (
                            format!("The value \"{s}\" can't be evaluated into type Option."),
                            "Evaluate:Format",
                        )
                    } else {
                        ("The type NavOption is unknown.".to_string(), "NotSupportedType")
                    };
                    return Err(Signal::Error(Box::new(AlError {
                        message,
                        code: code.into(),
                        ..Default::default()
                    })));
                }
            }
        }
        if let Some(v) = args.first() {
            if let Some(r) = self.variant_into_field_cells(rec, t, pos, v, true, written)? {
                let mut a = vec![Value::Integer(pos as i32), r?];
                a.extend(args.iter().skip(1).cloned());
                return Ok(a);
            }
        }
        let mut a = vec![Value::Integer(pos as i32)];
        a.extend(args.iter().cloned());
        Ok(a)
    }

    /// What `v` gives in the field at `pos` through `FieldRef.Value` or `Validate` (`validate`): `None` for a value nobody measured
    /// there, which converts as an assignment does. A text into an Option or Enum field is an ordinal or raises, also when it names a
    /// member (`fieldref_option_text`).
    pub(crate) fn variant_into_field_cells(
        &self,
        rec: &Rc<RefCell<RecordState>>,
        t: &TableDef,
        pos: usize,
        v: &Value,
        validate: bool,
        written: Option<WrittenArg>,
    ) -> Result<Option<Result<Value, Signal>>, Signal> {
        let ty = &t.fields[pos].ty;
        if let Some(r) = self.fieldref_media_text(ty, v, written) {
            return Ok(Some(r));
        }
        // What the write gave before the table, where that is no plain conversion.
        let mut raised = None;
        if let (RtType::Option(_) | RtType::Enum(_), Value::Text(s) | Value::Code(s)) = (ty, v) {
            if let Some(r) = self.fieldref_option_text(t, pos, s.as_str(), validate)? {
                return Ok(Some(r));
            }
            let digits = !s.is_empty() && s.as_str().bytes().all(|b| b.is_ascii_digit());
            // `FieldRef.Value :=` of a member name into an Option field raises (corpus:"LT U Cds Option Tests" `fieldref_set_alpha`).
            let raises = matches!(ty, RtType::Option(_)) && !validate && !digits;
            if raises {
                let from28 = self.has(al_version::Gate::OptionFieldRefSetEvaluateErrorFrom28);
                raised = text_evaluate_error(s.as_str(), ty, from28);
            }
            if !raises && self.text_names_member(t, pos, s.as_str())?.unwrap_or(true) {
                return Ok(match ty {
                    // `Validate` converts it by the name, as before (not measured).
                    RtType::Option(_) if digits && !validate => Some(Err(Signal::unsupported(format!(
                        "FieldRef.Value := '{s}' on an Option field with a member of that name (not measured)"
                    )))),
                    _ => None,
                });
            }
        }
        let variant = matches!(written, Some(WrittenArg::FieldRefVariant | WrittenArg::RecordVariant));
        let clean = self.write_is_pinned(rec, t, pos, v, validate, written);
        let refused = matches!(v, Value::Text(s) | Value::Code(s) if refused_before(s.as_str(), ty, validate));
        let before = || (!refused).then(|| raised.clone().map_or_else(|| ops::convert(v.clone(), ty), Err));
        let converted = self.other_type_value(t, pos, v, Some(variant), clean, before);
        if converted.is_none()
            && validate
            && *ty == RtType::Guid
            && matches!(v, Value::Text(s) | Value::Code(s) if al_builtins::ops::parse_guid(s.as_str()).is_none())
        {
            return Err(Signal::unsupported(
                "FieldRef.Validate of a text that is no GUID into a Guid field under another language than 1033 (not measured)",
            ));
        }
        // A text the table has no answer for (a character outside ASCII, another language) raises as every text of no digits does.
        Ok(converted.or(raised.map(Err)))
    }
}

/// Whether the write of the text `s` into a field of type `ty` was refused before the table of `fieldref_convert`.
fn refused_before(s: &str, ty: &RtType, validate: bool) -> bool {
    match ty {
        RtType::Guid => validate && ops::parse_guid(s).is_none(),
        RtType::Option(_) => !validate && !s.is_empty() && s.bytes().all(|b| b.is_ascii_digit()),
        RtType::BigInteger | RtType::Decimal | RtType::Boolean => !validate && s.is_empty(),
        _ => false,
    }
}
