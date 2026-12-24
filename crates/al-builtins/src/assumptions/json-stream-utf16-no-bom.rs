JsonStreamUtf16NoBom => {
    id: "json-stream-utf16-no-bom",
    assumed: "ReadFrom(InStream) of JsonObject, JsonArray, JsonToken and JsonValue on a text in which every second character is NUL and every other one is ASCII (UTF-16 little endian without a byte order mark read as UTF-8), whatever encoding the stream states, with the result used or as a statement, reads these shapes: an object, an array, a string of printable ASCII characters and an integer of one digit, with spaces, tabs, carriage returns and line feeds between the tokens. A number at the root is its first digit and the rest is ignored; a number of more than one character inside an object or array is not a valid JSON token. A string and a key keep a NUL in front of the first character and after each one. A JsonObject reads an object, a JsonArray an array, a JsonValue a string or an integer, a JsonToken all of them, and a JsonToken ignores text after an object. The words true, false and null, a minus sign and a backslash in a string are not a valid JSON token: false with that error as the last error, or the error as a statement. Every other shape refuses.",
    tests: "No Microsoft test. al-runner issue 10597. Corpus PR 2680 (open), tests/al-language/json/JsonReadFromUtf16NoBom.al, codeunit 'LT JsU ReadFrom Utf16NoBom', measured on a local BC of major 28 with a standalone app; the CI run of the probe PR is the evidence for the other majors.",
    probe: "Corpus PR 2680. Still to measure: non-ASCII and control characters.",
    awaiting: Awaiting {
        issues: &[10597],
        cases: &[r#"corpus-pr2680:"LT JsU ReadFrom Utf16NoBom""#],
        since: "2026-12-24",
    },
}
