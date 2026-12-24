//! `Format` of a JsonObject, JsonArray, JsonValue or JsonToken (moved out of `format::format_value`).
//!
//! Entry points: `format_json`.

use crate::format::FormatFail;
use crate::json::{Handle, JsonNode, Scalar};
use crate::value::{LibraryValue, Value};

/// A JSON value formats as its compact text. Pinned: an empty JsonObject is `{}` and a null token `null`
/// (corpus:"Probe Type Forms"/Clear_JsonTypes_GiveFreshUnassigned, BC 27.5); an object or array
/// gives its compact text; any other value is not pinned.
pub(crate) fn format_json(name: &str, l: &Handle, standard: i32) -> Result<String, FormatFail> {
    let l = &crate::json::node_handle(l);
    if let LibraryValue::Json(c) = &*l.borrow() {
        if let Some(why) = c.unpinned {
            return Err(FormatFail::Unsupported(why.to_string()));
        }
    }
    let container = matches!(&*l.borrow(), LibraryValue::Json(c)
        if matches!(&c.node, JsonNode::Object(k) if !k.is_empty()) || matches!(&c.node, JsonNode::Array(_)));
    if let Some(answer) = standard_1_2_or_9(name, l, standard, container) {
        return answer;
    }
    if container {
        return write(l);
    }
    if name == "JsonValue" && matches!(&*l.borrow(), LibraryValue::Json(c) if matches!(c.node, JsonNode::Scalar(_))) {
        return json_value_scalar(l, standard);
    }
    let out = match &*l.borrow() {
        LibraryValue::Json(c) => match &c.node {
            JsonNode::Object(k) if k.is_empty() => "{}".to_string(),
            // {"a":1} formats as `{"a":1}` (corpus:"Probe Json Stream Bytes"/ReadFrom_InStream_WithBomAndWithout).
            JsonNode::Object(_) | JsonNode::Array(_) => String::new(),
            JsonNode::Scalar(Scalar::Null) => "null".to_string(),
            // A JsonToken holding a whole number formats as its digits (corpus:"LT AY JsonToken SelectTokens":
            // 64-66 `1@a[0].n`, corpus:"LT AY JsonToken SelectTokens"/SelectTokens_ArrayAndValueToken_2 `7@`).
            JsonNode::Scalar(Scalar::Val(Value::Integer(n))) if name == "JsonToken" && standard == 0 => n.to_string(),
            JsonNode::Scalar(Scalar::Val(Value::BigInteger(n))) if name == "JsonToken" && standard == 0 => {
                n.to_string()
            }
            // A JsonToken holding a number with a fraction formats as its digits (json/AyJsonReadFromTolerant.al:163
            // `neg_zero_one_point_five`, `Format(T)` of -1.5). A whole number read as a double (`1.0`) is not pinned.
            JsonNode::Scalar(Scalar::Val(Value::Decimal(d)) | Scalar::Double(d))
                if name == "JsonToken" && standard == 0 && !d.fract().is_zero() =>
            {
                d.normalize().to_string()
            }
            // A JsonToken holding an infinite number formats as its written text (json/AyJsonReadFromTolerant.al:137
            // `arr_neg_infinity`, `Format(T)` of `[-Infinity]`).
            JsonNode::Scalar(Scalar::Infinite { negative }) if name == "JsonToken" && standard == 0 => {
                crate::json::infinite_text(*negative).to_string()
            }
            _ => {
                return Err(
                    format!("Format of {name} with content (standard format {standard}) is not pinned yet").into(),
                );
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
            return Err(crate::format::no_such_format(9, "JsonArray"));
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
fn standard_1_2_or_9(name: &str, l: &Handle, standard: i32, container: bool) -> Option<Result<String, FormatFail>> {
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
    crate::assumptions::assume(crate::assumptions::Assumption::FormatJsonStandardFormats);
    Some(if standard == 9 {
        Err(crate::format::no_such_format(9, name))
    } else {
        format_json(name, l, 0)
    })
}

/// A JsonValue that holds a value (or was set to null) formats as its WriteTo text at standard formats 0, 1 and 2,
/// for every kind of value: numbers, Char and Option as numbers, text quoted and escaped, dates and times as JSON
/// strings; standard format 9 raises InvalidStandardFormat, also for null (json/json/
/// corpus:"LT Y44 Format JsonValue" FormatJsonValue_Numbers corpus:"LT Y44 Format JsonValue"/FormatJsonValue_Numbers, _TextLike corpus:"LT Y44 Format JsonValue"/FormatJsonValue_TextLike, _DateTime corpus:"LT Y44 Format JsonValue"/FormatJsonValue_DateTime,
/// _StandardFormats_Scalars corpus:"LT Y44 Format JsonValue"/FormatJsonValue_StandardFormats_Scalars, _StandardFormats_DatesAndNull corpus:"LT Y44 Format JsonValue"/FormatJsonValue_StandardFormats_DatesAndNull). Formats 3 to 8 are not pinned.
fn json_value_scalar(l: &Handle, standard: i32) -> Result<String, FormatFail> {
    match standard {
        0..=2 => write(l),
        9 => Err(crate::format::no_such_format(9, "JsonValue")),
        _ => Err(format!("Format of JsonValue with content (standard format {standard}) is not pinned yet").into()),
    }
}

fn write(l: &Handle) -> Result<String, FormatFail> {
    let mut out = String::new();
    match crate::json::write_text(l, &mut out) {
        Ok(()) => Ok(out),
        Err(crate::native::Signal::Unsupported(why)) => Err(FormatFail::Unsupported(why.into_reason())),
        Err(_) => Err("Format of a JSON value the writer refuses".to_string().into()),
    }
}
