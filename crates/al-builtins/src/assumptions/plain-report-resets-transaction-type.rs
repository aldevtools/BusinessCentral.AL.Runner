PlainReportResetsTransactionType => {
    id: "plain-report-resets-transaction-type",
    assumed: "A ProcessingOnly report without a TransactionType and a data item that runs without its request page leaves Database.CurrentTransactionType at UpdateNoLocks when it is the first step after a Commit and a set to another type, an earlier test method of the codeunit ran the same report right after a Commit, and neither run used the database, the isolated storage, a number sequence or another session call, committed, set the type or failed (al-vm `Session::note_type_at_report`): Run and RunModal of a report variable and the static Report.Run, in the code of a test under TransactionModel AutoCommit. Marked where AL code reads the type after it, until a set that takes effect. Everywhere else a report keeps the type, which no corpus case reads: inside an asserterror, a Codeunit.Run or a trigger, under AutoRollback and None, with a layout, by SaveAs, Execute or the static RunModal, after another report only, when the earlier run was not right after a Commit, and when the report has a data item or makes one of those calls.",
    tests: "None known.",
    probe: "session-system/transaction-type/TxTypeOtherStates.al of corpus pull request 2891, codeunit TxO Plain Report.",
    awaiting: Awaiting {
        issues: &[10765],
        cases: &[
            r#"corpus-pr2891:"TxO Plain Report""#,
        ],
        since: "2027-01-01",
    },
}
