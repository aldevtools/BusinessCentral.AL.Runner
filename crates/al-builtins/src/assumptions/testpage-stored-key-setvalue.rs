TestpageStoredKeySetvalue => {
    id: "testpage-stored-key-setvalue",
    assumed: "TestField.SetValue on the control of a single Code primary key, on a row the page has loaded (not a new row), raises nothing and changes nothing, also for a text longer than the field: on a page the test opened with OpenView or OpenEdit, on a Card or List over a stored or temporary source, or a ListPart over a temporary one on a Card. No page or table modify or rename trigger runs. Page triggers and CurrPage.Editable calls only as measured: on a stored Card without parts OnInit, OnOpenPage, OnAfterGetRecord, OnAfterGetCurrRecord, OnModifyRecord, OnQueryClosePage, page extension OnOpenPage and OnModifyRecord, and CurrPage.Editable in OnInit or Editable(true) in OnOpenPage; on a stored List without parts the same page triggers without OnInit; on a ListPart OnOpenPage, OnFindRecord, OnNextRecord and OnAfterGetRecord; on a page with parts or a temporary source OnOpenPage. It holds with no pending edit, new row or built-in Edit/View switch on the page, its host or parts since open, for no page property beyond PageType, SourceTable, SourceTableTemporary, ApplicationArea, UsageCategory and Caption, and for a field, control and groups without a validate trigger, validate subscriber, TableRelation or any property beyond ApplicationArea, Caption, ToolTip and DataClassification. Every other shape writes as before.",
    tests: "No Microsoft test. al-runner issue 10754 (its repro is corpus PR 2157's cells). Corpus PR 2506 and PR 2631, codeunit 'TVM Tests', measured by its CI with the same result on every supported BC version.",
    probe: "Corpus PR 2506 and PR 2631. Not measured: a composite key on a temporary table, a key of another type than Code, a key of a stored part row, a trapped page run (measured by the corpus, not served), TestField.Value assignment.",
    awaiting: Awaiting {
        issues: &[10754],
        cases: &[r#"corpus-pr2506:"TVM Tests""#, r#"corpus-pr2631:"TVM Tests""#],
        since: "2026-12-23",
    },
}
