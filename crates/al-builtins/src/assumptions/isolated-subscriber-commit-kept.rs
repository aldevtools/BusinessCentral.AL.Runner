IsolatedSubscriberCommitKept => {
    id: "isolated-subscriber-commit-kept",
    assumed: "An isolated event's subscriber that calls Commit() in its own body and later raises an error keeps what it committed: the error, which the caller does not see, rolls back only its writes after the Commit() (al-vm `isolated_commit.rs`). Served when one isolated subscriber runs, the Commit() statement is the first transaction end inside it, and no write of a demo table stands. Every other shape keeps the answer from before, the store as it was when the subscriber started: a second commit or a rollback inside the subscriber, a commit in a procedure it calls or in a guarded run, a nested isolated event, a demo table write.",
    tests: "al-runner issue 10987: an isolated subscriber that inserts a row, commits, inserts a second row and raises lost the committed row too.",
    probe: "Corpus PR 2400 (merged, not yet pinned): tests/al-language/codeunits/TransactionEndShapes.al, codeunit \"TxShape Tests\", CommitThenError_RowsAfterTheEvent (row 1 is there, row 2 is not, count 1, the last error is the subscriber's text) and the control CommitNoError_RowsAfterTheEvent, the same on the three BC majors the corpus CI runs.",
    awaiting: Awaiting {
        issues: &[10987],
        cases: &[r#"corpus-pr2400:"TxShape Tests"/CommitThenError_RowsAfterTheEvent"#],
        since: "2026-12-19",
    },
}
