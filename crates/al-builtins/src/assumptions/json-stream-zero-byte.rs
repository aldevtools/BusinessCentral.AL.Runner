JsonStreamZeroByte => {
    id: "json-stream-zero-byte",
    assumed: "ReadFrom(InStream) of JsonObject, JsonArray, JsonToken and JsonValue, on a stream with zero bytes, whatever encoding the stream states: a zero byte between two tokens, before or after the document is skipped like a blank. A string and a key keep it. Anywhere else it ends the token: a number at the root is read up to it and the rest is ignored, and a number, the words true, false and null, a sign or an escape with a zero byte inside is not a valid JSON token. An answer of false that the code uses leaves the error of the statement form as the last error. This covers text that OutStream.Write(Text) wrote and UTF-16 little endian bytes without a byte order mark read as UTF-8. On a stream that starts with a string, a JsonValue and a JsonToken read it also as a statement and followed by more text; a JsonObject statement refuses. A zero byte in a single-quoted string refuses.",
    tests: "No Microsoft test. al-runner issue 10597. Corpus PR 2680 (open), tests/al-language/json/JsonReadFromUtf16NoBom.al, codeunit 'LT JsU ReadFrom Utf16NoBom'. Corpus PR 2732 (merged, not pinned), tests/al-language/json/json/JsonReadFromZeroBytes.al, codeunit 'JSON ReadFrom ZeroByte Tests'. Both measured on a local BC of major 28 with standalone apps; the CI runs of the probe PRs are the evidence for the other majors.",
    probe: "Corpus PR 2680 and corpus PR 2732. Still to measure: non-ASCII and control characters next to a zero byte.",
    awaiting: Awaiting {
        issues: &[10597],
        cases: &[r#"corpus-pr2680:"LT JsU ReadFrom Utf16NoBom""#, r#"corpus-pr2732:"JSON ReadFrom ZeroByte Tests""#],
        since: "2026-12-24",
    },
}
