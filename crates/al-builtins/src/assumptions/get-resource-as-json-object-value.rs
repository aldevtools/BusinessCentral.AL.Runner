GetResourceAsJsonObjectValue => {
    id: "get-resource-as-json-object-value",
    assumed: "NavApp.GetResourceAsJson(Name) of a resource of the running app that holds a JSON object returns that object as JsonObject.ReadFrom(Text) reads the resource's text (al-builtins `moduleinfo.rs` `get_resource_as_json`, `json/resource.rs`). The pinned corpus measures three objects in a test session, one with a repeated key (corpus:\"LT NRS Resource Tests\"/GetResourceAsJson_Values_TestSession); the same reads in install code do not run yet. Corpus PR 2300 reads objects both ways: a trailing comma, single quotes, a repeated key, and text or a comment behind the object. The errors are the entry `resource-json-one-error`.",
    tests: "No Microsoft test. al-runner issue 6924: the CHF test app of an outside suite reads its eval resources in install code. al-runner issue 9817.",
    probe: "Corpus PR 1757 (\"LT NRS Resource Tests\", GetResourceAsJson_Values_*): `GetResourceAsJson` of JSON object resources asserted with `WriteTo` and the typed reads, in a test session and in install code.",
    awaiting: Awaiting {
        issues: &[6924, 9817],
        cases: &[r#"corpus-pr1757:"LT NRS Resource Tests""#],
        since: "2026-11-30",
    },
}
