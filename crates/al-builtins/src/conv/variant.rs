//! `Variant.Into#1`: the value a Variant holds, on its way into a slot of another type. The lowering puts it around every
//! conversion whose source is a Variant (`al-sema` `lower/conv_matrix.rs`), so the cells the matrix pins only for a Variant
//! (`Family::CvVariant`) apply there and nowhere else: a `FieldRef.Value` or a `TestField` value is no Variant here
//! (corpus:"LT FRTF WrongType", corpus:"LT CX Scalars").

use super::Kind;
use crate::assumptions::{Assumption, assume};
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

/// Added by the lowering where BC is measured to raise for every content of a Variant variable that is no text
/// ([`raises_into_text`]): `Target := V` and `exit(V)` for a Text or Code (corpus:"LT Y31 Cv Variant"/Variant_To_Text, corpus:"LT Y31 Cv Variant"/Variant_To_Code10).
pub const FROM_VARIABLE: i32 = 1 << 14;

/// Added to [`FROM_VARIABLE`] where the target is a Text or Code field (corpus:"LT Y31 Cv Variant"/Variant_To_FText10,
/// corpus:"LT Y31 Cv Variant"/Variant_To_FCode10): a content that does not raise is handed on as it is, the field write converts
/// it; a Byte is its character.
pub const INTO_FIELD: i32 = 1 << 15;

/// Added where the corpus has no pin yet and the probe of assumption `variant-no-text-into-text` measured the source and the
/// place: every content that is no text raises. A cell with a pin (a variable at `:=`, `exit` and a field, a by-value argument) leaves no
/// mark.
pub const MEASURED: i32 = 1 << 17;

/// Added to `BY_VALUE_ARGUMENT`: the callee is a TryFunction.
pub const TRY_CALL: i32 = 1 << 18;

/// Added to [`MEASURED`]: the argument of `TextBuilder.Append`, where a number, a Boolean, a date and a time are pinned
/// (corpus:"LT TBV Tests"/Variant_Dates, corpus:"LT TBV Tests"/Variant_Decimals, corpus:"LT TBV Tests"/Variant_OtherTypes,
/// corpus:"LT NumTxt Format"/TextBuilderAppend_VariantNumber_Result) and leave no mark.
pub const BUILDER_APPEND: i32 = 1 << 19;

/// Added to [`MEASURED`]: an argument of a builtin, a List or Dictionary method among them. A Byte and an unassigned Variant mark
/// the entry too, and a TextConst, which the probe does not have, stays refused.
pub const BUILTIN_ARGUMENT: i32 = 1 << 20;

const PLACES: i32 =
    FROM_VARIABLE | INTO_FIELD | BY_VALUE_ARGUMENT | MEASURED | TRY_CALL | BUILDER_APPEND | BUILTIN_ARGUMENT;

/// Whether a Variant holding `v` raises TypeConversion into a Text or Code: a number, an Option or Enum, a Boolean, a date, a
/// time or a Duration, blank or not (the `CvVariant` cells of the matrix that are errors; corpus:"LT Y31 Cv Variant"/Variant_To_Text,
/// corpus:"LT Y31 Cv Variant"/Variant_To_Code10). A number the runner only counts (`Value::is`) is a number here too. A platform
/// enum, TransactionType too, is no Option here: it is not pinned and goes the way of any other value.
pub fn raises_into_text(v: &Value) -> bool {
    let transaction_type = matches!(v, Value::Option(_, members) if crate::sysenum::is_transaction_type(members));
    !transaction_type && RAISING.iter().any(|kind| v.is(kind))
}

const RAISING: &[&str] = &[
    "integer",
    "biginteger",
    "decimal",
    "option",
    "boolean",
    "date",
    "time",
    "datetime",
    "duration",
];

/// [`raises_into_text`], and the contents only the probe has: a TransactionType, a RecordId and a Record.
pub fn no_text(v: &Value) -> bool {
    raises_into_text(v)
        || matches!(v, Value::Option(_, members) if crate::sysenum::is_transaction_type(members))
        || v.is("recordid")
        || v.is("record")
}

