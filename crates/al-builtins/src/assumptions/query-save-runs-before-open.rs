QuerySaveRunsBeforeOpen => {
    id: "query-save-runs-before-open",
    assumed: "SaveAsXml, SaveAsCsv and SaveAsJson of a query variable, and the static Query.SaveAsXml and Query.SaveAsCsv, run the trigger OnBeforeOpen once on every save, and a filter it sets applies to the file that save writes.",
    tests: "No Microsoft test: the queries of the System Application that are saved have no OnBeforeOpen.",
    probe: "Corpus PR TODO-CORPUS-PR",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"no-open-probe:query-save-runs-before-open"#],
        since: "2026-12-24",
    },
}
