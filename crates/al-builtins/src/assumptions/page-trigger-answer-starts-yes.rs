PageTriggerAnswerStartsYes => {
    id: "page-trigger-answer-starts-yes",
    assumed: "The client presets the answer of a page's Boolean OnQueryClosePage (a request page's too), OnInsertRecord and OnModifyRecord to Yes. Without a named return value, a bare `exit;` answers Yes. In OnInsertRecord and OnModifyRecord, a page extension's too, the end of the body beside an `exit(value)` that did not run is Yes, and a named return value reads Yes before an assignment. That Yes is served on any page type and open mode, at a save by a call, an action, a move or Close, after a GoToKey that found no row, and whether the body changes Rec or writes another row. A named return value that ends false, also computed from that Yes, is not covered: the page's own is refused outside the pinned cells, and a page extension's is refused when it follows a read of that Yes.Three shapes end another way in BC and are refused for the page's own trigger, for a named value that is Yes only by the preset too: at a modify, test code changed the stored row after the page read it; an earlier call on the page raised; OnInsertRecord stored the row itself. A page extension in those shapes keeps the veto of its default value, in the later modify of a row its insert trigger found stored too. OnDeleteRecord is not covered.",
    tests: "An outside reporter's repro of OnQueryClosePage passes on real BC. No Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 3020. Measured on a local BC with standalone apps: OnQueryClosePage (page, request page), OnInsertRecord and OnModifyRecord end with Yes after no exit, a bare `exit;` last or inside `if`, or as the only exit; a named return value of the record triggers reads Yes before an assignment; OnFindRecord and a control's OnLookup end with No; OnNextRecord with 0.",
    awaiting: Awaiting {
        issues: &[12341],
        cases: &[r#"corpus-pr3020:"PTA Trigger Answer Tests""#],
        since: "2026-12-28",
    },
}
