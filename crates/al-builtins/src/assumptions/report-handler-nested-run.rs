ReportHandlerNestedRun => {
    id: "report-handler-nested-run",
    assumed: "A [ReportHandler] of a report that is not processing-only starts the same report again (RunModal, after UseRequestPage(true), after UseRequestPage(false) or with the page left as it was): the handler gets that run too, and the runs it starts in there. So does an Execute, with an empty text and with parameters (with and without a filter), and a Print with one text, of any variable of the report or static, in the handler or in a procedure it calls: the handler is called again and the report does not run. In that handler such a call does not count as a run: a second one, one after a SaveAs and a SaveAs after it all go through, and the SaveAs reads the view of its own variable. A RunModal with the page left as it was after a static RunModal without the page runs without it; the UseRequestPage getter stays refused there. The entry is set for that RunModal, and where this run or an outer one shows the request page; where none does, the answer did not change. A handler that always does so ends in an error; its text here (insufficient memory) is not the one measured (issue 11873).",
    tests: "No Microsoft test. Measured with a standalone app on the 28 series, minor 5: a report with a dataset, with and without a declared request page, whose handler runs it again once; with a declared page also twice, one in the other, with and without the page of the outer run and of the inner ones; and one whose handler always runs it again. Execute and Print of the own variable, of a second one and static, once, twice, mixed with each other, SaveAs, SetTableView, Clear and RunModal, with and without a MarkedOnly record and the request page of the outer run.",
    probe: "Corpus PR 2707, report/ReportHandlerRecordView.al (codeunit \"RHV Report Handler View Tests\").",
    awaiting: Awaiting {
        issues: &[11873],
        cases: &[r#"corpus-pr2707:"RHV Report Handler View Tests""#],
        since: "2026-12-25",
    },
}
