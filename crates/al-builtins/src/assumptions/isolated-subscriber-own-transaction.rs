IsolatedSubscriberOwnTransaction => {
    id: "isolated-subscriber-own-transaction",
    assumed: "Under TransactionModel::None an isolated event's subscriber runs in a transaction of its own, which the test body does not have (al-vm `isolated_commit.rs`): it may write, and a Codeunit.Run or an Xmlport.Import as a statement, a TestPage operation and a report run in that transaction and do not commit it. The subscriber's error undoes its writes, and without an error they stay. Raised in a TryFunction whose result is used, the subscriber writes in the try, which refuses the write (corpus PR 2514, T6); this entry does not cover that. Marked when a subscriber under TransactionModel::None writes a row.",
    tests: "None: no Microsoft test is known to raise an isolated event under TransactionModel::None.",
    probe: "Corpus PR 2466 (merged, not yet pinned), tests/al-language/events/isolated-events/IsolatedSubscriberMoreCommits.al, codeunit \"TxB Ic Tests\", cells N1 to N7 (a statement Codeunit.Run, a statement Xmlport.Import, a page action, a report, no operation before the write, a used Codeunit.Run, a Commit()) and the controls KN1 to KN6 without the error, alike on every supported major in its CI.",
    awaiting: Awaiting {
        issues: &[10987],
        cases: &[r#"corpus-pr2466:"TxB Ic Tests""#],
        since: "2026-12-22",
    },
}
