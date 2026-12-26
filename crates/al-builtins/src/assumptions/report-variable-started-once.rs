ReportVariableStartedOnce => {
    id: "report-variable-started-once",
    assumed: "One report variable is started once. After RunRequestPage (closed by OK or Cancel), RunModal, SaveAs or Execute on it, each further RunModal, Run, RunRequestPage and Execute raises 'The object has been run. Use the function CLEAR(Report).', and a SaveAs whose answer is used answers false with that error as the last error. Nothing of the report runs. A refused RunModal or Run leaves the variable fresh, so the next one runs; the other refused calls leave its variables as they are. After Clear the variable runs again.",
    tests: "No Microsoft test. al-runner issue 10582.",
    probe: "Corpus pull request 2736, codeunit \"RPT SVX Writer Tests\".",
    awaiting: Awaiting {
        issues: &[10582],
        cases: &[
            r#"corpus-pr2736:"RPT SVX Writer Tests"/Plain_AfterRunRequestPage"#,
            r#"corpus-pr2736:"RPT SVX Writer Tests"/Plain_AfterSaveAs"#,
            r#"corpus-pr2736:"RPT SVX Writer Tests"/Plain_AfterARun"#,
            r#"corpus-pr2736:"RPT SVX Writer Tests"/Plain_ClearBetween"#,
        ],
        since: "2026-12-25",
    },
}
