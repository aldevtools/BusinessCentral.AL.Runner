TransactionTypeCarriesToNextTest => {
    id: "transaction-type-carries-to-next-test",
    assumed: "A test method starts with the Database.CurrentTransactionType the test method before it in the codeunit left, not UpdateNoLocks: Browse, Snapshot and Report as well, and an Update report at the start of the test after one that left Update enters no transaction world. Marked where AL code reads such a carried type, Update as well (a CurrentTransactionType read or set, an Update report run without its request page), until a set that takes effect or a Commit at Update (Update carried into a test that commits and writes is pinned: corpus:\"Probe ClearAll TxType\"/CurrentTransactionType_AfterAWrite_IsUpdate_AndASetIsIgnored). Only a type a test method of the same codeunit left carries: the first test method starts at UpdateNoLocks whatever install code left (the file header of corpus:\"Probe ClearAll TxType\"), and a set to another type at its start, before a Commit or the rollback of an asserterror in the code of the test, is refused (whether the test runner's transaction has started there depends on the runner and on what ran before it: the description of corpus pull request 1520).",
    tests: "The outside reporter's repro (al-runner issue 8606).",
    probe: "session-system/TxTypeNextTestMethod.al of corpus pull request 1488, TxN01 to TxN12 (Browse, Snapshot, Report and Update left by a set after a Commit, Browse with a read after the set, Snapshot a Commit kept; the type at the next test's start, and an Update report there), green on a local Business Central container and in the corpus pull request's CI on every supported major.",
    awaiting: Awaiting {
        issues: &[8606],
        cases: &[r#"corpus-pr1488:"TxU Type Next Test""#],
        since: "2026-11-21",
    },
}
