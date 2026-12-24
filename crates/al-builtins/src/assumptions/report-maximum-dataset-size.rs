ReportMaximumDatasetSize => {
    id: "report-maximum-dataset-size",
    assumed: "MaximumDatasetSize = 0 is no limit. A report with MaximumDatasetSize = N above 0 counts dataset rows over all data items: a record of a data item with columns gives one row unless rows of its child items carry it (grandchild items by the same step applied twice); skipped records and items without columns give none. The row N+1 cancels the run at that step with the error of the cells, code AL:OperationCanceled: a SaveAs with its result used answers false, every other start raises, nothing is rolled back by the report itself. A data item with PrintOnlyIfDetail = true gives no row of its own. A reportextension that only adds triggers changes nothing. The limit applies in every start form and in SaveAs to a stream of every format, and in the request page's SaveAsPdf and SaveAsExcel, where the limit error leaves the handler and the run. After the limit error BC gave both answers for the next report run of the session (the limit error once more, or a normal run); the runner runs it normally. Refused with a limit above 0: a SaveAs to a file, the request page's SaveAsXml, a request page handler that catches the limit error of its save, columns or data items of a reportextension.",
    tests: "No Microsoft test. Measured by the corpus writer on the 27 series, minor 5, the 28 series, minor 5, and the 29 series, minor 0; the start forms, the request page saves, the output formats, the childless PrintOnlyIfDetail items, the trigger-only reportextensions and the next report after Run, RunModal and Execute in a standalone app on the 28 series, minor 5.",
    probe: "Corpus PR 2582, reports/maximum-dataset-size/MdsTests.al (codeunit \"LT MDS Tests\").",
    awaiting: Awaiting {
        issues: &[10589],
        cases: &[r#"corpus-pr2582:"LT MDS Tests""#],
        since: "2026-12-23",
    },
}
