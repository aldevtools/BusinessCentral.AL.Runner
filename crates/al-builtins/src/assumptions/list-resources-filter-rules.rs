ListResourcesFilterRules => {
    id: "list-resources-filter-rules",
    assumed: "NavApp.ListResources(Filter) of the running app compares characters in their case. A filter without `*` lists the names that contain it. A filter with `*` lists the names that start with the text before the first `*` and hold each later character of the filter, each at its first occurrence after the one before, gaps allowed; a final `*` needs at least one more character, else the last character found ends the name (al-builtins `moduleinfo.rs` `listed`). A call takes this id when that answer differs, for a name of the package, from what the pinned cells alone say (`listed_by_pin`): the whole name, `*` for any run of characters, and without `*` or `/` the file one folder deep.",
    tests: "No Microsoft test. al-runner issue 10804 (corpus probe of the filter matrix).",
    probe: "Corpus PR 2299 (\"ListRes Matrix Tests\", NavAppResourceMatrix.al): 99 filters, measured on local BC on the 27, 28 and 29 series; install code reads the same lists as a test.",
    awaiting: Awaiting {
        issues: &[10804],
        cases: &[r#"corpus-pr2299:"ListRes Matrix Tests""#],
        since: "2026-12-22",
    },
}