/// Whether these arguments of `Variant.Into#1` raise before the value is read ([`FROM_VARIABLE`]), so a number whose size is
/// not known answers too.
pub fn raises_unread(args: &[Value]) -> bool {
    matches!(args, [v, Value::Integer(code)] if code & FROM_VARIABLE != 0 && raises_into_text(v))
}

/// Added at a by-value Text or Code argument: a content that raises is handed on as it is and the callee's binding raises
/// (al-vm `Session::call_inner`; corpus:"LT VarNum Text Param"/TextParam_ByValue_VariantNumbers).
pub const BY_VALUE_ARGUMENT: i32 = 1 << 16;

/// The text of the TypeConversion of a Variant into a Text (`code`: a Code) place in `language`; `None` where no case pins
/// it. English, German and French of a by-value argument (corpus:"LT AZ Error Texts"/VariantToText_Language1031_IntDec,
/// corpus:"LT AZ Error Texts"/VariantToText_Language1036_IntDec); the other languages and places are assumption
/// `variant-no-text-into-text`, Danish also corpus PR 2594 (a held Option field).
pub(super) fn text_conversion_text(language: i32, code: bool) -> Option<String> {
    let nav = if code { "NavCode" } else { "NavText" };
    let source = "Microsoft.Dynamics.Nav.Runtime.NavIndirectValue";
    let target = format!("Microsoft.Dynamics.Nav.Runtime.{nav}");
    Some(match language {
        _ if is_english(language) => format!("The expression {source} cannot be type-converted to a {target} value."),
        1031 | 2055 | 3079 => format!("Der Ausdruck {source} kann nicht in einen {target}-Wert typkonvertiert werden."),
        1036 => format!("L'expression {source} ne peut pas \u{ea}tre convertie vers une valeur de type {target}."),
        1043 => format!("Typeconversie van de expressie {source} naar een {target}-waarde is niet mogelijk."),
        1030 => format!("Udtrykket {source} kan ikke typekonverteres til en {target}-v\u{e6}rdi."),
        _ => return None,
    })
}

/// Whether `language` is an English one (primary language 9).
pub(super) fn is_english(language: i32) -> bool {
    language & 0x3ff == 9
}

/// The TypeConversion of a Variant holding `v` that a by-value Text or (`code`) Code parameter raises. The texts in 1033, 1031 and
/// 1036 are pinned for a content that is no held Option field; the others are `measured_text_error`'s.
pub fn argument_conversion_error(language: i32, v: &Value, code: bool) -> Signal {
    if matches!(language, 1031 | 1036) && raises_into_text(v) && !matches!(v, Value::CaptionedOption(_)) {
        return super::option_field_variant::type_conversion(text_conversion_text(language, code));
    }
    super::option_field_variant::measured_text_error(language, code)
}

/// The code of `Variant.Into#1` for a Variant used as an AL condition (`if V then`, `while`, `until`, `not V`).
pub const AS_CONDITION: i32 = 1 << 13;

