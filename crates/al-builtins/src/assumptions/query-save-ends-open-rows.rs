QuerySaveEndsOpenRows => {
    id: "query-save-ends-open-rows",
    assumed: "SaveAsXml, SaveAsCsv and SaveAsJson of a query variable that is open write the whole file and leave the variable without rows: the next Read returns false, or raises the metadata-changed error when OnBeforeOpen set a filter in that save, and a column has no row. Open runs the query again. A static save does not touch an open variable.",
    tests: "No Microsoft test: no save of an open query was found.",
    probe: "Corpus branch al-runtime-rs-query-virtual (pull request not open yet), codeunit \"Query Save While Open\"",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"no-open-probe:query-save-ends-open-rows"#],
        since: "2026-12-25",
    },
}
