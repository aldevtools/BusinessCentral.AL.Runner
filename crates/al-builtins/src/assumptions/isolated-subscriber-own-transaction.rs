IsolatedSubscriberOwnTransaction => {
    id: "isolated-subscriber-own-transaction",
    assumed: "Under TransactionModel::None an isolated event's subscriber runs in a transaction of its own, which the test body does not have (al-vm `isolated_commit.rs`): it may write, and a Codeunit.Run or an Xmlport.Import as a statement, a TestPage operation and a report run in that transaction and do not commit it. The subscriber's error undoes its writes, and without an error they stay. Marked when a subscriber under TransactionModel::None writes a row.",
    tests: "None: no Microsoft test is known to raise an isolated event under TransactionModel::None.",
    probe: "Corpus PR 2466 (open), tests/al-language/events/isolated-events/IsolatedSubscriberMoreCommits.al, codeunit \"TxB Ic Tests\", cells N1 to N4 (a statement Codeunit.Run, a statement Xmlport.Import, a page action, a report) and their controls, alike on every supported major in its CI. N1 to N4 expected the row of the operation to stay in that run and read it undone; N5 to N7 (no operation before the write, a used Codeunit.Run, a Commit()) are not read yet.",
    awaiting: Awaiting {
        issues: &[10987],
        cases: &[r#"corpus-pr2466:"TxB Ic Tests""#],
        since: "2026-12-22",
    },
}
