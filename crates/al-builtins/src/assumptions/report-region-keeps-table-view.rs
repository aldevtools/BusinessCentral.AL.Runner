ReportRegionKeepsTableView => {
    id: "report-region-keeps-table-view",
    assumed: "A report with the FormatRegion property de-DE that runs without its request page keeps a SetTableView filter whose text the region writes in another way than the caller's session: a Date, a Decimal or a DateTime filter. The other regions, the other ways to set a region or a language before the filters are compared, and a Time filter are chains: the comparison does not read the culture. The data item reads only the rows of the filter.",
    tests: "No Microsoft test.",
    probe: "Corpus PR 2756 (open), tests/al-language/objects/report/properties/formatregion/RPTFilterTextRegionTests.Codeunit.al, the tests Report_FormatRegionPropertyDeDE_SetTableView*_KeepsTheFilter: a day in 2026, 2031 and 2039, a Decimal value and a DateTime range.",
    awaiting: Awaiting { issues: &[11506], cases: &[r#"corpus-pr2756:"RPT FilterText Region Tests""#], since: "2026-12-24" },
}
