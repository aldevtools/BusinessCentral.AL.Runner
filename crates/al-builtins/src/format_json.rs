//! `Format` of a JsonObject, JsonArray, JsonValue or JsonToken (moved out of `format::format_value`).
//!
//! Entry points: `format_json` (a standard format number), `under_format_string`, `with_length`.

use crate::assumptions::{Assumption, assume};
use crate::format::{FormatCtx, FormatFail, no_such_format, region_in_force};
use crate::json::{Handle, JsonNode, Scalar};
use crate::value::{LibraryValue, Value};

/// A JSON value formats as its compact text, the one `WriteTo` gives, in the standard formats 0, 1 and 2; no other number exists
/// for a Json type. Pinned: an empty JsonObject is `{}` and a null token `null`
/// (corpus:"Probe Type Forms"/Clear_JsonTypes_GiveFreshUnassigned, BC 27.5), an object or array gives its compact text, and the
/// arms below. The rest of the rule runs through the assumption `format-json-any-content`.
pub(crate) fn format_json(name: &str, l: &Handle, standard: i32, language: i32) -> Result<String, FormatFail> {
    let l = &crate::json::node_handle(l);
    if let LibraryValue::Json(c) = &*l.borrow() {
        if let Some(why) = c.unpinned {
            return Err(FormatFail::Unsupported(why.to_string()));
        }
        c.assumed.into_iter().for_each(assume);
    }
    match standard {
        0 | 1 | 2 | 9 => {}
        -1 | 3..=8 | 10 => return Err(no_number(name, standard, language)),
        _ => return unmeasured_number(name, l, standard, language),
    }
    let container = matches!(&*l.borrow(), LibraryValue::Json(c)
        if matches!(&c.node, JsonNode::Object(k) if !k.is_empty()) || matches!(&c.node, JsonNode::Array(_)));
    if let Some(answer) = standard_1_2_or_9(name, l, standard, container, language) {
        return answer;
    }
    if container {
        return write(l);
    }
    // A JsonValue that holds a value (or was set to null) formats as its WriteTo text at standard formats 0, 1 and 2,
    // for every kind of value: numbers, Char and Option as numbers, text quoted and escaped, dates and times as JSON
    // strings; standard format 9 raises InvalidStandardFormat, also for null (json/json/
    // corpus:"LT Y44 Format JsonValue" FormatJsonValue_Numbers corpus:"LT Y44 Format JsonValue"/FormatJsonValue_Numbers, _TextLike corpus:"LT Y44 Format JsonValue"/FormatJsonValue_TextLike, _DateTime corpus:"LT Y44 Format JsonValue"/FormatJsonValue_DateTime,
    // _StandardFormats_Scalars corpus:"LT Y44 Format JsonValue"/FormatJsonValue_StandardFormats_Scalars, _StandardFormats_DatesAndNull corpus:"LT Y44 Format JsonValue"/FormatJsonValue_StandardFormats_DatesAndNull).
    if name == "JsonValue" && matches!(&*l.borrow(), LibraryValue::Json(c) if matches!(c.node, JsonNode::Scalar(_))) {
        return match standard {
            9 => {
                if matches!(&*l.borrow(), LibraryValue::Json(c)
                    if matches!(c.node, JsonNode::Scalar(Scalar::Undefined | Scalar::Infinite { .. })))
                {
                    assume(Assumption::FormatJsonAnyContent);
                }
                Err(no_such_format(9, name))
            }
            _ => write(l),
        };
    }
    let held = l.borrow();
    let out = match &*held {
        LibraryValue::Json(c) => match &c.node {
            // A JsonToken over an empty object; the other types are answered above.
            JsonNode::Object(k) if k.is_empty() && standard == 9 => return Err(no_number(name, standard, language)),
            JsonNode::Object(k) if k.is_empty() => "{}".to_string(),
            // {"a":1} formats as `{"a":1}` (corpus:"Probe Json Stream Bytes"/ReadFrom_InStream_WithBomAndWithout).
            JsonNode::Object(_) | JsonNode::Array(_) => String::new(),
            JsonNode::Scalar(Scalar::Null) => "null".to_string(),
            JsonNode::Scalar(_) if standard == 9 => return Err(no_number(name, standard, language)),
            // An infinite number: its written text (json/AyJsonReadFromTolerant.al:137 `arr_neg_infinity`, `Format(T)` of `[-Infinity]`).
            JsonNode::Scalar(Scalar::Infinite { negative }) if standard == 0 => {
                crate::json::infinite_text(*negative).to_string()
            }
            JsonNode::Scalar(value) => {
                let value = value.clone();
                drop(held);
                return token_text(l, &value, standard);
            }
        },
        LibraryValue::Empty if name == "JsonObject" => "{}".to_string(),
        // A default JsonArray is `[]` (corpus:"LT PnE Platform Probes"/JsonValue_NeverTouched JsonValue_NeverTouched); a cleared
        // one is a fresh default one (corpus:"Probe Type Forms"/Clear_JsonTypes_GiveFreshUnassigned). al-runner
        // issue 5956.
        LibraryValue::Empty if name == "JsonArray" && standard == 0 => "[]".to_string(),
        // Standard format 9 of a JsonArray nobody touched raises (corpus:"LT JsT WriteTo Streams" FormatOfEmptyJsonArrays
        // `untouched format 9`).
        LibraryValue::Empty if name == "JsonArray" && standard == 9 => {
            return Err(no_such_format(9, "JsonArray"));
        }
        LibraryValue::Empty if matches!(name, "JsonValue" | "JsonToken") => "null".to_string(),
        _ => return Err(format!("Format of a {name} (standard format {standard}) is not pinned yet").into()),
    };
    Ok(out)
}

