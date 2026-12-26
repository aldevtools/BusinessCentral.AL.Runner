ReportPageOnInitPlace => {
    id: "report-page-on-init-place",
    assumed: "The OnInit of a report's request page runs once for an instance of the report, right after OnInitReport and before what used the instance first does anything: before SetTableView, UseRequestPage and ObjectId act, and before a run applies the record it was given. It also runs after a CurrReport.Quit in OnInitReport, which stops only the run. An error in it, and an error that ends the RunModal of a report variable, leave the variable with a new instance, whose next use runs both triggers again.",
    tests: "No Microsoft test. Measured with standalone apps on the 28 series, minor 5. A test takes this entry only where the place can show: the OnInit does more than read tables and set the report's own variables, names CurrReport or a data item record, reads a table something wrote before the run, or shares a variable with a procedure called between the first use and the run.",
    probe: "Corpus PR 2707, report/ReportHandlerRecordView.al (codeunit \"RHV Report Handler View Tests\"); the cells without a handler are added to it.",
    awaiting: Awaiting {
        issues: &[11933, 11885, 12044],
        cases: &[r#"corpus-pr2707:"RHV Report Handler View Tests""#],
        since: "2026-12-26",
    },
}
