ReportExcelMultipleDataSheets => {
    id: "report-excel-multiple-data-sheets",
    assumed: "ExcelLayoutMultipleDataSheets = true changes nothing about a report's run, data set or errors: it runs as the report without the property. The content of an Excel file made from a layout is not measured. Refused: an Excel file handed to a custom layout merger, outside the calls pinned by corpus \"LT XMS Multiple Data Sheets\".",
    tests: "No Microsoft test. Measured by the corpus writer on the 27 series, minor 5, the 28 series, minor 5, and the 29 series, minor 0: a report variable and SaveAs with a RecordRef give the Xml data set of the report without the property; Run and RunModal on a variable give its errors. A standalone app on the 28 series, minor 5, compared every start form and SaveAs format with the twin report without the property (Word layout, Excel layout, no layout, processing-only): the same answers, bytes written or not included.",
    probe: "Corpus PR 2582, reports/excel-multiple-data-sheets/XmvTests.al (codeunit \"LT XMV Tests\").",
    awaiting: Awaiting {
        issues: &[10589],
        cases: &[r#"corpus-pr2582:"LT XMV Tests""#],
        since: "2026-12-23",
    },
}