/// Standard formats 1, 2 and 9 of a JsonObject, a JsonArray or a JsonToken (json/FormatVariantJson.al:54-269, corpus PR 1863,
/// assumption `format-json-standard-formats`): 1 and 2 give the text of 0, 9 raises InvalidStandardFormat naming the declared
/// type. Measured on: an object or an array with members, an empty JsonObject or JsonArray (BC has no separate never-touched
/// state), a JsonToken holding an object, an array or a whole number, 9 of a JsonValue or JsonToken never used, and 9 of any other null
/// JsonToken (corpus PR 2578, the Format cells). `None`: another shape, which keeps the arms of [`format_json`].
fn standard_1_2_or_9(
    name: &str,
    l: &Handle,
    standard: i32,
    container: bool,
    language: i32,
) -> Option<Result<String, FormatFail>> {
    if !matches!(standard, 1 | 2 | 9) {
        return None;
    }
    let measured = match (&*l.borrow(), name) {
        (LibraryValue::Json(_), "JsonObject" | "JsonArray" | "JsonToken") if container => true,
        (LibraryValue::Json(c), "JsonObject") => matches!(&c.node, JsonNode::Object(k) if k.is_empty()),
        (LibraryValue::Json(c), "JsonToken") => match c.node {
            JsonNode::Scalar(Scalar::Val(Value::Integer(_))) => true,
            // A null raises however it came (read, `ReadFrom`, a member, `Clone`): corpus PR 2578, the Format cells.
            JsonNode::Scalar(Scalar::Null) => standard == 9,
            _ => false,
        },
        (LibraryValue::Empty, "JsonObject") => true,
        // Format 9 of a JsonArray never touched is pinned (the `LibraryValue::Empty` arm of `format_json`).
        (LibraryValue::Empty, "JsonArray") => matches!(standard, 1 | 2),
        // Never used: corpus PR 2578, json/JsonVariableObjectAndNode.al, the Format cells.
        (LibraryValue::Empty, "JsonValue" | "JsonToken") => standard == 9,
        _ => false,
    };
    if !measured {
        return None;
    }
    assume(Assumption::FormatJsonStandardFormats);
    Some(if standard == 9 {
        Err(no_such_format(9, name))
    } else {
        format_json(name, l, 0, language)
    })
}

