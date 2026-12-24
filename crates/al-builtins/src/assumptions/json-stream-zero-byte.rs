JsonStreamZeroByte => {
    id: "json-stream-zero-byte",
    assumed: "ReadFrom(InStream) of JsonObject, JsonArray, JsonToken and JsonValue, on a stream with zero bytes, whatever encoding the stream states: a zero byte between two tokens, before or after the document is skipped like a blank. A string in either quote and a quoted key keep it, and keep the control characters next to it. An unquoted key ends at it. Anywhere else it ends the token: a number at the root is read up to it and the rest is ignored, and a number, the words true, false and null, a sign or an escape with a zero byte inside is not a valid JSON token. On such a stream a number that starts or ends with its decimal point, a hexadecimal number, -Infinity, undefined and an empty array element read as a member, an element and the root, and a root that starts with a comma is undefined. An answer of false that the code uses leaves the error of the statement form as the last error, also for JSON of another kind. This covers text that OutStream.Write(Text) wrote and UTF-16 little endian bytes without a byte order mark read as UTF-8.",
    tests: "No Microsoft test. al-runner issue 10597. Corpus PR 2680 (open), tests/al-language/json/JsonReadFromUtf16NoBom.al, codeunit 'LT JsU ReadFrom Utf16NoBom'. Corpus PR 2732 (merged, not pinned), tests/al-language/json/json/JsonReadFromZeroBytes.al, codeunit 'JSON ReadFrom ZeroByte Tests'. Both measured on a local BC of major 28 with standalone apps; the CI runs of the probe PRs are the evidence for the other majors.",
    probe: "Corpus PR 2680 and corpus PR 2732. Measured next to a zero byte: tab, line feed and carriage return between tokens; tab, line feed and the characters 1 and 31 inside strings. Still to measure: non-ASCII characters and a form feed.",
    awaiting: Awaiting {
        issues: &[10597],
        cases: &[r#"corpus-pr2680:"LT JsU ReadFrom Utf16NoBom""#, r#"corpus-pr2732:"JSON ReadFrom ZeroByte Tests""#],
        since: "2026-12-24",
    },
}
