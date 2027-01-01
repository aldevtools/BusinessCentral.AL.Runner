ComputedHideValue => {
    id: "computed-hide-value",
    assumed: "TestField.HideValue() of a HideValue that is one Boolean field of Rec answers that field for the stored row the TestPage stands on. Measured: a List whose only controls are one repeater directly in the content area and, in it, fields bound to table fields with no trigger and no property but ApplicationArea and a HideValue that is a field of Rec, a page variable, `not` a field of Rec or a field of Rec `= 0` (no action, part or other control); a table that is not temporary; a page with no property but PageType, SourceTable and ApplicationArea, no extension, no subscriber, and no trigger but OnOpenPage, OnAfterGetRecord and OnAfterGetCurrRecord that only assign a constant, a variable or a field of a record variable to page variables (not Rec or xRec); opened by the test with OpenView or OpenEdit; before it only value and HideValue reads, First, Last, Next (after OpenView only) and GoToKey (after OpenEdit only), each move answering Yes, and no write to the store by the test between calls. Every other shape keeps the refusal.",
    tests: "No Microsoft test: al-runner issue 12839.",
    probe: "tests/al-language/pages/controls/ComputedHideValue.al (corpus pull request 3208, merged, not yet in the pinned corpus): the codeunit \"HVC Computed HideValue Tests\".",
    awaiting: Awaiting {
        issues: &[12839],
        cases: &[r#"corpus-pr3208:"HVC Computed HideValue Tests""#],
        since: "2027-01-01",
    },
}