/// The text of a JsonToken holding `value` (`l`), in a format that has one. Of a text only `"old"` is pinned
/// (corpus:"LT AY JsonToken SelectTokens"/SelectTokens_InvalidPath_2), so every text stays marked.
fn token_text(l: &Handle, value: &Scalar, standard: i32) -> Result<String, FormatFail> {
    let text = write(l)?;
    if standard != 0 || !token_text_pinned(value, &text) {
        assume(Assumption::FormatJsonAnyContent);
    }
    Ok(text)
}

/// Whether the text of a JsonToken holding `value` in format 0 is pinned: a whole number (corpus:"LT AY JsonToken SelectTokens":
/// 64-66 `1@a[0].n`, corpus:"LT AY JsonToken SelectTokens"/SelectTokens_ArrayAndValueToken_2 `7@`) and a number with a fraction as its
/// plain digits (json/AyJsonReadFromTolerant.al:163 `neg_zero_one_point_five`, `Format(T)` of -1.5).
fn token_text_pinned(value: &Scalar, text: &str) -> bool {
    match value {
        Scalar::Val(Value::Integer(_) | Value::BigInteger(_)) => true,
        Scalar::Val(Value::Decimal(d)) | Scalar::Double(d) => !d.fract().is_zero() && d.normalize().to_string() == text,
        _ => false,
    }
}

/// The error of a standard format number no Json type has. Its text is measured in English only.
fn no_number(name: &str, standard: i32, language: i32) -> FormatFail {
    assume(Assumption::FormatJsonAnyContent);
    if language == 1033 {
        no_such_format(standard, name)
    } else {
        let code = "InvalidStandardFormat";
        let probe = "the error of a standard format number a Json type lacks, in a language other than English";
        FormatFail::Error {
            message: crate::native::unpinned_text_error(code, probe).message,
            code: code.into(),
        }
    }
}

/// A standard format number no case measures (11, 100, -2). The answer is the one from before `format-json-any-content`: the text
/// of format 0 for the values of [`text_under_missing_number`], a refusal for every other value and for what only `Format` in a
/// measured number writes (an undefined value or an infinite number inside).
fn unmeasured_number(name: &str, l: &Handle, standard: i32, language: i32) -> Result<String, FormatFail> {
    if !text_under_missing_number(name, l, standard) {
        return Err(format!("Format of {name} with content (standard format {standard}) is not pinned yet").into());
    }
    // A variable nobody touched holds nothing to write.
    let holds_json = matches!(&*l.borrow(), LibraryValue::Json(_));
    if holds_json {
        let mut unread = String::new();
        crate::json::write(l, &mut unread).map_err(writer_refusal)?;
    }
    format_json(name, l, 0, language)
}

/// `Format(Json, Length, '<...>')`: BC reads neither the string, whatever it holds, nor the length, and gives the text of format
/// 0. `None` for another value, under a format region (not measured), and for a lone `<Standard Format,N>` of an existing number
/// without a length, which is `Format(Json, 0, N)`.
pub(crate) fn under_format_string(
    v: &Value,
    length: i32,
    template: &str,
    ctx: &dyn FormatCtx,
) -> Option<Result<String, FormatFail>> {
    let Value::Library(name, l) = v else { return None };
    let number = if length == 0 {
        lone_standard_format(template)
    } else {
        None
    };
    if !is_json(name.as_str())
        || region_in_force(ctx).is_some()
        || ctx.region_unpinned().is_some()
        || matches!(number, Some(0..=2))
    {
        return None;
    }
    if !number.is_some_and(|n| text_under_missing_number(name.as_str(), l, n)) {
        assume(Assumption::FormatJsonAnyContent);
    }
    Some(format_json(name.as_str(), l, 0, ctx.language()))
}

