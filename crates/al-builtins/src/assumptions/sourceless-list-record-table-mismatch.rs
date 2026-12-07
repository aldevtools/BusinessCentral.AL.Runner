SourcelessListRecordTableMismatch => {
    id: "sourceless-list-record-table-mismatch",
    assumed: "Page.RunModal(Id, Rec) (its result used, discarded or compared) and Page.Run(Id, Rec) of a List page without a SourceTable, with Editable unset or Editable = false, handed a record of a table (with a row or without), fail before anything opens with 'The table IDs do not match.' (code TableIdMismatch): no page trigger, no page event and no handler runs. Only for the measured page facts: PageType List, no SourceTable, no field argument, an explicit page id, a page whose only properties are PageType, ApplicationArea, UsageCategory and Editable. Every other shape (id 0, a field argument, Editable = true, another page type) keeps main's answer.",
    tests: "No Microsoft test. A standalone probe on local Business Central containers of every supported major (27, 28 and 29) gave the same on each (al-runner pull request 10434, review round 2).",
    probe: "Corpus PR 2024 (draft) at 0ea27c412, tests/al-language/events/page-events/NoSourceListLookupRecord.al, codeunit 97829 \"LT SLR Tests\", 20 tests (the *_TableIdMismatch tests).",
}
