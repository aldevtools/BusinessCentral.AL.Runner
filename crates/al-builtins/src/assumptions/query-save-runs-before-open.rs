QuerySaveRunsBeforeOpen => {
    id: "query-save-runs-before-open",
    assumed: "SaveAsXml, SaveAsCsv and SaveAsJson of a query variable, and the static Query.SaveAsXml and Query.SaveAsCsv, run the trigger OnBeforeOpen once on every save, with the result used or not, and a filter it sets replaces the one set before and applies to the file that save writes. An error of the trigger writes the start of the file (XML: the empty document; CSV: the header line) and is raised, or answered with No and kept as the last error when the result is used.",
    tests: "No Microsoft test: the queries of the System Application that are saved have no OnBeforeOpen.",
    probe: "Corpus branch al-runtime-rs-query-virtual (pull request not open yet), codeunit \"Query Save Trigger\"",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"no-open-probe:query-save-runs-before-open"#],
        since: "2026-12-24",
    },
}
