CalcFormulaQuotedFilterText => {
    id: "calc-formula-quoted-filter-text",
    assumed: "A CalcFormula condition filter('...') whose one quoted literal holds a period outside `..`, parentheses, `<`, `<=`, `>`, `=` or `@`, or names an Option member by its caption in the 1033 session language (not `@` or `<>@` alone), with no `%` and no double quote, on a source field of type Code, Text, Integer, Decimal, Date (no letters), Boolean, Guid, Option or Enum, reads the content as a filter expression on that type, as SetFilter does; such a content that orders Guids is not run. In the 1033 session language, a text that is no value of the type, `@` before one value on an Integer, Decimal, Date or Option field, a `yyyy-mm-dd` that is no day, a value longer than a Code or Text field, `..` alone, a missing `)` and a single value followed by `|` or `&` raise BC's InvalidFilterExpression error, also for a content without those characters; any other `@` on a field that holds no text, every other reader error, another language and another field type are not run.",
    tests: "Tests that read a FlowField with such a CalcFormula constant, or that expect one of these errors from it.",
    probe: "corpus codeunit QCF Quoted Filter Tests: one FlowField per content, the sum of one bit per row shows the rows; asserterror holds each error text.",
    awaiting: Awaiting {
        issues: &[12708],
        cases: &[r#"corpus-pr3151:"QCF Quoted Filter Tests""#],
        since: "2026-12-31",
    },
}
