FieldNoIgnoresGlobalFilterGroupOne => {
    id: "fieldno-ignores-global-filter-group-one",
    assumed: "Record.FieldNo answers the same whatever filter another variable of the table holds in filter group 1: on a fresh variable, on the setter in group 0 and 1, after the filter was taken back, on a temporary record and a by-var record. REFUSED, as before: TableName, TableCaption, FieldCaption and FieldName in that state (measured on a fresh variable only).",
    tests: "No Microsoft test: al-runner issue 9809.",
    probe: "Corpus pull request 1751, open: tests/al-language/record/filters/FieldNoGlobalFilter.al, all five tests green on local Business Central 27, 28 and 29.",
    awaiting: Awaiting {
        issues: &[9809],
        cases: &[r#"corpus-pr1751:"REC FNG Metadata""#],
        since: "2026-11-30",
    },
}