fn into(ctx: &mut dyn Ctx, _: Option<&mut Value>, a: &mut [Value]) -> Result<Value, Signal> {
    let v = a.first().cloned().unwrap_or(Value::Null);
    let held = matches!(v, Value::CaptionedOption(_));
    let Some(&Value::Integer(code)) = a.get(1) else {
        return Ok(v);
    };
    let text_target = match target_of(code & !(AT_ASSIGNMENT | PLACES)) {
        Some(RtType::Text(_)) => Some(false),
        Some(RtType::Code(_)) => Some(true),
        _ => None,
    };
    if raises_unread(a) {
        return Err(super::option_field_variant::measured_text_error(
            ctx.language(),
            text_target == Some(true),
        ));
    }
    // An Option, a Duration, a RecordId or a Record handed to a TryFunction, and the contents no case pins into a field.
    let measured = code & MEASURED != 0;
    if code & TRY_CALL != 0 && (v.is("option") || v.is("duration") || no_text(&v) && !raises_into_text(&v)) {
        assume(Assumption::VariantNoTextIntoText);
    }
    if measured && code & INTO_FIELD != 0 && no_text(&v) {
        assume(Assumption::VariantNoTextIntoText);
        return Err(super::option_field_variant::measured_text_error(
            ctx.language(),
            text_target == Some(true),
        ));
    }
    // What BC gives for a DateFormula (its text as `Format` shows it) and into a Code for an unassigned Variant.
    if let (true, Value::DateFormula(f), 1033) = (measured, &v, ctx.language()) {
        assume(Assumption::VariantNoTextIntoText);
        return Ok(Value::Text(crate::datefns::formula_text(f).into()));
    }
    let v = match v {
        Value::TextConst(..) if code & BUILTIN_ARGUMENT != 0 => {
            super::text_constant::read(v, super::text_constant::Reader::Builtin("a builtin's Text parameter"))?
        }
        v => v,
    };
    if code & BUILTIN_ARGUMENT != 0 && matches!(v, Value::Null | Value::Byte(_)) {
        assume(Assumption::VariantNoTextIntoText);
    }
    if measured && matches!(v, Value::Null) && text_target == Some(true) && code & INTO_FIELD == 0 {
        assume(Assumption::VariantNoTextIntoText);
        return Ok(v);
    }
    let raised_by_callee = code & BY_VALUE_ARGUMENT != 0 && no_text(&v);
    if raised_by_callee || (code & INTO_FIELD != 0 && !matches!(v, Value::Byte(_))) {
        return Ok(v);
    }
    let raises = measured && no_text(&v);
    let appended = code & BUILDER_APPEND != 0 && raises_into_text(&v) && !v.is("option") && !v.is("duration");
    let result = into_slot(v, code);
    if raises && (result.is_ok() || code & (FROM_VARIABLE | BY_VALUE_ARGUMENT) == 0) {
        if !appended {
            assume(Assumption::VariantNoTextIntoText);
        }
        return Err(super::option_field_variant::measured_text_error(
            ctx.language(),
            text_target == Some(true),
        ));
    }
    // The probe does not have any other content that raises, a RecordRef for one: it stays refused.
    if code & BUILTIN_ARGUMENT != 0 && matches!(result, Err(Signal::Error(_))) {
        return Err(Signal::unsupported(
            "a Variant holding this content as the Text argument of a builtin (not pinned: docs/probes-needed.md \"Variant\")",
        ));
    }
    super::option_field_variant::conversion_error(ctx.language(), held, text_target, code & PLACES != 0, result)
}

/// `v` into the slot `code`, the second argument of `Variant.Into#1`, names.
fn into_slot(v: Value, code: i32) -> Result<Value, Signal> {
    let code = code & !PLACES;
    if code == AS_CONDITION {
        return as_condition(v);
    }
    if code & AT_ASSIGNMENT != 0 {
        return assigned(v, code & !AT_ASSIGNMENT);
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

#[cfg(test)]
mod tests {
    use super::*;
    use crate::conv::{Family, Verdict, verdict};

    #[test]
    fn a_content_raises_into_a_text_where_the_matrix_pins_an_error() {
        let values = [
            Value::Integer(0),
            Value::BigInteger(0),
            Value::Decimal(Default::default()),
            Value::Char(65),
            Value::Byte(65),
            Value::Option(0, vec!["A".to_string()].into()),
            Value::Text("a".into()),
            Value::Code("A".into()),
            Value::Guid([0; 16]),
            Value::Duration(0),
            Value::Boolean(false),
            Value::Date(0, false),
            Value::Time(0),
            Value::DateTime(0),
        ];
        for v in values {
            let kind = crate::conv::engine::kind_of_value(&v).unwrap();
            for target in [Kind::Text, Kind::Code] {
                let pinned = matches!(verdict(Family::CvVariant, kind, target), Some(Verdict::Error(..)));
                assert_eq!(raises_into_text(&v), pinned, "{kind:?}");
            }
        }
    }
}