/// The N of a template that is one `<Standard Format,N>` code: the name in any case, blanks around N.
fn lone_standard_format(template: &str) -> Option<i32> {
    let (name, number) = template.strip_prefix('<')?.strip_suffix('>')?.split_once(',')?;
    let number = number.trim().parse().ok()?;
    name.eq_ignore_ascii_case("Standard Format").then_some(number)
}

/// Whether a lone `<Standard Format,N>` of a number without a format of its own stays unmarked: the runner gave the right text
/// here before `format-json-any-content` existed, so a test that passes through it keeps its clean pass. The values are the
/// containers, a null JsonToken and a variable nobody touched; for 9 only a JsonToken over an empty object.
fn text_under_missing_number(name: &str, l: &Handle, number: i32) -> bool {
    match &*crate::json::node_handle(l).borrow() {
        LibraryValue::Json(c) => match &c.node {
            JsonNode::Scalar(value) => name == "JsonToken" && number != 9 && matches!(value, Scalar::Null),
            JsonNode::Object(k) if k.is_empty() && name == "JsonToken" => true,
            _ => number != 9,
        },
        _ => name != "JsonArray" && number != 9,
    }
}

pub(crate) fn is_json(name: &str) -> bool {
    matches!(name, "JsonObject" | "JsonArray" | "JsonValue" | "JsonToken")
}

/// Whether a length other than 0 is measured for `s`, the text of a value of the type `name` in the format `standard`. BC counts UTF-16 units
/// (corpus:"LT CR Text Leads"/Utf16_SurrogatePairs, `CopyStr`), and no case formats a text with a character of two units, which
/// the length may even cut in half. Such a text refuses.
pub(crate) fn length_measured(name: &str, standard: i32, s: &str) -> bool {
    is_json(name) && matches!(standard, 0..=2) && s.chars().all(|c| c.len_utf16() == 1)
}

/// `s`, the text of a Json value, in a length other than 0: cut to it, padded on the right in a positive one.
pub(crate) fn with_length(s: &str, length: i32) -> String {
    assume(Assumption::FormatJsonAnyContent);
    let cut: String = s.chars().take(length.unsigned_abs() as usize).collect();
    let pad = usize::try_from(length).map_or(0, |n| n.saturating_sub(cut.chars().count()));
    format!("{cut}{}", " ".repeat(pad))
}

fn write(l: &Handle) -> Result<String, FormatFail> {
    let mut out = String::new();
    crate::json::write_text(l, &mut out).map_err(writer_refusal)?;
    Ok(out)
}

fn writer_refusal(signal: crate::native::Signal) -> FormatFail {
    match signal {
        crate::native::Signal::Unsupported(why) => FormatFail::Unsupported(why.into_reason()),
        _ => "Format of a JSON value the writer refuses".to_string().into(),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_lone_standard_format_code_in_any_spelling_gives_its_number() {
        for (template, number) in [
            ("<Standard Format,3>", Some(3)),
            ("<standard format, 0 >", Some(0)),
            ("<Standard Format,-1>", Some(-1)),
            ("<Standard Format,>", None),
            ("<Standard Format,3><Text>", None),
            ("<Text>", None),
            ("", None),
        ] {
            assert_eq!(lone_standard_format(template), number, "{template}");
        }
    }

    /// The error of a number no Json type has keeps its code in every language; its text is known in English only.
    #[test]
    fn the_text_of_a_missing_number_is_known_in_english_only() {
        for (language, unpinned) in [(1033, false), (1031, true), (1036, true)] {
            let FormatFail::Error { message, code } = no_number("JsonObject", 3, language) else {
                panic!("no error");
            };
            assert_eq!(code, "InvalidStandardFormat");
            let error = crate::native::AlError {
                message,
                ..Default::default()
            };
            assert_eq!(crate::native::text_unpinned(&error), unpinned, "{language}");
        }
    }
}
