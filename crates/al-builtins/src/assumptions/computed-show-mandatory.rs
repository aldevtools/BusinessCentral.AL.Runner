ComputedShowMandatory => {
    id: "computed-show-mandatory",
    assumed: "A ShowMandatory expression is evaluated when TestField.ShowMandatory() reads it, for the row the TestPage stands on. Page variables are Booleans, on a Worksheet also an Integer or a Text without a length; record fields are fields of Rec that a control shows. Operators: `not` everywhere but on a ListPart, `and` and `>` against an Integer constant on a Card and a Worksheet, `or`, `=`, `<>` (of Integers and Texts) and the other orderings against an Integer constant on a Worksheet. A Card reads Boolean and Integer fields, a List or ListPart Boolean fields, each from a control bound to a table field; a Worksheet reads Boolean, Integer, Text[30] and unfiltered count FlowField fields from a control bound to no field. A page extension's expression only on a Card, reading variables. On a Card an earlier control of the same table field with ShowMandatory = true makes it Yes, and a control of that field without the property, after one control whose expression names a Boolean variable, reads No. Every other shape keeps the refusal.",
    tests: "No Microsoft test: al-runner issue 12006.",
    probe: "tests/al-language/pages/controls/ShowMandatoryExpression.al (corpus pull request 2872, merged, not yet in the pinned corpus): the codeunit \"PGC ShowMand Tests\".",
    awaiting: Awaiting {
        issues: &[12006],
        cases: &[r#"corpus-pr2872:"PGC ShowMand Tests""#],
        since: "2026-12-26",
    },
}
