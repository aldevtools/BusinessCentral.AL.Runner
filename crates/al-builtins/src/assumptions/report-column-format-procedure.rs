ReportColumnFormatProcedure => {
    id: "report-column-format-procedure",
    assumed: "A report SaveAs and a request page save evaluate the AutoFormatExpression of a column, whatever it calls, right after the source expression, for each Decimal value of the column, when the column itself states an AutoFormatType other than 0. SaveAs to Xml evaluates it once per value, the SaveAsXml of a request page twice. Every other format, by SaveAs and by request page alike, evaluates it once when a Word or Custom layout renders and twice when an RDLC or Excel layout renders, one a reportextension adds too. The layout that renders decides, not how it was selected: the default, a Report Layout Selection row, a Tenant Report Layout Selection row, a design-time selection. Not served, in a format other than Xml: a Custom default layout while a row or a design-time selection selects another layout, a company Custom Layout row with a code is such a row (the expression does not run there, as before). A failing call ends the evaluation. It is not evaluated for no AutoFormatType, type 0, a type only the table field states, or a value of another type (Integer, BigInteger, Duration, Date, Text, Boolean, Option, Enum). An error of the evaluation fails the save with the text of a failing source expression. A refusal reached inside the evaluation refuses the save. The column formatter refuses types 3, 6 to 9, 12 and larger.",
    tests: "al-runner issue 6924: tests of an outside suite save reports whose columns state such an expression.",
    probe: "Corpus pull request 2670 (open): \"RX AFP Tests\" and \"RX AFP Request Tests\" (types, value types, receivers, errors, Xml twice by request page), \"RX Cnt Tests\" (save route by layout kind, failing calls) and \"RX Cnt Selection Tests\" (how the layout is selected), measured on the 28 series, minor 5, by standalone apps. A Custom layout was measured by a standalone app only.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr2670:"RX AFP Tests""#, r#"corpus-pr2670:"RX AFP Request Tests""#, r#"corpus-pr2670:"RX Cnt Tests""#, r#"corpus-pr2670:"RX Cnt Selection Tests""#],
        since: "2026-12-24",
    },
}
