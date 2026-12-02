TransactionTypeCarriesToNextTest => {
    id: "transaction-type-carries-to-next-test",
    assumed: "A test method starts with the Database.CurrentTransactionType the test method before it in the codeunit left when that test method did not pass (a failure, a refusal) and the type is Update, Browse, Snapshot or Report, or when the type is none of UpdateNoLocks, Update, Browse, Snapshot and Report. The corpus pins the five types only after a test method that passed (session-system/TxTypeNextTestMethod.al:22-145, TestClearAllTransactionTypeContracts.al:12-13). Marked where AL code reads such a carried type or writes at it (al-vm `start_test_transaction_type`, `transaction_type_seen`).",
    tests: "The outside reporter's repro (al-runner issue 8606).",
    probe: "Probe queued (2026-11-29): a test method that sets Browse after a Commit and then fails, and the next test method reads the type at its start, saves it and sets it back after a Commit. The type after a test that ran to its end is pinned (corpus pull request 1488, TxTypeNextTestMethod.al TxN01 to TxN12).",
    awaiting: Awaiting {
        issues: &[8606],
        cases: &["no-open-probe:TxTypeNextTestAfterFailure"],
        since: "2026-11-29",
    },
}
