//! The TypeConversion of a Variant that holds no text into a Text or Code: its text per session language, and which cells mark
//! assumption `variant-no-text-into-text`.
//!
//! The entry marks a cell only where the rules outside it have no answer or another one. Where they raise the same error, the
//! cell is as sure with the entry as without it.
use super::variant::{
    AT_ASSIGNMENT, BUILDER_APPEND, BUILTIN_ARGUMENT, BY_VALUE_ARGUMENT, COLLECTION_ARGUMENT, FROM_VARIABLE, INTO_FIELD,
    no_text, raises_into_text,
};
use crate::assumptions::{Assumption, assume};
use crate::native::Signal;
use crate::value::Value;

const SOURCE: &str = "Microsoft.Dynamics.Nav.Runtime.NavIndirectValue";

fn target(code: bool) -> &'static str {
    if code {
        "Microsoft.Dynamics.Nav.Runtime.NavCode"
    } else {
        "Microsoft.Dynamics.Nav.Runtime.NavText"
    }
}

/// The error of a Variant holding `v` at the place the flags `place` name (`Variant.Into#1`), into a Text or (`code`) a Code.
pub(super) fn raise(language: i32, v: &Value, code: bool, place: i32) -> Signal {
    if !answered_without_entry(language, v, code, place) {
        assume(Assumption::VariantNoTextIntoText);
    }
    super::option_field_variant::type_conversion(Some(text_conversion_text(language, code)))
}

/// The TypeConversion of a Variant holding `v` that a by-value Text or (`code`) Code parameter raises. The texts of 1031 and 1036
/// are pinned (corpus:"LT AZ Error Texts"/VariantToText_Language1031_IntDec, `_BoolDate` and `_EnumOption`, the same three in 1036;
/// every date and time into a Text in 1031: corpus:"LT P147 Date To Text"/P147_DateVariant_German).
pub fn argument_conversion_error(language: i32, v: &Value, code: bool) -> Signal {
    let either = ["integer", "decimal", "boolean", "date", "option"];
    let german_text = ["biginteger", "time", "datetime"];
    let is = |kinds: &[&str]| kinds.iter().any(|kind| v.is(kind));
    let pinned = raises_into_text(v)
        && !held(v)
        && match language {
            1031 => is(&either) || (!code && is(&german_text)),
            1036 => is(&either),
            _ => false,
        };
    if pinned {
        return super::option_field_variant::type_conversion(Some(text_conversion_text(language, code)));
    }
    raise(language, v, code, BY_VALUE_ARGUMENT)
}

fn held(v: &Value) -> bool {
    matches!(v, Value::CaptionedOption(_))
}

/// Whether the rules outside the entry raise the same error with the same text.
fn answered_without_entry(language: i32, v: &Value, code: bool, place: i32) -> bool {
    let has = |flag: i32| place & flag != 0;
    let source_language = language == 1033;
    if own_text(language, code).is_some() || (held(v) && !source_language) {
        return false;
    }
    let number = v.is("integer") || v.is("biginteger") || v.is("decimal");
    let clock = v.is("time") || v.is("datetime");
    let in_order = number || v.is("option") || v.is("duration") || !raises_into_text(v);
    let appended = raises_into_text(v) && !v.is("option") && !v.is("duration");
    if source_language && raises_into_text(v) && (has(FROM_VARIABLE) || has(BY_VALUE_ARGUMENT)) {
        return true;
    }
    if has(INTO_FIELD) {
        raises_into_text(v) && (number || v.is("option") || v.is("date"))
    } else if has(FROM_VARIABLE) && has(AT_ASSIGNMENT) {
        in_order || v.is("date") || clock || !code
    } else if has(BUILDER_APPEND) {
        appended
    } else if has(COLLECTION_ARGUMENT) {
        number || matches!(v, Value::Enum(..))
    } else if has(BUILTIN_ARGUMENT) {
        false
    } else if has(BY_VALUE_ARGUMENT) {
        source_language || !number && in_order && !matches!(v, Value::Enum(..))
    } else {
        in_order
    }
}

/// Whether a TryFunction called for its result with `v` as a Text or Code argument needs the entry: that the error is raised inside
/// the try is pinned for a number, an Enum, a Boolean, a date and a time only.
pub(super) fn try_argument_is_assumed(v: &Value) -> bool {
    no_text(v) && !matches!(v, Value::Enum(..)) && (v.is("option") || v.is("duration") || !raises_into_text(v))
}

/// The text of the TypeConversion of a Variant into a Text (`code`: a Code) place in `language`. A language with no text of its own
/// gives the English one. German and French of a by-value argument are pinned ([`argument_conversion_error`]); the other languages
/// and places are assumption `variant-no-text-into-text`, Danish also corpus PR 2594 (a held Option field).
pub(super) fn text_conversion_text(language: i32, code: bool) -> String {
    let target = target(code);
    own_text(language, code)
        .unwrap_or_else(|| format!("The expression {SOURCE} cannot be type-converted to a {target} value."))
}

