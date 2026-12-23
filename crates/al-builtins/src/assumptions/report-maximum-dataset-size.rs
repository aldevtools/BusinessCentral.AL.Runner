ReportMaximumDatasetSize => {
    id: "report-maximum-dataset-size",
    assumed: "MaximumDatasetSize = 0 is no limit. A report with MaximumDatasetSize = N above 0 counts dataset rows over all data items: a record of a data item with columns gives one row unless rows of its child items carry it (grandchild items by the same step applied twice); skipped records and items without columns give none. The row N+1 cancels the run at that step with the error of the cells, code AL:OperationCanceled: a SaveAs with its result used answers false, every other start raises, nothing is rolled back by the report itself. On the 27 series a cancel that ended a SaveAs with a used result or a Run fails the next report run of the session once more; a test method starts with no such cancel pending (a cancel left over from an earlier test method is not measured). Refused: a run that renders, SaveAs in another format than Xml, SaveAsXml, request page SaveAs, columns or data items of a reportextension, a PrintOnlyIfDetail item with a child item without columns.",
    tests: "No Microsoft test. Measured by the corpus writer on the 27 series, minor 5, the 28 series, minor 5, and the 29 series, minor 0.",
    probe: "Corpus PR 2582, reports/maximum-dataset-size/MdsTests.al (codeunit \"LT MDS Tests\").",
    awaiting: Awaiting {
        issues: &[10589],
        cases: &[r#"corpus-pr2582:"LT MDS Tests""#],
        since: "2026-12-23",
    },
}
