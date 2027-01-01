ComputedHideValue => {
    id: "computed-hide-value",
    assumed: "TestField.HideValue() of a HideValue that is one Boolean field of Rec answers that field for the stored row the TestPage stands on. Measured: a List, the control bound to a table field, in a repeater directly in the content area, with no property but ApplicationArea and HideValue and no trigger; a table that is not temporary; a page with no property but PageType, SourceTable and ApplicationArea, no extension, no subscriber, and no trigger but OnOpenPage, OnAfterGetRecord and OnAfterGetCurrRecord that only assign page variables; opened by the test with OpenView or OpenEdit; before it only value reads, First, Next, Last and GoToKey, each move answering Yes. Every other shape keeps the refusal.",
    tests: "No Microsoft test: al-runner issue 12839.",
    probe: "tests/al-language/pages/controls/ComputedHideValue.al (corpus pull request 3208, merged, not yet in the pinned corpus): the codeunit \"HVC Computed HideValue Tests\".",
    awaiting: Awaiting {
        issues: &[12839],
        cases: &[r#"corpus-pr3208:"HVC Computed HideValue Tests""#],
        since: "2027-01-01",
    },
}
