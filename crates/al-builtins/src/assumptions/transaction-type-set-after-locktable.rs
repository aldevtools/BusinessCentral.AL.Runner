TransactionTypeSetAfterLocktable => {
    id: "transaction-type-set-after-locktable",
    assumed: "After a Record.LockTable on a database table with no write, while the transaction type is UpdateNoLocks, Database.CurrentTransactionType set to Update or Snapshot raises DB:CannotChangeTransactionType, and a set to UpdateNoLocks, Browse or Report has no effect, as after a write. The lock may be another app's subscriber's in the company open, and there a locking ReadIsolation read and a RecordRef.LockTable lock count as a LockTable does.",
    tests: "No Microsoft test: the order by app dependency runs the subscriber of a dependency app under test first, so a later subscriber meets its lock (al-runner PR 11055).",
    probe: "Corpus PR 2655 (merged; its files were first in corpus PR 2501, closed), events/company-open-state, measured on the 28 series, minor 5: every TransactionType set after a LockTable, an Insert or nothing, in an OnCompanyOpen subscriber after a dependency app's and in the code of a test, and in an OnCompanyOpen subscriber after a dependency app's FindSet under ReadIsolation UpdLock or RepeatableRead, RecordRef.LockTable or RecordRef FindSet under ReadIsolation UpdLock. Still to measure: the other supported releases (the corpus CI of the PR); another locking read than a FindSet under ReadIsolation UpdLock or RepeatableRead in the company open; a locking ReadIsolation or a RecordRef.LockTable outside it; another type than UpdateNoLocks at the lock.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2655:"LT COS Tests""#],
        since: "2026-12-23",
    },
}
