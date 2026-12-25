GetResourceAsJsonObjectValue => {
    id: "get-resource-as-json-object-value",
    assumed: "NavApp.GetResourceAsJson(Name) of a resource of the running app that holds a JSON object returns that object as JsonObject.ReadFrom reads the resource's text (al-builtins `moduleinfo.rs` `get_resource_as_json`). When the first member is repeated directly after itself, both values being digits within an Integer, the later value stays (`json/resource_text.rs`). The pinned corpus measures three objects in a test session, one of them with such a repeated key (corpus:\"LT NRS Resource Tests\"/GetResourceAsJson_Values_TestSession); the same reads in install code do not run yet, and this entry marks every object. The errors are measured and carry no mark: a missing resource, an ASCII text that is not JSON, an array with elements, digits within an Integer, and an object with a character outside ASCII behind a UTF-8 byte order mark. Refused: a repeated key anywhere else, of other values, or with a text encoding named; every other root that is no object; every other text that is not ASCII and not JSON.",
    tests: "No Microsoft test. al-runner issue 6924: the CHF test app of an outside suite reads its eval resources in install code. al-runner issue 9817.",
    probe: "Corpus PR 1757 (\"LT NRS Resource Tests\", GetResourceAsJson_Values_*): `GetResourceAsJson` of JSON object resources asserted with `WriteTo` and the typed reads, in a test session and in install code.",
    awaiting: Awaiting {
        issues: &[6924, 9817],
        cases: &[r#"corpus-pr1757:"LT NRS Resource Tests""#],
        since: "2026-11-30",
    },
}
