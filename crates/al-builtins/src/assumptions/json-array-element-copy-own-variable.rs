JsonArrayElementCopyOwnVariable => {
    id: "json-array-element-copy-own-variable",
    assumed: "The copy `CopyArray` makes of a JsonObject, JsonArray, JsonValue or JsonToken element, and the copy an array passed by value makes of it, is a variable of its own over the same node (al-builtins `json::wrapper_copy`, the only site). A member added through one of the two shows in the other. `ReadFrom` and `SetValue` on one give that one a new node and leave the other. The element may be initialized, never used, or already a member of a JsonObject. Not covered, main's answer: `Clear` written on such an element (follow-up issue), the `Path` of a JsonValue that was added to a container, and every copy that is not made by these two (`:=`, a by-value parameter, a return value, a codeunit global, a Variant, a List, a Dictionary). Not measured: `ReadFromYaml` and `ReadFrom(InStream)` on such a copy write the shared node in place, and a `ReadFrom` whose text does not parse keeps the node.",
    tests: "No Microsoft test. Measured with a standalone probe app on a service tier of the 28 series, minor 5: 12 ways to copy, 3 states of the source, 11 operations and 4 Json types (runner issue 11229).",
    probe: "Corpus PR 2578 (draft), json/JsonArrayCopySharing{Object,Array,Value,Token}.al: per type, way to copy and source state, what a change, a `ReadFrom`, a `Clear` and a child token's `Path` show in the source and the copy, on every supported major.",
    awaiting: Awaiting {
        issues: &[11229],
        cases: &[
            r#"corpus-pr2578:"JQ JO Tests""#,
            r#"corpus-pr2578:"JQ JA Tests""#,
            r#"corpus-pr2578:"JQ JV Tests""#,
            r#"corpus-pr2578:"JQ JT Tests""#,
        ],
        since: "2026-12-23",
    },
}
