//! `ReadFrom(InStream)` of the four JSON types: the text the stream holds, and what each type does with a stream whose
//! first token is a string.

use super::{JsonNode, ReadInto, Reader, Scalar, error, parse_at, with_node};
use crate::assumptions::{Assumption, assume};
use crate::native::{Ctx, Signal, unsupported};
use crate::value::Value;

/// The rest of the text of `stream`, for `ReadFrom(InStream)` of the type `want` names (`read_from`). A stream whose first
/// token is a string reads only where it is pinned:
/// - JsonObject, statement form: the error "JSON tokens of type 'String' ..." (what is left after a partial read of
///   `{"a":2}`, corpus:"Probe Json Stream Bytes"/ReadFrom_InStream_AfterPartialRead_ReadsTheRest, `ReadFrom_InStream_AfterPartialRead_ReadsTheRest`);
/// - JsonValue, result used, the stream holds one whole string: read as that value (corpus:"LT P101 Streams"/P101_ValueStreams,
///   corpus:"LT P101 Streams"/P101_ValueStreams, `read_ok` Yes, `read_back` "hello");
/// - JsonToken, result used, a string followed by more text: read as that value (corpus:"LT P101 Streams"/P101_TokenStreams,
///   `text_ok` Yes, `text_isvalue` Yes; `"text"` is written over `{"a":[1,2,{"b":null}]}`, and CreateOutStream does not
///   empty a Blob, corpus:"Probe Streams Contracts"/BlobField_CreateOutStream_DoesNotEmptyExistingData, so the stream
///   holds `"text"1,2,{"b":null}]}`);
/// - JsonToken, result used, the stream holds one whole string: read as that value (corpus:"LT P166 Json Token Stream"/JsonToken_ReadFromStream_Scalars,
///   corpus:"LT P166 Json Token Stream"/JsonToken_ReadFromStream_Scalars, `string_json` `"s"`, `string_isValue` Yes).
///
/// Every other shape without a zero byte is refused: a JsonArray, the JsonObject result used, the JsonValue and JsonToken
/// statement forms, and a JsonValue string followed by more text.
pub(super) fn stream_text(c: &mut dyn Ctx, stream: &mut Value, want: Option<&str>) -> Result<String, Signal> {
    let text = crate::stream::read_serialised_text(stream)?;
    let into = ReadInto::of(want);
    // With a zero byte every type reads a string-first stream like any other text (`Assumption::JsonStreamZeroByte`).
    if text.contains('\0') {
        // A statement read of a whole string has no other unpinned step, so it is flagged here (`parse_at`).
        if text.trim_start().starts_with('"') && matches!(into, ReadInto::Value | ReadInto::Token) && !c.ret_used() {
            assume(Assumption::JsonStreamZeroByte);
        }
        return Ok(text);
    }
    if !text.trim_start().starts_with('"') {
        return Ok(text);
    }
    match (into, c.ret_used()) {
        (ReadInto::Object, false) => Err(error(
            "JSON tokens of type 'String' are not supported by this implementation.",
            "InvalidJsonType",
        )),
        (ReadInto::Value, true) if first_string(&text, into)? == Some(true) => Ok(text),
        (ReadInto::Token, true) if first_string(&text, into)?.is_some() => Ok(text),
        _ => unsupported(
            "ReadFrom(InStream) on a stream that starts with a string token, for this type, result use or rest of the \
             text (not pinned)",
        ),
    }
}

/// For a `text` whose first value is a JSON string, as `ReadFrom(InStream)` of `into` reads it: whether only blanks follow
/// it (`Some(true)`) or more text (`Some(false)`); `None` when the first value is no string.
fn first_string(text: &str, into: ReadInto) -> Result<Option<bool>, Signal> {
    Ok(match parse_at(text, Reader::ReadFromStream, Some(into))? {
        Some((h, whole)) if with_node(&h, |n| matches!(n, JsonNode::Scalar(Scalar::Val(Value::Text(_))))) => {
            Some(whole)
        }
        _ => None,
    })
}
