ReportExcelDefaultRowLayout => {
    id: "report-excel-default-row-layout",
    assumed: "A Pdf or Word SaveAs to a stream, result used, static without parameters or on a report variable, of a report whose default layout is Excel and which declares a Word or RDLC layout in its rendering section, with one row selecting that Word or RDLC layout (the company's built-in row or the tenant's layout row) and no extension: the row's layout renders, and a column's source and format run once under Word and the format twice under RDLC (al-vm `report_save/mod.rs` `Selection::RowOnExcel`).",
    tests: "al-runner issue 6924: tests of an outside suite save reports of this shape.",
    probe: "Corpus pull request 2670 (open). Its cells are in the test codeunit \"RX Row Default Tests\", measured in a standalone app on the 28 series, minor 5.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr2670:"RX Row Default Tests""#],
        since: "2026-12-24",
    },
}
