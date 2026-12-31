CalcFormulaQuotedFilterText => {
    id: "calc-formula-quoted-filter-text",
    assumed: "A CalcFormula condition filter('...') whose one quoted literal holds a period outside `..`, parentheses, `<`, `<=`, `>`, `=` or `@` (not `@` or `<>@` alone) reads the content as a filter text, on a source field of type Code or Text; on an Integer or Decimal field the same for content without `@` and parentheses. Every other field type is not run.",
    tests: "Tests that read a FlowField with such a CalcFormula constant.",
    probe: "corpus codeunit QCF Quoted Filter Tests: one FlowField per content, the sum of one bit per row shows the rows.",
    awaiting: Awaiting {
        issues: &[12708],
        cases: &[r#"corpus-prNNNN:"QCF Quoted Filter Tests""#],
        since: "2026-12-31",
    },
}
