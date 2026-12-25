ReportHandlerReportKinds => {
    id: "report-handler-report-kinds",
    assumed: "A [ReportHandler] gets a run that shows the request page of a report with a Word, RDLC, Excel or Custom layout, and a RunRequestPage without parameters (static or of a report variable) of a report that is not processing-only: the request page's OnInit runs, then the handler, and nothing else of the report. RunRequestPage answers an empty text. A processing-only report does not rest on this entry: with a request page it is pinned, and without one its answer did not change.",
    tests: "No Microsoft test. Measured with standalone apps on the 28 series, minor 5: Run and RunModal of a Word, an RDLC, an Excel and a Custom layout report; RunRequestPage, static and of a variable, of a dataset report with and without a request page, of a processing-only report with and without one, and of a Word, an RDLC, an Excel and a Custom layout report.",
    probe: "Corpus PR 2707, report/ReportHandlerTakesRun.al (codeunit \"RHR Report Handler Run Tests\") and report/ReportHandlerRecordView.al (codeunit \"RHV Report Handler View Tests\").",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr2707:"RHR Report Handler Run Tests""#, r#"corpus-pr2707:"RHV Report Handler View Tests""#],
        since: "2026-12-25",
    },
}
