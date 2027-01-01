ReportPreReportViewGone => {
    id: "report-pre-report-view-gone",
    assumed: "What the OnPreReport triggers of a report and of its reportextensions do to the view of a data item is gone when its OnPreDataItem runs: the sort key, the direction, the marks, MarkedOnly and the active filter group are those the item had before OnPreReport, as its filters already are (pinned). It holds for each start of the report (Run and RunModal with and without the request page, Execute, SaveAs, and the run inside a RunRequestPage whose request page refused to close), for a top level data item, a nested one and one a reportextension adds, with a DataItemTableView that sorts, and with a view the caller gave by SetTableView. A data item of a SaveValues report's own does the same under report-ext-save-values. Only a run whose OnPreReport changed more than the filters passes through this entry.",
    tests: "No Microsoft test is known to need it. Before it, the runner kept everything but the filters.",
    probe: "Corpus PR 3257 (open), codeunits \"QCL View Tests\" and \"QCL Kinds Tests\". Measured with standalone probe apps on a local BC of the 28 series.",
    awaiting: Awaiting {
        issues: &[11879],
        cases: &[
            r#"corpus-pr3257:"QCL View Tests"/View_Key"#,
            r#"corpus-pr3257:"QCL View Tests"/View_Mark"#,
            r#"corpus-pr3257:"QCL View Tests"/View_Group"#,
            r#"corpus-pr3257:"QCL View Tests"/View_Key_Caller"#,
            r#"corpus-pr3257:"QCL View Tests"/Save_Alone"#,
            r#"corpus-pr3257:"QCL Kinds Tests"/Kinds_Veto_Key"#,
            r#"corpus-pr3257:"QCL Kinds Tests"/Kinds_Plain_Key"#,
            r#"corpus-pr3257:"QCL Kinds Tests"/Kinds_Shown_Key"#,
            r#"corpus-pr3257:"QCL Kinds Tests"/Kinds_Execute_Key"#,
        ],
        since: "2027-01-01",
    },
}
