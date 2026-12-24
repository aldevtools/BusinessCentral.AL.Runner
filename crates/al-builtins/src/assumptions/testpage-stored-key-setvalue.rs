TestpageStoredKeySetvalue => {
    id: "testpage-stored-key-setvalue",
    assumed: "TestField.SetValue on the control of a single Code primary key, on the row a page holds, raises nothing and changes nothing, also for a text longer than the field. Served only for: a Card or List the test opened with OpenView or OpenEdit (not a part), the row stored as Rec holds it, no pending edit, new row or built-in Edit/View switch on the page or its parts since open; no page extension, CurrPage.Editable call, subscriber to a page event or page property beyond PageType, SourceTable, SourceTableTemporary, ApplicationArea, UsageCategory and Caption. Over a stored table the page has no trigger; over a temporary one only OnOpenPage, with no filter, mark or other key left on the view. No system part or user control. A List has no parts; a Card with parts only in View mode, each part shown, a temporary ListPart with no link, the same plain page properties, no trigger beyond OnOpenPage, OnFindRecord, OnNextRecord and OnAfterGetRecord, and no extension, page event subscriber or CurrPage.Editable call. The field, control and groups have no validate trigger, validate subscriber, TableRelation or any property beyond ApplicationArea, Caption, ToolTip and DataClassification. Every other shape writes as before.",
    tests: "No Microsoft test. al-runner issue 10754 (its repro is corpus PR 2157's cells). Corpus PR 2506 and PR 2631, codeunit 'TVM Tests', measured by its CI with the same result on every supported BC version.",
    probe: "Corpus PR 2506 and PR 2631. Not measured: a composite key on a temporary table, a key of another type than Code, a key of a stored part row. Measured by the corpus and not served: a part row, page triggers over a stored table, page extensions, CurrPage.Editable, a trapped page run; TestField.Value assignment.",
    awaiting: Awaiting {
        issues: &[10754],
        cases: &[r#"corpus-pr2506:"TVM Tests""#, r#"corpus-pr2631:"TVM Tests""#],
        since: "2026-12-23",
    },
}
