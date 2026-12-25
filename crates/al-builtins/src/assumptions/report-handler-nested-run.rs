ReportHandlerNestedRun => {
    id: "report-handler-nested-run",
    assumed: "A [ReportHandler] of a report that is not processing-only, called for a run with its request page, starts the same report again (UseRequestPage(false) and RunModal): the handler gets that run too. A handler that always does so ends in an error; its text here (insufficient memory) is not the one measured (issue 11873).",
    tests: "No Microsoft test. Measured with a standalone app on the 28 series, minor 5: a report with a dataset, with and without a declared request page, whose handler runs it again once; and one whose handler always runs it again.",
    probe: "Corpus PR 2707, report/ReportHandlerRecordView.al (codeunit \"RHV Report Handler View Tests\").",
    awaiting: Awaiting {
        issues: &[11873],
        cases: &[r#"corpus-pr2707:"RHV Report Handler View Tests""#],
        since: "2026-12-25",
    },
}
