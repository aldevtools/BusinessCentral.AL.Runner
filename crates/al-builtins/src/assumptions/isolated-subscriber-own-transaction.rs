IsolatedSubscriberOwnTransaction => {
    id: "isolated-subscriber-own-transaction",
    assumed: "Under TransactionModel::None an isolated event's subscriber runs in a transaction of its own, which the test body does not have (al-vm `isolated_commit.rs`): it may write, and a Codeunit.Run or an Xmlport.Import as a statement, a TestPage operation and a report run in that transaction and do not commit it. The subscriber's error undoes its writes, and without an error they stay. Raised in a TryFunction whose result is used, the subscriber writes in the try, which refuses an Insert with TryFunctionWrite, not with the missing transaction; the event swallows the error and no row is written; where writes in a TryFunction are allowed (DisableWriteInsideTryFunctions off) that TryFunction changes nothing, and the subscriber writes. Marked when a subscriber under TransactionModel::None writes a row or has its Insert refused so.",
    tests: "None: no Microsoft test is known to raise an isolated event under TransactionModel::None.",
    probe: "Corpus PR 2466 (merged, not yet pinned), tests/al-language/events/isolated-events/IsolatedSubscriberMoreCommits.al, codeunit \"TxB Ic Tests\", cells N1 to N7 (a statement Codeunit.Run, a statement Xmlport.Import, a page action, a report, no operation before the write, a used Codeunit.Run, a Commit()) and the controls KN1 to KN6 without the error, and corpus PR 2514 (merged, not yet pinned), tests/al-language/reports/transaction-type/ReportHandlerReachedWrites.al, codeunit \"RPT HRW Tests\", T6 (the TryFunction), and corpus PR 2533 (merged, not yet pinned), tests/al-language-trywrite-allowed/TryWriteEvents.al, codeunit \"LT TW Event Tests\", W1 and W3 (writes in a TryFunction allowed), alike on every supported major in its CI.",
    awaiting: Awaiting {
        issues: &[10987],
        cases: &[r#"corpus-pr2466:"TxB Ic Tests""#, r#"corpus-pr2514:"RPT HRW Tests"/Test_NoTransactionUsedTryIsolatedInsert_WritesNothing"#, r#"corpus-pr2533:"LT TW Event Tests""#],
        since: "2026-12-22",
    },
}
