FieldNoIgnoresGlobalFilterGroupOne => {
    id: "fieldno-ignores-global-filter-group-one",
    assumed: "Record.FieldNo answers the same while another variable of the table holds filters in filter group 1 on Integer fields only, in any measured form (SetFilter, SetRange, SetView; key field or not; a group 2 filter next to them): on a fresh variable, on the setter in group 0 and 1, after the filter was taken back, on a temporary record and a by-var record. A filter on any other field type keeps the refusal. REFUSED, as before: TableName, TableCaption, FieldCaption and FieldName in that state (measured on a fresh variable only).",
    tests: "No Microsoft test: al-runner issue 9809.",
    probe: "Corpus pull requests 1751 (merged, FieldNoGlobalFilter.al) and 1781 (open, FieldNoGlobalFilterForms.al): all tests green on every Business Central version the corpus matrix covers, and on local containers of those versions.",
    awaiting: Awaiting {
        issues: &[9809],
        cases: &[r#"corpus-pr1781:"REC FNF Forms""#],
        since: "2026-11-30",
    },
}
