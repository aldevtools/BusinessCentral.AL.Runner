ComputedShowMandatory => {
    id: "computed-show-mandatory",
    assumed: "A ShowMandatory written as an expression of page variables, constants, `and`, `or`, `not`, comparisons and fields of Rec or xRec that a control of the page shows is evaluated when TestField.ShowMandatory() reads it, for the row the TestPage stands on; an earlier-declared control of the same table field with ShowMandatory = true makes it Yes. Measured on a Card, List, ListPart and Worksheet. A Worksheet reads record fields from a control bound to no field; a Card, List or ListPart from a control bound to a table field, a Boolean field with no property, and on a Card also an Integer field. Every other page type, a request page, a call, `xor` and every other field keep the refusal.",
    tests: "No Microsoft test: al-runner issue 12006.",
    probe: "tests/al-language/pages/controls/ShowMandatoryExpression.al (corpus pull request 2872, merged, not yet in the pinned corpus): the codeunit \"PGC ShowMand Tests\".",
    awaiting: Awaiting {
        issues: &[12006],
        cases: &[r#"corpus-pr2872:"PGC ShowMand Tests""#],
        since: "2026-12-26",
    },
}
