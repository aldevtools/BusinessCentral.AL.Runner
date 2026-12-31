ForcedCloseEvents => {
    id: "forced-close-events",
    assumed: "A page of type Card or Document that closes because an action deleted its row runs OnQueryClosePage, then raises OnQueryClosePageEvent, then runs OnClosePage, then raises OnClosePageEvent; the events get the Rec the triggers get. A subscriber that sets AllowClose to false keeps the page open: no OnClosePage and no OnClosePageEvent run, a page with a row left reads it again (OnAfterGetRecord, OnAfterGetCurrRecord), one without shows no row, and a later close asks again. Raised only when a subscriber listens to one of the two events, the row is gone from the store, the source record is not temporary, no page extension declares OnQueryClosePage or OnClosePage, and no part runs close code. Not measured, the answer before this entry (neither event is raised): a card that closes because its row left the view and is still stored, another page type, a temporary source, close triggers of a page extension, parts with close code. A subscriber that raises an error is not measured: its error is dropped and the page closes, as it did before; what it wrote before the error stays. A List stays open and raises nothing here. A page whose own OnQueryClosePage answers false keeps the refusal.",
    tests: "No Microsoft test. al-runner issue 12725, reported with a Microsoft-app card after a posting.",
    probe: "Corpus PR 3152 (aldevtools/BusinessCentral.AL.Language.Tests, open), codeunit \"EVT GoneClose Tests\", 120 cells measured on a local BC of the 28 series, minor 5: a Card with and without close triggers and a Document, opened with OpenEdit, OpenView, a trapped Page.Run and Page.RunModal, deleting the only, first or last row with and without CurrPage.Update(false), and a subscriber that vetoes.",
    awaiting: Awaiting {
        issues: &[12725],
        cases: &[r#"corpus-pr3152:"EVT GoneClose Tests""#],
        since: "2026-12-31",
    },
}
