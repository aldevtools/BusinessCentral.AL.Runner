QuerySaveRunsBeforeOpen => {
    id: "query-save-runs-before-open",
    assumed: "SaveAsXml, SaveAsCsv and SaveAsJson of a query variable, and the static Query.SaveAsXml and Query.SaveAsCsv, run the trigger OnBeforeOpen once on every save, with the result used or not, and a filter it sets replaces the one set before and applies to the file that save writes; so does a TopNumberOfRows it sets, over one set before. An error of the trigger writes the start of the file (XML: the empty document; CSV: the header line; JSON: the opening bracket) and is raised, or answered with No and kept as the last error when the result is used; rows the trigger wrote before its error stay when the result is used, with the caller's uncommitted rows. The check of the Read permission comes after the trigger and after the virtual-table error: a denied SaveAsCsv, of a variable or static, writes the header line, then raises the denial or answers No (measured over an app's table, with a trigger that changes nothing). Not measured, the runner's answer from before: a denied SaveAsXml or SaveAsJson, a save of a query without Execute permission (open: a standalone probe saved it, while corpus:\"LT Y24 Perm Execute\" tdonly_query_open raises at Open; the runner raises), Read after an Open without Read permission, and a denial over a virtual table that a set can deny.",
    tests: "No Microsoft test: the queries of the System Application that are saved have no OnBeforeOpen.",
    probe: "Corpus pull request 2777, codeunits \"Query Save Trigger\", \"Query Save Permissions\", \"Query Save Trigger Writes\" and \"Query Save Trigger Result\"",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2777:"Query Save Trigger""#],
        since: "2026-12-24",
    },
}
