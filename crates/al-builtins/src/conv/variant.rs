//! `Variant.Into#1`: the value a Variant holds, on its way into a slot of another type. The lowering puts it around every
//! conversion whose source is a Variant (`al-sema` `lower/conv_matrix.rs`), so the cells the matrix pins only for a Variant
//! (`Family::CvVariant`) apply there and nowhere else: a `FieldRef.Value` or a `TestField` value is no Variant here
//! (corpus:"LT FRTF WrongType", corpus:"LT CX Scalars").

use super::Kind;
use crate::describe::Describe;
use crate::native::{Ctx, NativeFn, Signal};

use crate::value::{RtType, Value};

pub const REGISTRY: &[(&str, NativeFn)] = &[("Variant.Into#1", into)];

/// The kinds a Variant converts into, by the number the lowering hands over (`kind_code`).
const TARGETS: &[Kind] = &[
    Kind::Integer,
    Kind::BigInteger,
    Kind::Decimal,
    Kind::Char,
    Kind::Byte,
    Kind::Option,
    Kind::Text,
    Kind::Code,
    Kind::Guid,
    Kind::Duration,
    Kind::Boolean,
    Kind::Date,
    Kind::Time,
    Kind::DateTime,
];

/// The number `Variant.Into#1` takes for a target kind, `None` for a kind no Variant cell has.
pub fn kind_code(k: Kind) -> Option<i32> {
    TARGETS.iter().position(|t| *t == k).map(|i| i as i32)
}

fn target_of(code: i32) -> Option<RtType> {
    Some(match TARGETS.get(usize::try_from(code).ok()?)? {
        Kind::Integer => RtType::Integer,
        Kind::BigInteger => RtType::BigInteger,
        Kind::Decimal => RtType::Decimal,
        Kind::Char => RtType::Char,
        Kind::Byte => RtType::Byte,
        Kind::Option => RtType::Option(std::sync::Arc::from(Vec::<String>::new())),
        Kind::Text => RtType::Text(None),
        Kind::Code => RtType::Code(None),
        Kind::Guid => RtType::Guid,
        Kind::Duration => RtType::Duration,
        Kind::Boolean => RtType::Boolean,
        Kind::Date => RtType::Date,
        Kind::Time => RtType::Time,
        Kind::DateTime => RtType::DateTime,
        _ => return None,
    })
}

/// Added by the lowering to the code of `Variant.Into#1` at an assignment `Target := V`: the rules measured only there (an
/// unassigned Variant, the record slots, the flag's text) apply to it and to no argument or `exit`.
pub const AT_ASSIGNMENT: i32 = 1 << 12;

/// The code of a `Variant.Into#1` that raises, for a Text or (`code`) a Code place.
pub fn raising_code(code: bool) -> i32 {
    let kind = if code { Kind::Code } else { Kind::Text };
    kind_code(kind).unwrap_or_default() | RAISES_TYPE_CONVERSION
}

/// `Some(code)` for a [`raising_code`]: whether its place is a Code.
pub fn raises_into(code: i32) -> Option<bool> {
    (code & RAISES_TYPE_CONVERSION != 0).then(|| code == raising_code(true))
}

/// Added by the lowering to the code of a Text or Code target where its own guard found that the Variant's content does not
/// go into it: the call raises [`option_field_variant::guarded_conversion_error`](super::option_field_variant).
pub const RAISES_TYPE_CONVERSION: i32 = 1 << 14;

/// Added by the lowering to the Char code of `Variant.Into#1` for a Variant passed as the fill of `PadLeft` or `PadRight`
/// (`textfns::pad_fill_variant`).
pub const AS_PAD_FILL: i32 = 1 << 15;

/// As [`AS_PAD_FILL`], for a `FieldRef`'s `Value`, `GetRangeMin` or `GetRangeMax` (`textfns::pad_fill_field`).
pub const AS_PAD_FIELD_FILL: i32 = 1 << 16;

