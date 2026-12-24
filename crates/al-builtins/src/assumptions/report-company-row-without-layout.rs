ReportCompanyRowWithoutLayout => {
    id: "report-company-row-without-layout",
    assumed: "The company's row of table \"Report Layout Selection\" selects the built-in Word or RDLC layout of a report that is not processing only, neither the report nor an extension declares a layout of that kind, and no tenant row selects a layout. Run, RunModal and Execute (static or on a report variable, with or without the request page) raise ReportNoLayout after OnInitReport, before the request page, its handler and OnPreReport; Report.SaveAs as Pdf, Word, Excel or Html answers the same error. RunRequestPage and a SaveAs as Xml do not read the row (al-vm `report_save/fact_selection.rs`, `company_row_without_layout`).",
    tests: "al-runner issue 6924: tests of an outside suite run and save reports with selection rows.",
    probe: "Corpus pull request 2670 (open). Measured in standalone apps on the 28 series, minor 5; the corpus cells are to be written into that pull request.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr2670:"RX Cnt Selection Tests""#],
        since: "2026-12-24",
    },
}
