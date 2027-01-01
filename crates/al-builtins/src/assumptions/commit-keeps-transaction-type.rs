CommitKeepsTransactionType => {
    id: "commit-keeps-transaction-type",
    assumed: "A Commit keeps Database.CurrentTransactionType also outside the exact pinned states (al-vm `Session::commit_keeps_type_pinned`): at UpdateNoLocks after a read, a Modify, two Inserts or an Insert and another read than a Get, at Snapshot, Browse and Report after another read than one FindFirst as a condition, after a lock, a rollback, a report, a Codeunit.Run, a query, an isolated storage or a number sequence call at any type, inside an asserterror, in a codeunit's first test method, under TransactionModel None, and where the Commit runs in a trigger, an event subscriber, a Codeunit.Run, a report or a TryFunction. Marked where AL code reads such a type (a CurrentTransactionType read or set, an Update report run without its request page), also in a later test method that carried it. Marked too, but not in the probe: a Commit after a call of a page or an XmlPort, after two reads or a read of another form, and one in install or login code, a page, a handler. (Pinned: corpus:\"TxU Update Report Tx\"/TxU21_TypeAfterCommit_DefaultWrite and its siblings; at Update every Commit, corpus:\"Probe System Enum Members\"/CurrentTransactionType_SetAfterReadOnlyAndAfterCommit.)",
    tests: "None known.",
    probe: "session-system/transaction-type/TxTypeOtherStates.al of corpus pull request 2891, codeunit TxO Commit Type.",
    awaiting: Awaiting {
        issues: &[10765],
        cases: &[
            r#"corpus-pr2891:"TxO Commit Type""#,
        ],
        since: "2026-12-26",
    },
}
