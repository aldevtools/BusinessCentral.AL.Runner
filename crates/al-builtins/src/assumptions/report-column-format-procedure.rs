ReportColumnFormatProcedure => {
    id: "report-column-format-procedure",
    assumed: "A report SaveAs calls the procedure of a column's AutoFormatExpression once per Decimal value of the column, right after the source expression, when the column itself states AutoFormatType 1, 2, 4, 5, 10 or 11. It does not call it for no AutoFormatType, type 0, a type only the table field states, an Integer value or a Text value. An error of the procedure fails the save with the text of a failing source expression (measured with a source that calls a procedure). A procedure the runner refuses leaves the column as it is without the call.",
    tests: "al-runner issue 6924: tests of an outside suite save reports whose columns state such an expression.",
    probe: "Corpus pull request 2670 (open), \"RX AFP Tests\" (codeunit 80410, 6 tests, Xml, Html and Word), measured on the 28 series, minor 5, by a standalone app.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr2670:"RX AFP Tests""#],
        since: "2026-12-24",
    },
}
