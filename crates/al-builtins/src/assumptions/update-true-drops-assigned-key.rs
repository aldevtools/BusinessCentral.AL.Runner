UpdateTrueDropsAssignedKey => {
    id: "update-true-drops-assigned-key",
    assumed: "CurrPage.Update(true) in an action of a List or NavigatePage without a host, after the action changed only primary key fields of Rec (the key of another row, a key of no row, the empty key): Rec is the shown row again, nothing is written under the assigned key, no error, and the call goes on as if no key had been assigned (al-vm `pages/update_true_assigned_key.rs`), with what the runner answers then: when the action's filter hides the shown row, the reading of the page's OnAfterGetCurrRecord is not the measured one. Served on a stored row with no unsaved edit, stored as the page read it, on a page without OnModifyRecord, page extension or subscriber, over a stored table without table extension, OnModify, OnRename or subscriber. A changed non-key field, another page type, a part, SaveRecord and every other case keep the earlier answer.",
    tests: "No Microsoft test. Found on al-runner issue 11723.",
    probe: "Corpus PR 2655 (aldevtools/BusinessCentral.AL.Language.Tests, merged, not in the pinned corpus yet), 54 cells with an assigned key and Update(true): codeunits \"PGU RowEdit Open\", \"PGU RowEdit OpenEdit\", \"PGU RowList Open\", \"PGU RowNav Modal\", \"PGU RowNav Open\" and \"PGU RowTrig Open\". Delete the entry when the pin holds them and all pass.",
    awaiting: Awaiting {
        issues: &[11723],
        cases: &[r#"corpus-pr2655:"PGU RowEdit Open""#, r#"corpus-pr2655:"PGU RowEdit OpenEdit""#, r#"corpus-pr2655:"PGU RowList Open""#, r#"corpus-pr2655:"PGU RowNav Modal""#, r#"corpus-pr2655:"PGU RowNav Open""#, r#"corpus-pr2655:"PGU RowTrig Open""#],
        since: "2026-12-27",
    },
}
