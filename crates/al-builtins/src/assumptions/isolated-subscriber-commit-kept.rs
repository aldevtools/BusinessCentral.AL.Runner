IsolatedSubscriberCommitKept => {
    id: "isolated-subscriber-commit-kept",
    assumed: "An isolated event's subscriber whose error the caller does not see undoes exactly its writes since the last Commit(), and every Commit() is durable (al-vm `isolated_commit.rs`): wherever the Commit() runs (the subscriber's body, a procedure it calls, levels down), whatever was written before it (nothing, Inserts, a Modify, a Delete, a trigger's write to a second table), with other subscribers of the same raise (the rollback is done before the next one runs), in a nested isolated event (its Commit() is durable for the outer subscriber too), with rows the caller committed, and whatever the error route (an Error in the body, a helper or a table trigger, a raise inside a used Codeunit.Run). One shape no cell reaches keeps the answer from before, the store as it was when the subscriber started: a write of a demo table during the subscriber invocation.",
    tests: "al-runner issue 10987: an isolated subscriber that inserts a row, commits, inserts a second row and raises lost the committed row too.",
    probe: "Corpus PR 2400 (merged, not yet pinned): tests/al-language/codeunits/TransactionEndShapes.al, codeunit \"TxShape Tests\", CommitThenError_RowsAfterTheEvent (row 1 is there, row 2 is not, count 1, the last error is the subscriber's text) and the control CommitNoError_RowsAfterTheEvent. Corpus PR 2405 (draft): tests/al-language/codeunits/TransactionBoundaryShapes.al, codeunit \"TxB Event Tests\", H1a-H6e (the Commit's call depth, the writes before it, several subscribers, a nested isolated event, caller-committed rows, error and publisher routes). Both the same on the three BC majors the corpus CI runs.",
    awaiting: Awaiting {
        issues: &[10987],
        cases: &[r#"corpus-pr2400:"TxShape Tests"/CommitThenError_RowsAfterTheEvent"#, r#"corpus-pr2405:"TxB Event Tests""#],
        since: "2026-12-19",
    },
}
