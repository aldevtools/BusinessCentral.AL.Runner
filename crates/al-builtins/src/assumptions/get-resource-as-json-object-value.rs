GetResourceAsJsonObjectValue => {
    id: "get-resource-as-json-object-value",
    assumed: "NavApp.GetResourceAsJson(Name) of a resource of the running app that holds a JSON object returns that object as JsonObject.ReadFrom(Text) reads the resource's text (al-builtins `moduleinfo.rs` `get_resource_as_json`, `json/resource.rs`). The pinned corpus measures three objects in a test session, one with a repeated key (corpus:\"LT NRS Resource Tests\"/GetResourceAsJson_Values_TestSession); the same reads in install code do not run yet. Corpus PR 2300 reads objects both ways: a trailing comma, single quotes, a repeated key, and text or a comment behind the object. Corpus PR 2797 adds empty array elements, Infinity, a raw tab in a string, a form feed behind a colon, a comment behind the brace, 01.5 (not JSON), white space, and zero bytes (`json-read-from-alike`), and measures that without an encoding the resource is read one character per byte, as GetResourceAsText reads it. The errors are the entry `resource-json-one-error`.",
    tests: "No Microsoft test. al-runner issue 6924: the CHF test app of an outside suite reads its eval resources in install code. al-runner issue 9817.",
    probe: "Corpus PR 1757 (\"LT NRS Resource Tests\", GetResourceAsJson_Values_*): `GetResourceAsJson` of JSON object resources asserted with `WriteTo` and the typed reads, in a test session and in install code. Corpus PR 2797, codeunit 93056 \"Resource Json Tests\", GetResourceAsJson_Object_*, _RepeatedKey_* and _Encoding_OutsideAscii.",
    awaiting: Awaiting {
        issues: &[6924, 9817],
        cases: &[
            r#"corpus-pr1757:"LT NRS Resource Tests""#,
            r#"corpus-pr2797:"Resource Json Tests""#,
        ],
        since: "2026-11-30",
    },
}
