ComputedHideValue => {
    id: "computed-hide-value",
    assumed: "TestField.HideValue() of a computed HideValue answers the expression for the row the TestPage stands on (a stored row, the new line, or the blank record of an empty page), Measured: a Card (a field control directly in the content area) and a List (in a repeater), on a table that is not temporary, controls bound to a table field; the expression a Boolean field of Rec, `not` one, or an Integer field of Rec `=` a constant; after OpenView, OpenEdit or OpenNew by the test, value reads, First, Next, Previous, Last, GoToKey, SetValue on a Boolean or primary key field control, and New() on a List. Every other shape, an expression reading a page variable too, keeps the refusal.",
    tests: "No Microsoft test: al-runner issue 12839.",
    probe: "tests/al-language/pages/controls/ComputedHideValue.al (corpus pull request 3208, not yet merged): the codeunit \"HVC Computed HideValue Tests\".",
    awaiting: Awaiting {
        issues: &[12839],
        cases: &[r#"corpus-pr3208:"HVC Computed HideValue Tests""#],
        since: "2027-01-01",
    },
}
