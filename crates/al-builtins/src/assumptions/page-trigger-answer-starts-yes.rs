PageTriggerAnswerStartsYes => {
    id: "page-trigger-answer-starts-yes",
    assumed: "The client presets the answer of a page's Boolean OnQueryClosePage (a request page's too), OnInsertRecord and OnModifyRecord to Yes. Without a named return value, a bare `exit;` answers Yes. In OnInsertRecord and OnModifyRecord, a page extension's too, the answer then follows the rules of a procedure's return value: the end of the body beside an `exit(value)` that did not run is Yes; a named return value reads Yes before an assignment, and set to false without an `exit(value)` that ran it is No. One No of the page or an extension vetoes. A vetoed modify leaves the stored row and raises nothing. A vetoed insert stores nothing: made by a SetValue it raises the filtered-view error, and every later call on the page is refused; made by a move or Close it raises nothing. Back on a row whose modify was vetoed, a Card shows the stored row. A List or ListPart shows the row as typed after a Previous that answers Yes, when it is open for editing over a stored table in its primary key, not modal, with fields of Rec only and no trigger that reads rows; every other way back is refused for a named No and shows the stored row for `exit(false)`. An `exit(false)` of an extension at the insert of a top-level List keeps the pinned path. OnDeleteRecord is not covered.",
    tests: "An outside reporter's repro of OnQueryClosePage passes on real BC. No Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 3020. Measured on a local BC with standalone apps: OnQueryClosePage (page, request page), OnInsertRecord and OnModifyRecord end with Yes after no exit, a bare `exit;` last or inside `if`, or as the only exit; a named return value of the record triggers reads Yes before an assignment; the four forms of No (named or `exit(false)`, page or extension) give equal cells on a Card, a List, a Card with a temporary source and a ListPart; OnFindRecord and a control's OnLookup end with No; OnNextRecord with 0.",
    awaiting: Awaiting {
        issues: &[12341],
        cases: &[r#"corpus-pr3020:"PTA Trigger Answer Tests""#],
        since: "2026-12-28",
    },
}
