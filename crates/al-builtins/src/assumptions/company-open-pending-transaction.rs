CompanyOpenPendingTransaction => {
    id: "company-open-pending-transaction",
    assumed: "In the company the test session opens, the OnCompanyOpen subscribers of Company Triggers share one transaction, and every OnCompanyOpenCompleted subscriber, the login raise among them, starts with no write transaction and no lock: what was pending is committed. While the company opens and a write or a lock of the transaction is pending: a guarded XmlPort.Import called statically returns false with the stopped transaction's error as the last error; Database.MinimumActiveRowVersion, also after a Commit that made writes durable, is the first row version after the committed ones (only its being positive is measured); StartSession answers true, and the session runs at once, its writes committed with the opening's; after a locking RecordRef.ReadIsolation read IsInWriteTransaction is true. After a read with no write and no lock, while the transaction type is UpdateNoLocks, a set of Database.CurrentTransactionType to another type takes effect.",
    tests: "No Microsoft test: the order by app dependency runs the subscriber of a dependency app under test first, so a later subscriber meets its pending transaction (al-runner PR 11055).",
    probe: "Open corpus PR 2501, events/company-open-state/CosCompanyOpenTests.al, measured on the 28 series, minor 5: a subscriber after a dependency app's LockTable, Insert, FindFirst or nothing, in OnCompanyOpen, OnAfterLogin and OnCompanyOpenCompleted, and after a FindSet, a RecordRef read, a FindSet under ReadIsolation UpdLock or RepeatableRead, a RecordRef.LockTable and a RecordRef FindSet under ReadIsolation UpdLock in OnCompanyOpen and OnCompanyOpenCompleted. Still to measure: the other supported releases (the corpus CI of the PR); the exact value of MinimumActiveRowVersion; a pending Modify, Delete or Rename; the new session's own view of the pending rows; another locking read (another Find method, an isolation level set before a Commit).",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2501:"LT COS Tests""#],
        since: "2026-12-22",
    },
}
