GetResourceAsJsonObjectValue => {
    id: "get-resource-as-json-object-value",
    assumed: "NavApp.GetResourceAsJson(Name) of a resource of the running app that holds a JSON object returns that object as JsonObject.ReadFrom reads the resource's text (al-builtins `moduleinfo.rs` `get_resource_as_json`). The pinned corpus measures the errors, not this object read: a missing resource, an ASCII text that is not JSON, a whole array, a whole number and a byte order mark before a whole object, each read by `GetResourceAsJson(Name)` or `GetResourceAsJson(Name, TextEncoding::UTF8)` (session-system/NavAppResourceListJson.al:323,329; corpus:\"W5 NavApp Resource Tests\"/GetResourceAsJson_NotJson, corpus:\"LT NRS Resource Tests\"/GetResourceAsJson_Values_TestSession); those errors run without this entry. An array, a number or a byte order mark before an object read with another text encoding, an array or number with text after it, a byte order mark before anything but a whole object (also before an object with a repeated key), a resource that is not ASCII and not JSON, and JSON that is a string, a boolean or null keep their refusal.",
    tests: "No Microsoft test. al-runner issue 6924: the CHF test app of an outside suite reads its eval resources in install code. al-runner issue 9817.",
    probe: "Corpus PR 1757 (\"LT NRS Resource Tests\", GetResourceAsJson_Values_*): `GetResourceAsJson` of JSON object resources asserted with `WriteTo` and the typed reads, in a test session and in install code.",
    awaiting: Awaiting {
        issues: &[6924, 9817],
        cases: &[r#"corpus-pr1757:"LT NRS Resource Tests""#],
        since: "2026-11-30",
    },
}
