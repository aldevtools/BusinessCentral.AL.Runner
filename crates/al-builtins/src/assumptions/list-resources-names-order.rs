ListResourcesNamesOrder => {
    id: "list-resources-names-order",
    assumed: "NavApp.ListResources() with no argument, and ListResources('') on the package of the pinned cells (the thirteen names of \"LT NRS Resource Tests\"), of the running app, returns the name of every resource of its package, each with its folder path (al-builtins `moduleinfo.rs` `list_resources`). The pinned corpus only calls it (corpus:\"Test Misc Complete\"/NavApp_ListResources_NoFilter_Succeeds asserts no error). The order on BC is not stable (corpus PR 1757 asserts only that a filtered list keeps the order of the full list); the runner gives the package order. A call with another filter does not take this path.",
    tests: "No Microsoft test. al-runner issue 6924: the CHF test app of an outside suite reads its eval resources in install code. al-runner issue 9817.",
    probe: "Corpus PR 1757 (\"LT NRS Resource Tests\", ListResources_*): `list()` of a package with resources in subfolders, and the order relation, in a test session and in install code.",
    awaiting: Awaiting {
        issues: &[6924, 9817],
        cases: &[r#"corpus-pr1757:"LT NRS Resource Tests""#],
        since: "2026-11-30",
    },
}
