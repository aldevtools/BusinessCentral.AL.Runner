ComputedShowMandatory => {
    id: "computed-show-mandatory",
    assumed: "A ShowMandatory written as an expression of page variables, constants, `and`, `or`, `not`, comparisons and fields of the record that a control of the page shows is evaluated when TestField.ShowMandatory() reads it, for the row the TestPage stands on; an earlier control of the same table field with ShowMandatory = true makes it Yes, and on a Card a later control of that field without the property reads No. Measured on a Card, List, ListPart and Worksheet; an expression of a page extension only on a Card, reading variables. A variable is a Boolean, on a Worksheet also an Integer or a Text[30]. A Worksheet reads Rec and xRec fields from a control bound to no field: Boolean, Integer, Text[30] or a count FlowField. A Card, List or ListPart reads Rec fields from a control bound to a table field: a Boolean, and on a Card also an Integer. Every other shape keeps the refusal.",
    tests: "No Microsoft test: al-runner issue 12006.",
    probe: "tests/al-language/pages/controls/ShowMandatoryExpression.al (corpus pull request 2872, merged, not yet in the pinned corpus): the codeunit \"PGC ShowMand Tests\".",
    awaiting: Awaiting {
        issues: &[12006],
        cases: &[r#"corpus-pr2872:"PGC ShowMand Tests""#],
        since: "2026-12-26",
    },
}
