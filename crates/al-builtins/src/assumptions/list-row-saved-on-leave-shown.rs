ListRowSavedOnLeaveShown => {
    id: "list-row-saved-on-leave-shown",
    assumed: "A row of a list, worksheet or list part that the test edited and a TestPage move (Next, Previous, First, Last, GoToKey, GoToRecord) saved is shown as the save stored it when a later move comes back to it: the typed value, what OnModifyRecord and the table's OnModify wrote, and its FlowFields calculated after the save. With OnAfterGetRecord and without OnAfterGetCurrRecord no trigger runs when the cursor comes back (with OnFindRecord and OnNextRecord too). Also after test code changed the stored row, until the client reads the row again. A row OnModifyRecord answered false for without storing it, and a row CurrPage.SaveRecord or CurrPage.Update stored in OnValidate, keep the earlier answer. Known to differ from BC and not covered: the value of a page variable OnValidate sets, and rows after an action of the page ran in between.",
    tests: "No Microsoft test. Found by a generated grid of 4,516 cases on a local BC (page kinds with and without OnAfterGetRecord, OnFindRecord, a filtered view, moves, edits).",
    probe: "corpus:\"SRS Tests\", 41 of its 45 tests: six page kinds by five ways off the row and back; a filtered list and list part with OnFindRecord and a list whose OnAfterGetRecord writes Rec, by two ways; two edited rows, a row test code changed after the save (three ways), and the first row left with Next. The other four measure what the runtime does not do yet: the OnAfterGetRecord call before the save, Previous and First on the first row saving nothing, and CurrPage.SaveRecord in OnValidate.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"no-open-probe:TestSavedRowShown"#],
        since: "2026-12-26",
    },
}
