ListResourcesFilterNamesOrder => {
    id: "list-resources-filter-names-order",
    assumed: "NavApp.ListResources(Filter) of the running app returns the names of its package's resources that the filter matches, `*` for any run of characters and `?` for one, letters compared without case, each name with its folder path, in the order of the package (al-builtins `moduleinfo.rs` `list_resources`). The pinned corpus only calls it (corpus:\"Test Misc Complete\"/NavApp_ListResources_WithFilter_Succeeds asserts no error). The call without a filter does not take this path.",
    tests: "No Microsoft test. al-runner issue 6924: the CHF test app of an outside suite lists `*.yaml` and `*.xml` in install code and imports each in list order (AI Test Toolkit). al-runner issue 9817.",
    probe: "Corpus PR PROBE_PR: `ListResources('*.xml')` over three files (names and order), letter case of the filter, `?`, resources in a subfolder.",
    awaiting: Awaiting {
        issues: &[6924, 9817],
        cases: &["no-open-probe:NavAppResourceReads"],
        since: "2026-11-30",
    },
}
