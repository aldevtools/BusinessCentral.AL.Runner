ReportHandlerRecordArgument => {
    id: "report-handler-record-argument",
    assumed: "Where a [ReportHandler] gets a static Report.Run or RunModal (the report shows its request page, or is not processing-only), the record argument (a Record, or a Variant holding a Record or a RecordRef) is dropped: its filter does not reach the report, and a record of another table raises no error. A processing-only report run without its page is not handed over, and the argument applies. Where neither the argument nor the data item over its table has a filter, a filter group, a mark, a key or a sort direction, applying and dropping it leave the report the same: such a run does not rest on this entry.",
    tests: "No Microsoft test. Measured with standalone apps on the 28 series, minor 5: filtered and unfiltered Record, Variant and RecordRef arguments, a record of another table, with and without RequestWindow, on reports with and without a dataset and with and without a request page.",
    probe: "Corpus PR 2707, report/ReportHandlerTakesRun.al (codeunit \"RHR Report Handler Run Tests\").",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr2707:"RHR Report Handler Run Tests""#],
        since: "2026-12-25",
    },
}
