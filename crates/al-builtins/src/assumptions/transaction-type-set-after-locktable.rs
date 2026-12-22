TransactionTypeSetAfterLocktable => {
    id: "transaction-type-set-after-locktable",
    assumed: "After a Record.LockTable on a database table with no write, while the transaction type is UpdateNoLocks, Database.CurrentTransactionType set to Update or Snapshot raises DB:CannotChangeTransactionType, and a set to UpdateNoLocks, Browse or Report has no effect, as after a write. The lock may be another app's subscriber's in the company open.",
    tests: "No Microsoft test: the order by app dependency runs the subscriber of a dependency app under test first, so a later subscriber meets its lock (al-runner PR 11055).",
    probe: "Open corpus PR 2501, events/company-open-state, measured on the 28 series, minor 5: every TransactionType set after a LockTable, an Insert or nothing, in an OnCompanyOpen subscriber after a dependency app's and in the code of a test. Still to measure: the other supported releases (the corpus CI of the PR); a locking ReadIsolation or a RecordRef.LockTable; another type than UpdateNoLocks at the lock.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2501:"LT COS Tests""#],
        since: "2026-12-23",
    },
}
