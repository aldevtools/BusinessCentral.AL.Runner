ReportOwnFilterAtStart => {
    id: "report-own-filter-at-start",
    assumed: "A Report.SaveAs or a SaveAs of a report variable without parameters, also in a [ReportHandler], reads a data item without the filters in filter group 0 that the report's own code set before it: OnInitReport, OnInit of the request page or a procedure called before the SaveAs. The page of a RunRequestPage on a report variable does not show them. The filters of a SetTableView stay.",
    tests: "No Microsoft test. Measured with standalone apps on the 28 series, minor 5: a filter on the primary key, set by each of the three, with and without a record argument. A test takes this entry only where such a filter was dropped. A report whose request page has SaveValues starts its own data items by `report-ext-save-values`.",
    probe: "Corpus PR 2707, report/ReportHandlerOtherSavesView.al (codeunit \"RHX OnInit Filter Tests\").",
    awaiting: Awaiting {
        issues: &[11964],
        cases: &[r#"corpus-pr2707:"RHX OnInit Filter Tests""#],
        since: "2026-12-26",
    },
}
