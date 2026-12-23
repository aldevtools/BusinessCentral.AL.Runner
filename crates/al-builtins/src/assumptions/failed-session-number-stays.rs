FailedSessionNumberStays => {
    id: "failed-session-number-stays",
    assumed: "Under Disabled test isolation, a number that a session `StartSession` started took with `NumberSequence.Next` stays taken when the session then fails with an error, while the rows it wrote since its last Commit are gone (`failed-session-rolls-back`, whose conditions all hold too): the starting session's `Exists` finds the sequence and its own `Next` gives the number after. The shape (al-vm `bgsession.rs` `BgNotes`): a sequence of the session company that existed before the session started, with no Insert, Restart or Delete of a sequence open in the starting session; one or more `Next` calls, each after a write to a table in the transaction that the error rolls back, with or without a Commit before that write; no Commit and no other rollback between the `Next` and the end of the session. Not served, so main's refusal stays: a session that ends with the error of `module-info-read-after-failed-lookup` after a `Next` (no cell has both), a `Next` with no write before it in its transaction, a `Next` followed by a Commit or by a rollback the session catches, a sequence made with CompanySpecific = false, `Next` calls in two transactions, and every other NumberSequence call in the session (Exists, Current, Range, Insert, Restart, Delete).",
    tests: "No Microsoft test. Measured by the corpus pull request's CI on the middle and the newest supported major, the same on both; on the oldest the session is refused before it starts.",
    probe: "Corpus pull request 2405 (merged, not pinned yet), tests/al-language/session-system/background-session/BgSessionBoundaries.al, cells S05, S06 and S07.",
    awaiting: Awaiting {
        issues: &[11037],
        cases: &[r#"corpus-pr2405:"TxB Session Tests"/Session_StartSession_TwoInsertsThenError_NoRowStays"#, r#"corpus-pr2405:"TxB Session Tests"/Session_StartSession_FiveInsertsThenError_NoRowStays"#, r#"corpus-pr2405:"TxB Session Tests"/Session_StartSession_CommitBeforeInsertsThenError_NoRowStays"#],
        since: "2026-12-23",
    },
}