/// The text of the TypeConversion of a Variant into a Text (`code`: a Code) place in `language`; `None` where no case pins
/// it. English; German into a Text (corpus:"LT P147 Date To Text"/P147_DateVariant_German); Danish (corpus PR 2594,
/// localization/app-xliff/TranslatedOptionSwitchDa.al, measured for a held Option field).
pub fn text_conversion_text(language: i32, code: bool) -> Option<String> {
    let nav = if code { "NavCode" } else { "NavText" };
    match (language, code) {
        (1033, _) => Some(format!(
            "The expression Microsoft.Dynamics.Nav.Runtime.NavIndirectValue cannot be type-converted to a Microsoft.Dynamics.Nav.Runtime.{nav} value."
        )),
        (1031, false) => Some(format!(
            "Der Ausdruck Microsoft.Dynamics.Nav.Runtime.NavIndirectValue kann nicht in einen Microsoft.Dynamics.Nav.Runtime.{nav}-Wert typkonvertiert werden."
        )),
        (1030, _) => Some(format!(
            "Udtrykket Microsoft.Dynamics.Nav.Runtime.NavIndirectValue kan ikke typekonverteres til en Microsoft.Dynamics.Nav.Runtime.{nav}-v\u{e6}rdi."
        )),
        _ => None,
    }
}

/// The code of `Variant.Into#1` for a Variant used as an AL condition (`if V then`, `while`, `until`, `not V`).
pub const AS_CONDITION: i32 = 1 << 13;

