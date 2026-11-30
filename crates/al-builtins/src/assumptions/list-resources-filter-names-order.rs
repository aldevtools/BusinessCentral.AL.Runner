ListResourcesFilterNamesOrder => {
    id: "list-resources-filter-names-order",
    assumed: "NavApp.ListResources(Filter) of the running app returns the names of its package's resources, each with its folder path, that the filter matches: `*` matches any run of characters, `/` included, every other character (`?` included) matches itself with its letter case, and an empty filter lists every name (al-builtins `moduleinfo.rs` `list_resources`). The pinned corpus only calls it (corpus:\"Test Misc Complete\"/NavApp_ListResources_WithFilter_Succeeds asserts no error). The order on BC is not stable (corpus PR 1757 asserts only that a filtered list keeps the order of the full list); the runner gives the package order. A filter that is not empty, does not start with `*` and names no folder refuses. The call without a filter does not take this path.",
    tests: "No Microsoft test. al-runner issue 6924: the CHF test app of an outside suite lists `*.yaml` and `*.xml` in install code and imports each in list order (AI Test Toolkit). al-runner issue 9817.",
    probe: "Corpus PR 1757 (\"LT NRS Resource Tests\", ListResources_*): names with subfolders, letter case of the filter, `?`, a backslash, `*` across folders, the order relation, in a test session and in install code.",
    awaiting: Awaiting {
        issues: &[6924, 9817],
        cases: &[r#"corpus-pr1757:"LT NRS Resource Tests""#],
        since: "2026-11-30",
    },
}
