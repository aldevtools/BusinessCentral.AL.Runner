ReportItemViewEachStart => {
    id: "report-item-view-each-start",
    assumed: "Each start of a report's data item gives the item the view it had before OnPreReport: the sort key and the filters. What a trigger of an earlier data item set on it (OnPreDataItem, OnAfterGetRecord, OnPostDataItem), a trigger of its parent, a trigger of a reportextension, or its own OnPreDataItem or OnPostDataItem in its start for an earlier row of the parent, is gone when its OnPreDataItem runs. It holds for a top level data item, a nested one and one a reportextension adds, with and without a DataItemTableView, for Run, RunModal, Execute and the run inside a RunRequestPage whose request page refused to close. A view set on an item that does not start again stays, also in the parameters. Only a start where the item's own triggers did not set the lost part of the view again passes through this entry.",
    tests: "No Microsoft test is known to need it. Before it, the runner kept what the triggers had set.",
    probe: "Corpus PR 3194 (open), codeunit \"QCL Item View Tests\". Measured with a standalone probe app on a local BC of the 28 series.",
    awaiting: Awaiting {
        issues: &[11879],
        cases: &[
            r#"corpus-pr3194:"QCL View Tests"/Nested_Range_Item"#,
            r#"corpus-pr3194:"QCL Item View Tests"/Plain_APre"#,
            r#"corpus-pr3194:"QCL Item View Tests"/Plain_BRow"#,
            r#"corpus-pr3194:"QCL Item View Tests"/Plain_BNPre"#,
            r#"corpus-pr3194:"QCL Item View Tests"/Leave_APre"#,
            r#"corpus-pr3194:"QCL Item View Tests"/Leave_XBPre"#,
            r#"corpus-pr3194:"QCL Item View Tests"/Execute_ARow"#,
        ],
        since: "2027-01-01",
    },
}