fn into(ctx: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> Result<Value, Signal> {
    let v = a.first().cloned().unwrap_or(Value::Null);
    let held = matches!(v, Value::CaptionedOption(_));
    let code = match a.get(1) {
        Some(Value::Integer(c)) => *c,
        _ => 0,
    };
    if let Some(code) = raises_into(code) {
        return Err(super::option_field_variant::guarded_conversion_error(
            ctx.language(),
            held,
            code,
        ));
    }
    let target = target_of(code & !AT_ASSIGNMENT);
    let text_target = match target {
        Some(RtType::Text(_)) => Some(false),
        Some(RtType::Code(_)) => Some(true),
        _ => None,
    };
    super::option_field_variant::conversion_error(ctx.language(), held, text_target, into_slot(v, a))
}

/// `v` into the slot the second argument of `Variant.Into#1` names.
fn into_slot(v: Value, a: &[Value]) -> Result<Value, Signal> {
    let code = match a.get(1) {
        Some(Value::Integer(c)) => *c,
        _ => return Ok(v),
    };
    if code == AS_CONDITION {
        return as_condition(v);
    }
    if code & AT_ASSIGNMENT != 0 {
        return assigned(v, code & !AT_ASSIGNMENT);
    }
    if code & AS_PAD_FILL != 0 {
        return crate::textfns::pad_fill_variant(v);
    }
    if code & AS_PAD_FIELD_FILL != 0 {
        return crate::textfns::pad_fill_field(v);
    }
    match target_of(code) {
        Some(t) => variant_into(v, &t),
        None => Ok(v),
    }
}

/// `Target := V`, the slot named by `code` (a matrix kind or a record slot of `variant_records`).
fn assigned(v: Value, code: i32) -> Result<Value, Signal> {
    if matches!(v, Value::Null) {
        return unassigned_into(code);
    }
    let Some(t) = target_of(code) else {
        return super::variant_records::into_record_slot(v, code);
    };
    // A Variant holding a text into an Integer: GetLastErrorText(true) leaves the text, for a text of letters
    // (corpus:"ERR LastErr Codes Test"/Conversions_ExcludeFlag) and the empty text (DateAndConversionSites_ExcludeFlag
    // `variantempty_true`; corpus pull request 1327).
    if matches!(t, RtType::Integer)
        && matches!(&v, Value::Text(_))
        && let Err(Signal::Error(e)) = crate::ops::convert(v.clone(), &t)
        && e.code == "TypeConversion:Format"
    {
        return crate::native::with_origin(Err(Signal::Error(e)), crate::native::ErrorOrigin::SameText);
    }
    variant_into(v, &t)
}

/// An unassigned Variant assigned to a slot (corpus:"LT VaT Convert Errors"/EmptyVariant_To_Types, corpus:"LT VaT Convert Errors"/EmptyVariant_To_Types;
/// corpus:"TYP Variant RecId Conv Test"/UnassignedVariant_Uses, corpus:"TYP Variant RecId Conv Test"/TryUnassignedInto, corpus:"TYP Variant RecId Conv Test"/UnassignedVariant_Uses; corpus:"RRF GetTable Variant Kinds"/RecordFromVariant_UnassignedVariant
/// for a Record): an Integer, Decimal, Boolean or Record raises
/// NotInitialized; a Text and a Date take it without an error (the empty text, corpus:"TYP Variant RecId Conv Test" `text`; the Date
/// as before, its value not observed). Other slots: not measured.
fn unassigned_into(code: i32) -> Result<Value, Signal> {
    if code == super::variant_records::RECORD {
        return Err(crate::xml::uninitialized("Variant"));
    }
    match target_of(code) {
        Some(RtType::Integer | RtType::Decimal | RtType::Boolean) => Err(crate::xml::uninitialized("Variant")),
        Some(RtType::Text(_) | RtType::Date) => Ok(Value::Null),
        Some(t) => Err(Signal::unsupported(format!(
            "an unassigned Variant into {} (not pinned)",
            t.describe()
        ))),
        None => Err(Signal::unsupported(
            "an unassigned Variant into a RecordId or RecordRef (not pinned)",
        )),
    }
}

/// A Variant used as an AL condition (corpus:"TYP Variant RecId Conv Test"/VariantAsCondition, corpus:"TYP Variant RecId Conv Test"/VariantAsCondition): unassigned
/// raises NotInitialized, a Boolean is itself, the Integer 1 or 0 is true or false, the text 'true' or '' raises what `B := V`
/// raises (`variant_into`; corpus:"LT VaT Convert Errors"/TextVariant_To_Date_Time_Decimal_Boolean). Any other value is not measured.
fn as_condition(v: Value) -> Result<Value, Signal> {
    match v {
        Value::Null => Err(crate::xml::uninitialized("Variant")),
        Value::Boolean(_) => Ok(v),
        Value::Integer(n @ (0 | 1)) => Ok(Value::Boolean(n == 1)),
        Value::Text(ref t) if matches!(t.as_str(), "true" | "") => variant_into(v, &RtType::Boolean),
        other => Err(Signal::unsupported(format!(
            "a Variant holding {} used as a condition (not pinned)",
            other.describe()
        ))),
    }
}

/// The value `v` a Variant holds, readied for a slot of the kind of `t`: what `ops::convert` refuses and the matrix pins for
/// a Variant is converted here (`variant_convert`) or raises its error (`variant_error`); anything else is handed back for the
/// conversion that follows.
pub fn variant_into(v: Value, t: &RtType) -> Result<Value, Signal> {
    let v = super::text_constant::read(v, super::text_constant::Reader::VariantInto(t))?;
    // A RecordId, Record or RecordRef into a Code, Text, Integer or Guid (`variant_records`).
    if let Some(r) = super::variant_records::record_into_scalar(&v, t) {
        return r;
    }
    // A value of a kind the matrix does not try (a SQL counter, a record, a list) goes on as it is.
    if super::engine::kind_of_value(&v).is_none() {
        return Ok(v);
    }
    if let Some(r) = super::variant_scalars::before_convert(&v, t) {
        return r;
    }
    match crate::ops::convert(v.clone(), t) {
        Err(Signal::Unsupported(why)) => {
            match super::variant_convert(&v, t).or_else(|| super::variant_scalars::convert(&v, t)) {
                Some(r) => r,
                None => match super::variant_error(&v, t) {
                    Some(e) => Err(e),
                    None => Err(Signal::unsupported(why)),
                },
            }
        }
        _ => Ok(v),
    }
}
