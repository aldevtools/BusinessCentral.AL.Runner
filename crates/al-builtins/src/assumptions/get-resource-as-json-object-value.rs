GetResourceAsJsonObjectValue => {
    id: "get-resource-as-json-object-value",
    assumed: "NavApp.GetResourceAsJson(Name) of a resource of the running app that holds a JSON object returns that object as JsonObject.ReadFrom reads the resource's text (al-builtins `moduleinfo.rs` `get_resource_as_json`). The pinned corpus measures only the errors: a missing resource and a text that is not JSON (corpus:\"W5 NavApp Resource Tests\"/GetResourceAsJson_NotJson). A resource that is not ASCII and not JSON, or JSON that is not an object, keeps its refusal.",
    tests: "No Microsoft test. al-runner issue 6924: the CHF test app of an outside suite reads its eval resources in install code. al-runner issue 9817.",
    probe: "Corpus PR PROBE_PR: `GetResourceAsJson` of a resource that holds a JSON object, asserted with `WriteTo`.",
    awaiting: Awaiting {
        issues: &[6924, 9817],
        cases: &["no-open-probe:NavAppResourceReads"],
        since: "2026-11-30",
    },
}
