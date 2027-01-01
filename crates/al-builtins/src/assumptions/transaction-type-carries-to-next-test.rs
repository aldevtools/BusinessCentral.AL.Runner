TransactionTypeCarriesToNextTest => {
    id: "transaction-type-carries-to-next-test",
    assumed: "A test method starts with the Database.CurrentTransactionType the test method before it in the codeunit left, also where no pinned case reads it (al-vm `Session::test_method_ended`): the test before ended at Update with a read, a write, a lock, a rollback or a Codeunit.Run, set the type in a trigger, a subscriber, a TryFunction, a Codeunit.Run or an asserterror, or left the type of an earlier test as it was, or under TransactionModel AutoRollback, or the next one runs under it. A test under TransactionModel None starts with the type the last such test left, and the test after it starts with UpdateNoLocks; UpdateNoLocks is marked there only when one type for all test methods would be another. Marked where AL code reads such a type (a CurrentTransactionType read or set, an Update report run without its request page), until a set that takes effect or a Commit at Update. Marked too, but not in the probe: a test before that ended with a read, a lock or a report at Snapshot, Browse or Report (Browse with one FindFirst is pinned), one that failed, did not run or was skipped, and a test isolation other than Codeunit. (Pinned: a set to Browse, Snapshot, Report or Update as the last step, a FindFirst after Browse, a Commit after Snapshot, corpus:\"TxU Type Next Test\".)",
    tests: "None known.",
    probe: "session-system/transaction-type/TxTypeOtherStates.al of corpus pull request 2891, codeunit TxO Type Next Test.",
    awaiting: Awaiting {
        issues: &[10765],
        cases: &[
            r#"corpus-pr2891:"TxO Type Next Test""#,
        ],
        since: "2026-12-26",
    },
}
