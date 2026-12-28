PageTriggerAnswerStartsYes => {
    id: "page-trigger-answer-starts-yes",
    assumed: "The client presets the answer of a page's Boolean OnQueryClosePage (a request page's too), OnInsertRecord and OnModifyRecord to Yes. Without a named return value, a bare `exit;` answers Yes (the page closes, the row is saved), in a page extension's record trigger too. With a named return value of OnInsertRecord or OnModifyRecord, a read before an assignment reads Yes, and a trigger whose assignment in a branch does not run answers Yes. OnDeleteRecord is not covered.",
    tests: "al-runner issue 12341 (the reporter's repro of OnQueryClosePage passes on real BC). No Microsoft test run on BC for this shape here.",
    probe: "Corpus PR TBD. Measured on a local BC with standalone apps: OnQueryClosePage (page, request page), OnInsertRecord and OnModifyRecord end with Yes after no exit, a bare `exit;` last or inside `if`, or as the only exit; a named return value of the record triggers reads Yes before an assignment; OnFindRecord and a control's OnLookup end with No; OnNextRecord with 0.",
}
