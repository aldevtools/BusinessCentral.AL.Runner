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

/// [`raises_into_text`], and the contents only the probe has: a TransactionType, a RecordId, a Record and a RecordRef.
pub fn no_text(v: &Value) -> bool {
    raises_into_text(v)
        || matches!(v, Value::Option(_, members) if crate::sysenum::is_transaction_type(members))
        || v.is("recordid")
        || v.is("record")
        || v.is("recordref")
}

/// Whether these arguments of `Variant.Into#1` raise before the value is read ([`FROM_VARIABLE`]), so a number whose size is
/// not known answers too.
pub fn raises_unread(args: &[Value]) -> bool {
    matches!(args, [v, Value::Integer(code)] if code & FROM_VARIABLE != 0 && raises_into_text(v))
}

/// Added at a by-value Text or Code argument: a content that raises is handed on as it is and the callee's binding raises
/// (al-vm `Session::call_inner`; corpus:"LT VarNum Text Param"/TextParam_ByValue_VariantNumbers).
pub const BY_VALUE_ARGUMENT: i32 = 1 << 16;

/// The text of the TypeConversion of a Variant into a Text (`code`: a Code) place in `language`. A language with no text of its own
/// gives the English one. English, and German and French of a by-value argument (corpus:"LT AZ Error Texts"/VariantToText_Language1031_IntDec,
/// corpus:"LT AZ Error Texts"/VariantToText_Language1036_IntDec); the other languages and places are assumption
/// `variant-no-text-into-text`, Danish also corpus PR 2594 (a held Option field).
pub(super) fn text_conversion_text(language: i32, code: bool) -> String {
    let nav = if code { "NavCode" } else { "NavText" };
    let source = "Microsoft.Dynamics.Nav.Runtime.NavIndirectValue";
    let target = format!("Microsoft.Dynamics.Nav.Runtime.{nav}");
    match language {
        1026 => format!("Типът на израза {source} не може да се преобразува в стойност {target}."),
        1028 | 3076 => format!("運算式 {source} 無法進行型別轉換成為 {target} 值。"),
        1029 => format!("Výraz {source} nemůže být konvertován na hodnotu {target}."),
        1030 => format!("Udtrykket {source} kan ikke typekonverteres til en {target}-værdi."),
        1031 | 2055 | 3079 => format!("Der Ausdruck {source} kann nicht in einen {target}-Wert typkonvertiert werden."),
        1032 => format!("Η έκφραση {source} δεν μπορεί να μετατραπεί σε τύπο σε τιμή {target}."),
        1034 | 2058 | 3082 => format!("El tipo de la expresión {source} no puede convertirse a un valor {target}."),
        1035 => format!("Lausekkeen {source} tyyppiä ei voi muuntaa arvoksi {target}."),
        1036 | 2060 | 3084 | 4108 => {
            format!("L'expression {source} ne peut pas être convertie vers une valeur de type {target}.")
        }
        1038 => format!("A(z) {source} kifejezés típusa nem konvertálható {target} értékké."),
        1039 => format!("Ekki má merkjaskipta segðinni {source} í gildið {target}."),
        1040 | 2064 => format!("Non è possibile convertire il tipo dell'espressione {source} in un valore {target}."),
        1041 => format!("式 {source} は {target} の値に型変換できません。"),
        1042 => format!("식 {source}을(를) {target} 값으로 유형 변환 할 수 없습니다."),
        1043 | 2067 => format!("Typeconversie van de expressie {source} naar een {target}-waarde is niet mogelijk."),
        1044 => format!("Uttrykket {source} kan ikke typekonverteres til en {target}-verdi."),
        1045 => format!("Nie można przekonwertować wyrażenia {source} na wartość typu {target}."),
        1046 => format!("Não é possível converter o tipo de expressão {source} em um valor {target}."),
        1048 => format!("Expresia {source} nu poate suporta conversia tip la o valoare {target}."),
        1049 => format!("Выражение {source} нельзя преобразовать по типу к значению {target}."),
        1050 => format!("Izraz {source} ne može se po vrsti pretvoriti u vrijednost {target}."),
        1051 => format!("Typ výrazu {source} nemôže byť skonvertovaný na hodnotu {target}."),
        1053 => format!("Uttrycket {source} kan inte typkonverteras till ett {target}-värde."),
        1054 => format!("นิพจน์ {source} ไม่สามารถแปลงชนิดข้อมูลเป็นค่า {target}"),
        1055 => format!("{source} ifadesi tür dönüşümü {target} değerine yapılamaz."),
        1058 => format!("Вираз \"{source}\" не можна перетворити на тип зі значенням \"{target}\"."),
        1060 => format!("Vrste izraza {source} ni mogoče pretvoriti v vrednost {target}."),
        1061 => format!("Avaldise {source} tüüp ei saa olla teisendatud väärtusele {target}."),
        1062 => format!("Izteiksmes {source} tipu nevar pārveidot par {target} vērtību."),
        1063 => format!("Išraiškos {source} tipas negali būti konvertuotas į reikšmę {target}."),
        1066 => format!("Không thể chuyển đổi loại biểu thức {source} sang một giá trị {target}."),
        2052 => format!("无法将表达式 {source} 的类型转换为 {target} 值。"),
        2070 => format!("Não é possível converter o tipo da expressão {source} num valor de {target}."),
        9242 => format!("Izraz {source} ne može da konvertuje tip u vrednost {target}."),
        _ => format!("The expression {source} cannot be type-converted to a {target} value."),
    }
}

/// The TypeConversion of a Variant holding `v` that a by-value Text or (`code`) Code parameter raises. In 1031 and 1036 it is
/// pinned for these contents only (corpus:"LT AZ Error Texts"/VariantToText_Language1031_IntDec, `_BoolDate` and `_EnumOption`,
/// the same three in 1036); the others are `measured_text_error`'s.
pub fn argument_conversion_error(language: i32, v: &Value, code: bool) -> Signal {
    let pinned = ["integer", "decimal", "boolean", "date", "option"]
        .iter()
        .any(|kind| v.is(kind));
    if matches!(language, 1031 | 1036) && pinned && raises_into_text(v) && !matches!(v, Value::CaptionedOption(_)) {
        return super::option_field_variant::type_conversion(Some(text_conversion_text(language, code)));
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
    // An Option, a Duration, a RecordId, a Record or a RecordRef handed to a TryFunction, and the contents no case pins into a field.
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
    // Any other content that raises keeps the source's text.
    let text_measured = code & PLACES != 0 && no_text(&v);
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
    // The probe does not have any other content that raises: it stays refused.
    if code & BUILTIN_ARGUMENT != 0 && matches!(result, Err(Signal::Error(_))) {
        return Err(Signal::unsupported(
            "a Variant holding this content as the Text argument of a builtin (not pinned: docs/probes-needed.md \"Variant\")",
        ));
    }
    super::option_field_variant::conversion_error(ctx.language(), held, text_target, text_measured, result)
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
