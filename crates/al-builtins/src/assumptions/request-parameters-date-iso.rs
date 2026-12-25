RequestParametersDateIso => {
    id: "request-parameters-date-iso",
    assumed: "The parameters text of RunRequestPage writes a filter value on a Date field as `yyyy-mm-dd` (`Field8=1(2031-03-05)`), as a view does, with and without a format region of the report.",
    tests: "No Microsoft test.",
    probe: "Corpus PR 2756 (open), tests/al-language/objects/report/properties/formatregion/RPTFilterTextRegionTests.Codeunit.al: a range without a region and a day with the property FormatRegion de-DE, years 2026, 2031 and 2039.",
    awaiting: Awaiting { issues: &[11506], cases: &[r#"corpus-pr2756:"RPT FilterText Region Tests""#], since: "2026-12-24" },
}
