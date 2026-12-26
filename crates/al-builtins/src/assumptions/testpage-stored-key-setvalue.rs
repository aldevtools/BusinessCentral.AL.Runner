TestpageStoredKeySetvalue => {
    id: "testpage-stored-key-setvalue",
    assumed: "TestField.SetValue on the control of a single Code primary key, on a page whose row is stored (loaded, or inserted by the page; not a blank new line, and not a blank key on a page in create mode that has parts, nor on a Card without parts or SourceTableView after a field was typed before it), raises nothing and leaves the key as it was, also for a text longer than the field, whatever state the page is in: its triggers and what they left, properties, extensions, event subscribers, CurrPage.Editable, pending edits and the way the row was reached. Page types Card, List, Document, Worksheet, ListPart and CardPart; not a lookup or request page; a part in the content area of a Card or Document host (not one in the FactBoxes, which shows the typed key). Pending rows are saved as before any write: a new or edited host row and a sibling part's edit on a part, a part's pending row under a host key. The field, control and groups have no validate trigger, validate subscriber, TableRelation or any property beyond ApplicationArea, Caption, ToolTip and DataClassification. Every other shape writes as before.",
    tests: "No Microsoft test. al-runner issues 10754 and 11491. Corpus PR 2506 and PR 2631, codeunit 'TVM Tests', PR 2702, codeunit 'TVS Tests', PR 2730, codeunit 'TVR Tests', PR 2767, codeunit 'TVE Tests', and PR 2673, codeunit 'LT PFU Tests' (HostSetValueNoBetweenFilters), measured by its CI with the same result on every supported BC version.",
    probe: "Corpus PR 2506, PR 2631, PR 2702, PR 2730, PR 2673 and PR 2767. Not measured: a composite key on a temporary table, a key of another type than Code, a validate trigger or TableRelation on the key with a stored row, a row deleted after the page read it, a lookup or request page, TestField.Value assignment.",
    awaiting: Awaiting {
        issues: &[10754, 11491],
        cases: &[r#"corpus-pr2506:"TVM Tests""#, r#"corpus-pr2631:"TVM Tests""#, r#"corpus-pr2702:"TVS Tests""#, r#"corpus-pr2730:"TVR Tests""#, r#"corpus-pr2673:"LT PFU Tests""#, r#"corpus-pr2767:"TVE Tests""#],
        since: "2026-12-23",
    },
}
