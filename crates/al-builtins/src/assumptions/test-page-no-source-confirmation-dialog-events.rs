TestPageNoSourceConfirmationDialogEvents => {
    id: "test-page-no-source-confirmation-dialog-events",
    assumed: "A ConfirmationDialog without a source table that the test opens with TestPage.OpenView or TestPage.OpenNew (the test's own call, at the top level, not modal, not a part) behaves as a StandardDialog does there: its page triggers and the platform page events of its subscribers run on the open as OnOpenPage, OnOpenPageEvent, OnAfterGetCurrRecord, OnAfterGetCurrRecordEvent (no OnAfterGetRecord, and none of the record events), a read of a field of the page works (an empty Text variable reads as the empty text and runs nothing), an action in area(Processing) is not on the page (invoking it raises 'The action with ID = n is not found on the page.' with the code TestActionNotFound and runs nothing), and Close runs OnQueryClosePage, OnQueryClosePageEvent, OnClosePage and OnClosePageEvent. OpenNew and OpenView give the same log, the same read and the same error, on Business Central 27, 28 and 29.",
    tests: "No Microsoft test. Corpus PR https://github.com/aldevtools/BusinessCentral.AL.Language.Tests/pull/2041 (events/page-events/NoSourcePageEvents.al, page 97622 and its subscribers in NoSourcePageFixtures.al): NoSourceConfirmDialog_OpenView_EventLog and NoSourceConfirmDialog_OpenNew_EventLog in codeunit \"LT PNS Events\", measured on a local BC of each supported major (27.5, 28.5 and 29.0 read the same), before the CI run of the pull request.",
    probe: "Pin corpus PR 2041 with the next corpus bump. Refused or main's answer, not measured: a ConfirmationDialog opened with OpenEdit, RunModal, Page.Run or Trap, as a part, or an action in another area than Processing.",
    awaiting: Awaiting {
        issues: &[10445],
        cases: &[
            r#"corpus-pr2041:"LT PNS Events"/NoSourceConfirmDialog_OpenView_EventLog"#,
            r#"corpus-pr2041:"LT PNS Events"/NoSourceConfirmDialog_OpenNew_EventLog"#,
        ],
        since: "2026-12-08",
    },
}
