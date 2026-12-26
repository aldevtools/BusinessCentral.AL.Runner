ReportOwnFilterAtStart => {
    id: "report-own-filter-at-start",
    assumed: "A run of a report starts each data item from the view of a SetTableView alone, or without filters. (1) What the report's own code set on the item before is gone: a filter in filter group 0 that OnInitReport, OnInit of the request page or a procedure set, at a SaveAs without parameters (also static and in a [ReportHandler]), on the page of a RunRequestPage on a report variable, and at an Execute or SaveAs with parameters that do not name the item; a filter a procedure set in another filter group, at every start. (2) A SetTableView on a report variable leaves the item as it is until the run: a procedure called in between reads none of the view, and a filter it sets on a field of the view does not replace the view's.",
    tests: "No Microsoft test. Measured with standalone apps on the 28 series, minor 5: a filter on the primary key, set by each of the three, with and without a record argument; the parameters, the other filter group and the reads after SetTableView with a procedure. A test takes this entry only where such a filter was dropped or a procedure read the item after a SetTableView that changes its view. A report whose request page has SaveValues starts its own data items by `report-ext-save-values`.",
    probe: "Corpus PR 2707, report/ReportOwnFilterAtStart.al (codeunit \"RFS Start Tests\") and report/ReportHandlerOtherSavesView.al (codeunit \"RHX Handler Step Tests\").",
    awaiting: Awaiting {
        issues: &[11964],
        cases: &[
            r#"corpus-pr2707:"RFS Start Tests""#,
            r#"corpus-pr2707:"RHX Handler Step Tests""#,
        ],
        since: "2026-12-26",
    },
}
