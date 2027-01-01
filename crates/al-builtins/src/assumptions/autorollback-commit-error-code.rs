AutorollbackCommitErrorCode => {
    id: "autorollback-commit-error-code",
    assumed: "The error of a Commit that TransactionModel AutoRollback refuses has the code TestExplicitCommitNotAllowed, which GetLastErrorCode answers, also outside the pinned states (al-vm `Session::auto_rollback_commit_pinned`): after a read, a lock, a query or another call that needs the session, and where the Commit runs in a table trigger, an event subscriber, a report, a page or a Message or Confirm handler. Marked where GetLastErrorCode reads it; a test that reads only its text stays clean. Marked too, but not in the probe: an Insert before the asserterror, and a Commit in a deeper call. (Pinned: corpus:\"LT DB Duplicate Buffer\"/TxAutoRollback_NothingWrittenThenCommit and its siblings.)",
    tests: "None known.",
    probe: "session-system/transaction-type/TxTypeOtherStates.al of corpus pull request 2891, codeunit TxO AutoRollback Commit.",
    awaiting: Awaiting {
        issues: &[10765],
        cases: &[
            r#"corpus-pr2891:"TxO AutoRollback Commit""#,
        ],
        since: "2026-12-26",
    },
}
