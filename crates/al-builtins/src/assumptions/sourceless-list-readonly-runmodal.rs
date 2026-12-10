SourcelessListReadonlyRunmodal => {
    id: "sourceless-list-readonly-runmodal",
    assumed: "Page.RunModal(Id) of a List page without a SourceTable and with Editable = false, its return value used and a TestPage handler that answers OK or Cancel, opens as the pinned List with Editable unset does: OK reads LookupOK after the open events, the handler and the close events; Cancel reads LookupCancel with one more OnAfterGetCurrRecord and its event after the handler. Only after that TestPage handler ran, and only for the measured page facts: PageType List, no SourceTable, an explicit page id, a page whose only properties are PageType, ApplicationArea, UsageCategory and Editable, whose controls are fields and which no page extension extends.",
    tests: "No Microsoft test. A standalone probe on local Business Central containers of every supported major (27, 28 and 29) gave the same on each (al-runner pull request 10434, review round 2).",
    probe: "Corpus PR 2024 (draft) at 0ea27c412, tests/al-language/events/page-events/NoSourceListLookupRecord.al, codeunit 97829 \"LT SLR Tests\" (False_RunModalId_OK_ActionAndEventLog, False_RunModalId_Cancel_ActionAndEventLog).",
}
