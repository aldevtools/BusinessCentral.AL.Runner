TriggerBareExitAnswersYes => {
    id: "trigger-bare-exit-answers-yes",
    assumed: "A bare `exit;` in a page's Boolean OnQueryClosePage (a request page's too) without a named return value answers Yes: the page closes. In a page's OnInsertRecord and OnModifyRecord without a named return value, in a trigger that also has an `exit(value)`, a bare `exit;` answers Yes and the row is saved, in a page extension's trigger too.",
    tests: "al-runner issue 12341 (the reporter's repro of OnQueryClosePage passes on real BC). No Microsoft test run on BC for this shape here.",
    probe: "Corpus PR TBD. Measured on a local BC with a standalone app: OnQueryClosePage (page, request page), OnInsertRecord and OnModifyRecord end with Yes after no exit, a bare `exit;` last or inside `if`; OnFindRecord and a control's OnLookup end with No; OnNextRecord with 0.",
}
