TestpageStoredKeySetvalue => {
    id: "testpage-stored-key-setvalue",
    assumed: "TestField.SetValue on the control of a single Code primary key, on a row the page has loaded (not a new row), raises nothing and changes nothing, also for a text longer than the field: on OpenView, OpenEdit and a page run with RunPageMode = View, on a Card or List over a stored or temporary source, or a ListPart over a temporary one on a Card. It holds with no pending edit and no new row on the page, its host or parts since open, and for a field, control and groups without a validate trigger, validate subscriber, TableRelation or any property beyond ApplicationArea, Caption, ToolTip and DataClassification. Every other shape writes as before.",
    tests: "No Microsoft test. al-runner issue 10754 (its repro is corpus PR 2157's cells). Corpus PR 2506 (open), codeunit 'TVM Tests', measured by its CI on BC 27.5, 28.5 and 29.0 with the same result.",
    probe: "Corpus PR 2506. Not measured: a composite key on a temporary table, a key of another type than Code, a key of a stored part row, TestField.Value assignment.",
    awaiting: Awaiting {
        issues: &[10754],
        cases: &[r#"corpus-pr2506:"TVM Tests""#],
        since: "2026-12-23",
    },
}
