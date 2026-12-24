ReportColumnFormatProcedure => {
    id: "report-column-format-procedure",
    assumed: "A report SaveAs evaluates the AutoFormatExpression of a column, whatever it calls, once per Decimal value of the column, right after the source expression, when the column itself states an AutoFormatType other than 0. The SaveAsXml of a request page evaluates it twice per value, and a failing first call ends it. It is not evaluated for no AutoFormatType, type 0, a type only the table field states, or a value of another type (Integer, BigInteger, Duration, Date, Text, Boolean, Option, Enum). An error of the evaluation fails the save with the text of a failing source expression. A refusal reached inside the evaluation refuses the save. Not measured: SaveAsExcel and SaveAsPdf of a request page, which evaluate it once. The column formatter refuses types 3, 6 to 9, 12 and larger.",
    tests: "al-runner issue 6924: tests of an outside suite save reports whose columns state such an expression.",
    probe: "Corpus pull request 2670 (open), \"RX AFP Tests\" (codeunit 80410, 6 tests, Xml, Html and Word), and 11 further cells (commit d1e3665a5, not yet in that pull request: other types and values, receivers, errors, the request page), measured on the 28 series, minor 5, by a standalone app.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr2670:"RX AFP Tests""#],
        since: "2026-12-24",
    },
}