/// The text of a language that has its own.
fn own_text(language: i32, code: bool) -> Option<String> {
    let target = target(code);
    Some(match language {
        1026 => format!("Типът на израза {SOURCE} не може да се преобразува в стойност {target}."),
        1028 | 3076 => format!("運算式 {SOURCE} 無法進行型別轉換成為 {target} 值。"),
        1029 => format!("Výraz {SOURCE} nemůže být konvertován na hodnotu {target}."),
        1030 => format!("Udtrykket {SOURCE} kan ikke typekonverteres til en {target}-værdi."),
        1031 | 2055 | 3079 => format!("Der Ausdruck {SOURCE} kann nicht in einen {target}-Wert typkonvertiert werden."),
        1032 => format!("Η έκφραση {SOURCE} δεν μπορεί να μετατραπεί σε τύπο σε τιμή {target}."),
        1034 | 2058 | 3082 => format!("El tipo de la expresión {SOURCE} no puede convertirse a un valor {target}."),
        1035 => format!("Lausekkeen {SOURCE} tyyppiä ei voi muuntaa arvoksi {target}."),
        1036 | 2060 | 3084 | 4108 => {
            format!("L'expression {SOURCE} ne peut pas être convertie vers une valeur de type {target}.")
        }
        1038 => format!("A(z) {SOURCE} kifejezés típusa nem konvertálható {target} értékké."),
        1039 => format!("Ekki má merkjaskipta segðinni {SOURCE} í gildið {target}."),
        1040 | 2064 => format!("Non è possibile convertire il tipo dell'espressione {SOURCE} in un valore {target}."),
        1041 => format!("式 {SOURCE} は {target} の値に型変換できません。"),
        1042 => format!("식 {SOURCE}을(를) {target} 값으로 유형 변환 할 수 없습니다."),
        1043 | 2067 => format!("Typeconversie van de expressie {SOURCE} naar een {target}-waarde is niet mogelijk."),
        1044 => format!("Uttrykket {SOURCE} kan ikke typekonverteres til en {target}-verdi."),
        1045 => format!("Nie można przekonwertować wyrażenia {SOURCE} na wartość typu {target}."),
        1046 => format!("Não é possível converter o tipo de expressão {SOURCE} em um valor {target}."),
        1048 => format!("Expresia {SOURCE} nu poate suporta conversia tip la o valoare {target}."),
        1049 => format!("Выражение {SOURCE} нельзя преобразовать по типу к значению {target}."),
        1050 => format!("Izraz {SOURCE} ne može se po vrsti pretvoriti u vrijednost {target}."),
        1051 => format!("Typ výrazu {SOURCE} nemôže byť skonvertovaný na hodnotu {target}."),
        1053 => format!("Uttrycket {SOURCE} kan inte typkonverteras till ett {target}-värde."),
        1054 => format!("นิพจน์ {SOURCE} ไม่สามารถแปลงชนิดข้อมูลเป็นค่า {target}"),
        1055 => format!("{SOURCE} ifadesi tür dönüşümü {target} değerine yapılamaz."),
        1058 => format!("Вираз \"{SOURCE}\" не можна перетворити на тип зі значенням \"{target}\"."),
        1060 => format!("Vrste izraza {SOURCE} ni mogoče pretvoriti v vrednost {target}."),
        1061 => format!("Avaldise {SOURCE} tüüp ei saa olla teisendatud väärtusele {target}."),
        1062 => format!("Izteiksmes {SOURCE} tipu nevar pārveidot par {target} vērtību."),
        1063 => format!("Išraiškos {SOURCE} tipas negali būti konvertuotas į reikšmę {target}."),
        1066 => format!("Không thể chuyển đổi loại biểu thức {SOURCE} sang một giá trị {target}."),
        2052 => format!("无法将表达式 {SOURCE} 的类型转换为 {target} 值。"),
        2070 => format!("Não é possível converter o tipo da expressão {SOURCE} num valor de {target}."),
        9242 => format!("Izraz {SOURCE} ne može da konvertuje tip u vrednost {target}."),
        _ => return None,
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_text_follows_the_session_language() {
        for code in [false, true] {
            for (language, start) in [
                (1030, "Udtrykket "),
                (1031, "Der Ausdruck "),
                (1033, "The expression "),
                (1036, "L'expression "),
                (1043, "Typeconversie "),
                (2055, "Der Ausdruck "),
                (2057, "The expression "),
                (3079, "Der Ausdruck "),
                (3081, "The expression "),
                (1053, "Uttrycket "),
                (2070, "Não é possível converter o tipo da "),
                (1041, "式 "),
                (9242, "Izraz "),
                // No text of its own: the English one.
                (1025, "The expression "),
            ] {
                let message = text_conversion_text(language, code);
                assert!(message.starts_with(start), "{language}: {message}");
                assert_eq!(message.contains("NavCode"), code);
            }
        }
    }

    #[test]
    fn only_a_cell_the_other_rules_do_not_answer_marks_the_entry() {
        let (number, truth, span) = (Value::Integer(3), Value::Boolean(true), Value::Duration(65));
        for (language, v, code, place, clean) in [
            (1033, &truth, true, FROM_VARIABLE | AT_ASSIGNMENT, true),
            (2057, &truth, true, FROM_VARIABLE | AT_ASSIGNMENT, false),
            (2057, &truth, false, FROM_VARIABLE | AT_ASSIGNMENT, true),
            (1031, &number, false, FROM_VARIABLE | AT_ASSIGNMENT, false),
            (1033, &span, false, 0, true),
            (1033, &truth, false, 0, false),
            (2057, &span, false, FROM_VARIABLE | INTO_FIELD, false),
            (1033, &number, false, BUILTIN_ARGUMENT, false),
            (1033, &number, false, BUILTIN_ARGUMENT | COLLECTION_ARGUMENT, true),
            (1033, &span, false, BUILTIN_ARGUMENT | COLLECTION_ARGUMENT, false),
            (2057, &number, false, BY_VALUE_ARGUMENT, false),
            (2057, &span, false, BY_VALUE_ARGUMENT, true),
        ] {
            let answered = answered_without_entry(language, v, code, place);
            assert_eq!(answered, clean, "{language} {v:?} {code} {place}");
        }
    }
}
