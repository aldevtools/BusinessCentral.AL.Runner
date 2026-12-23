JsonArrayElementCopyOwnVariable => {
    id: "json-array-element-copy-own-variable",
    assumed: "The copy `CopyArray` makes of a JsonObject, JsonArray, JsonValue or JsonToken element, and the copy an array passed by value makes of it, is a variable of its own over the same node (al-builtins `json::wrapper_copy`, the only site). A member added through one of the two shows in the other. `ReadFrom` (Text or InStream), `ReadFromYaml`, `SetValue`, `SetValueToNull` and `SetValueToUndefined` on one give that one a new node and leave the other. A `ReadFrom` whose text does not parse leaves both over the node they shared. The element may be initialized, never used, or already a member of a JsonObject. Not covered, main's answer: `Clear` written on such an element (follow-up issue), the `Path` of a JsonValue that was added to a container, `JsonValue.ReadFrom(InStream)` of a string (refused), and every copy that is not made by these two (`:=`, a by-value parameter, a return value, a codeunit global, a Variant, a List, a Dictionary).",
    tests: "No Microsoft test. Measured with a standalone probe app on a service tier of the 28 series, minor 5: 12 ways to copy, 3 states of the source, 11 operations and 4 Json types; and with a second app, the stream, YAML, null, undefined and failed-read writes on the two array copies (runner issue 11229).",
    probe: "Corpus PR 2578 (draft), json/JsonArrayCopySharing{Object,Array,Value,Token,Writes}.al: per type, way to copy and source state, what a change, a `ReadFrom`, a `Clear` and a child token's `Path` show in the source and the copy, and what a stream, YAML, null, undefined and failed-read write shows, on every supported major.",
    awaiting: Awaiting {
        issues: &[11229],
        cases: &[
            r#"corpus-pr2578:"JQ JO Tests""#,
            r#"corpus-pr2578:"JQ JA Tests""#,
            r#"corpus-pr2578:"JQ JV Tests""#,
            r#"corpus-pr2578:"JQ JT Tests""#,
            r#"corpus-pr2578:"JQ JO Write Tests""#,
            r#"corpus-pr2578:"JQ JA Write Tests""#,
            r#"corpus-pr2578:"JQ JV Write Tests""#,
            r#"corpus-pr2578:"JQ JT Write Tests""#,
        ],
        since: "2026-12-23",
    },
}
