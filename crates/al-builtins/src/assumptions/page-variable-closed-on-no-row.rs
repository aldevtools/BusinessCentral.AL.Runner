PageVariableClosedOnNoRow => {
    id: "page-variable-closed-on-no-row",
    assumed: "A page variable runs a page modally and the page shows no row. No OnAfterGetCurrRecord or OnFindRecord trigger of the page or a page extension and no OnAfterGetCurrRecordEvent subscriber exists, OnInit did not change the lookup mode and LookupMode was not called in OnOpenPage. (1) A Worksheet with InsertAllowed and DeleteAllowed false, run after LookupMode(true), has no OK action. (2) The RunModal is the last run of the variable, the page's Rec has no filter on a primary key field, and after a TestPage handler closed a Worksheet, List, Card, Document, ListPlus, StandardDialog, ListPart or NavigatePage, CurrPage.SetSelectionFilter run through the variable, into a record without marks and in filter group 0, leaves only a filter on the primary key: the blank key, or the key of the record SetRecord handed the variable after the close. The destination's earlier filters are gone, its field values and MarkedOnly stay, and no row is marked (al-vm pages/closed_on_no_row.rs). Flagged: the two answers.",
    tests: "Observed on a local BC, 28 series minor 5, with standalone apps: page types and properties, triggers of the page, an extension and a subscriber, run with and without LookupMode, SetRecord and SetTableView after the run, filtered and MarkedOnly destinations. The pages' tables have a one-field Code key, or a Code and Integer key; SourceTableView, SetTableView and OnOpenPage filters on key and other fields are among them. An outside reporter measured the same selection on an empty table (al-runner issue 10579).",
    probe: "Corpus PR 2677 (open), tests/al-language/pages/lookup-no-row/LookupNoRowClose.al, LookupNoRowShapes.al and LookupNoRowKeys.al. Corpus PR 2571 (merged, not yet in the pin) measures the worksheet OK after a header OnValidate moved the filters.",
    awaiting: Awaiting {
        issues: &[10579, 11480],
        cases: &[r#"corpus-pr2677:"LT NR Tests""#, r#"corpus-pr2677:"LT NR Shape Tests""#, r#"corpus-pr2677:"LT NR Key Tests""#],
        since: "2026-12-24",
    },
}
