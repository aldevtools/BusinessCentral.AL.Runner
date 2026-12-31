RequestPageControlBinding => {
    id: "request-page-control-binding",
    assumed: "A control of a report's own request page without a source record has the declared type of the variable it is bound to, whatever the binding: a field of a global record (temporary or not, no data item), an element of a one-dimensional global array with a number index, or a variable of the requestpage section behave as a report variable does. Served for Text, Code, Integer, BigInteger, Decimal, Boolean, Date, Time, DateTime, Duration, Guid, DateFormula, Option and Enum, on a control with no property but ApplicationArea, no trigger but OnValidate, and no change by an extension. A request page with a control over a variable of the requestpage section opens only when every such control has this shape and no parameters text is given. AssertEquals of a Text on a Code control over a variable, a record field or an array element, also of a reportextension's variable, compares the letter case. SaveValues stores and restores a record field and an array element, for a run that shows the request page. The parameters text names a variable of the requestpage section by its plain name, and is refused for an Enum one. A member name as Text in a Variant on an Enum control over a record field, an array element or a variable of the requestpage section fails to evaluate. Spaces entered on an Enum control are refused on these bindings.",
    tests: "al-runner issues 12637 and 12638 (the reporter's own repro).",
    probe: "corpus pull request 3134, pages/request-control-bindings/LTRqMBindingTests.al (codeunit \"LT RqM Tests\").",
    awaiting: Awaiting {
        issues: &[12637, 12638],
        cases: &[r#"corpus-pr3134:"LT RqM Tests""#],
        since: "2026-12-31",
    },
}
