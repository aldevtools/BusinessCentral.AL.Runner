//! `FieldRef.Validate(Value)`.

use crate::Session;
use crate::blob_transfer::{BlobMove, Holder};
use al_builtins::describe::Describe;
use al_builtins::fieldref_variant_cells::WrittenArg;
use al_builtins::native::{AlError, Signal};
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
            None => self.variant_validate_args(t, pos, args, written)?,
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
        let mut a = self.variant_validate_args(&t, pos, &args[1..], None)?;
        self.validate_at(crate::records::ValidateSite::AlRecordValidateVariant, rec, &mut a)
    }

    /// The arguments of a record Validate (field position first) for `FieldRef.Validate(args)` of the field at `pos`.
    fn variant_validate_args(
        &mut self,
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
            if let Some(r) = self.variant_into_field_cells(t, pos, v, true, written)? {
                let mut a = vec![Value::Integer(pos as i32), r?];
                a.extend(args.iter().skip(1).cloned());
                return Ok(a);
            }
        }
        let mut a = vec![Value::Integer(pos as i32)];
        // A number, Enum, Option, Date or Boolean into a Text or Code field goes in as its Format text
        // (recordref-fieldref/recordref/Y47ValidateFieldRef.al:461-492, Y57_ValidateVariantValue_IntoText).
        let first = args
            .first()
            .and_then(|v| al_builtins::fieldref_value_text::variant_into_text_field(v, &t.fields[pos].ty, &*self))
            .transpose()?;
        match first {
            Some(v) => {
                a.push(v);
                a.extend(args.iter().skip(1).cloned());
            }
            None => a.extend(args.iter().cloned()),
        }
        Ok(a)
    }

    /// `al_builtins::fieldref_variant_cells` for the field at `pos`: `None` for a cell it does not pin, and for a text into an Option
    /// or Enum field that names one of its members (that converts by the name).
    pub(crate) fn variant_into_field_cells(
        &self,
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
        // A text into a Guid field: a Variant holding one that is no GUID raises the Evaluate error from BC 28 (corpus:"LT Y67 FV Tests"
        // Validate_Into_G_B `text abc`), a Text variable the GUID format error (corpus:"Test FieldRef Value"/FieldRef_Value_TextIntoBooleanDateGuidOption
        // FieldRef_Value_TextIntoBooleanDateGuidOption, `FieldRef.Value :=` only). The runtime does not see which of the two the
        // caller passed: `FieldRef.Value :=` keeps the Text's pinned error, `FieldRef.Validate`, which no test pins for a Text, is
        // refused.
        if let (RtType::Guid, Value::Text(s) | Value::Code(s)) = (ty, v) {
            let guid = al_builtins::ops::parse_guid(s.as_str()).is_some();
            return Ok(if validate && !guid {
                Some(Err(Signal::Unsupported(
                    "FieldRef.Validate of a text that is no GUID into a Guid field: a Variant and a Text raise different errors, and the runtime does not tell them apart (not pinned for a Text)".into(),
                )))
            } else {
                None
            });
        }
        if let (RtType::Option(_) | RtType::Enum(_), Value::Text(s) | Value::Code(s)) = (ty, v) {
            if let Some(r) = self.fieldref_option_text(t, pos, s.as_str(), validate)? {
                return Ok(Some(r));
            }
            if self.text_names_member(t, pos, s.as_str())?.unwrap_or(true) {
                return Ok(None);
            }
        }
        let from28 = self.has(al_version::Gate::FieldRefTextNumberEvaluateErrorFrom28);
        use al_builtins::fieldref_variant_cells::{text_into_temporal_field, variant_into_field};
        Ok(variant_into_field(v, ty, from28, self)
            .or_else(|| text_into_temporal_field(v, ty, from28, self)))
    }
}
