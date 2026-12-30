ReportRecordRefViewOverParameters => {
    id: "report-recordref-view-over-parameters",
    assumed: "A report called with a non-empty parameters string and an open RecordRef over the table of exactly one of its own data items reads that item with the RecordRef's view: its filters of every group, its marks and MarkedOnly. The parameters string's filters and sorting for the item do nothing. The item's DataItemTableView stays in force: its filters always, in place of the RecordRef's filters in group 2 on the same fields (a group 2 filter on another field applies as well), and its key and direction when it declares a sorting; otherwise the RecordRef's key and direction apply (al-vm reports/execute_args.rs `item_view_over_record_ref`). One rule for Report.SaveAs, SaveAs and Execute of a report variable, and static Report.Execute. Flagged: a call other than the static Execute with a RecordRef that has no filter, another key, descending order or MarkedOnly (`record_ref_with_parameters`), and every call over a data item that has a DataItemTableView.",
    tests: "No Microsoft test. An outside report (al-runner issue 11625), and standalone apps on a local Business Central server of the 28 series: twelve states of the RecordRef (no filter, positioned, a filter on a key and on another field, another key, descending, marks with and without MarkedOnly, group 2, temporary) in each of the four calls, Execute over data items with a sorting, a where and both, and all four calls over a data item with a sorting and a where, with a group 2 filter on the same field, on another field and on both.",
    probe: "corpus PR 3106 (aldevtools/BusinessCentral.AL.Language.Tests, open), \"RRP RecRef Params Tests\": the twelve states in the four calls, and Execute over the data items with a DataItemTableView. Still to assert in the corpus: SaveAs over a data item with a DataItemTableView, and a RecordRef filter in group 2 on another field than the DataItemTableView filters (measured locally).",
    awaiting: Awaiting {
        since: "2026-12-30",
        issues: &[11625],
        cases: &[r#"corpus-pr3106:"RRP RecRef Params Tests""#],
    },
}
