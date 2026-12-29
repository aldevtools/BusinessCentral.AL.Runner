ComputedShowMandatory => {
    id: "computed-show-mandatory",
    assumed: "A ShowMandatory expression is evaluated when TestField.ShowMandatory() reads it, for the row the TestPage stands on. Page variables are Booleans, on a Worksheet also an Integer or a Text without a length; record fields are fields of Rec that a control shows. Operators: `not` everywhere but on a ListPart, `and` and `>` against an Integer constant on a Card and a Worksheet, `or`, `=`, `<>` (of Integers and Texts) and the other orderings against an Integer constant on a Worksheet. A Card reads Boolean and Integer fields, a List or ListPart Boolean fields, each from a control bound to a table field; a Worksheet reads Boolean, Integer, Text[30] and unfiltered count FlowField fields from a control bound to no field. A page extension's expression only on a Card, reading variables. On a Card an earlier control of the same table field with ShowMandatory = true makes it Yes. Several controls of one table field, only on a Card, declared by the page and modified by no extension, directly in the content area (no group or repeater), none with Visible or a trigger, each expression a Boolean page variable alone and no literal ShowMandatory on the field: each computed control answers its own expression (two and five computed measured), and a control without ShowMandatory that stands after all of them is No (after one, two and five measured; more than one such control is not). Two and five computed are measured on a page opened with OpenEdit on a row, the other row states and open modes with one computed. Every other shape keeps the refusal.",
    tests: "No Microsoft test: al-runner issues 12006 and 12229.",
    probe: "tests/al-language/pages/controls/ShowMandatoryExpression.al (corpus pull request 2872, merged, not yet in the pinned corpus): the codeunit \"PGC ShowMand Tests\". ShowMandatorySiblings.al (corpus pull request 2949): the codeunit \"PGC ShowMandSib Tests\".",
    awaiting: Awaiting {
        issues: &[12006, 12229],
        cases: &[r#"corpus-pr2872:"PGC ShowMand Tests""#, r#"corpus-pr2949:"PGC ShowMandSib Tests""#],
        since: "2026-12-26",
    },
}
