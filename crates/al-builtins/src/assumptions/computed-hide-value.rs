ComputedHideValue => {
    id: "computed-hide-value",
    assumed: "TestField.HideValue() answers a HideValue that is a Boolean field of Rec, `not` one, an Integer field of Rec `= 0`, or a page variable, for the record the TestPage stands on. A page variable is measured only on a page with all of OnOpenPage, OnAfterGetRecord and OnAfterGetCurrRecord that sets it once: to true in OnOpenPage, or to a Boolean field of Rec in one of the other two. Measured on a List whose only controls are one repeater directly in the content area and, in it, fields, and on a Card whose only controls are fields directly in the content area (no group, action, part or other control); each field bound to a table field with no trigger and no property but ApplicationArea and a HideValue that is a field of Rec, a page variable, `not` a field of Rec or a field of Rec `= 0`; a table that is not temporary; a page with no property but PageType, SourceTable and ApplicationArea, no extension, no subscriber, and no trigger but OnOpenPage, OnAfterGetRecord and OnAfterGetCurrRecord that only assign a constant, a variable or a field of a record variable to page variables (not Rec or xRec); opened by the test and in one of these states, with no write to the store by the test between calls: a stored row (OpenView, or a List with OpenEdit; before it only value and HideValue reads, First, Last, Next and Previous after OpenView only, and GoToKey on a List after OpenEdit only, each move answering Yes); an empty page after OpenView; the new record of OpenNew; both before any move; or the new line of a List after OpenEdit, Last and New. Every other shape keeps the refusal.",
    tests: "No Microsoft test: al-runner issues 12839 and 12973.",
    probe: "tests/al-language/pages/controls/ComputedHideValue.al (corpus pull request 3208, merged, not yet in the pinned corpus): the codeunit \"HVC Computed HideValue Tests\".",
    awaiting: Awaiting {
        issues: &[12839, 12973],
        cases: &[r#"corpus-pr3208:"HVC Computed HideValue Tests""#],
        since: "2027-01-01",
    },
}
