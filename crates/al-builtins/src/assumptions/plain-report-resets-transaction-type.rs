PlainReportResetsTransactionType => {
    id: "plain-report-resets-transaction-type",
    assumed: "A ProcessingOnly report without a TransactionType that runs without its request page leaves Database.CurrentTransactionType at UpdateNoLocks when it is the first step after a Commit and a set to another type, an earlier test method of the codeunit ran the same report the same way, and the report does not use the database (al-vm `Session::note_type_at_report`): Run and RunModal of a report variable and the static Report.Run, in the code of a test under TransactionModel AutoCommit. Marked where AL code reads the type after it, until a set that takes effect. Everywhere else a report keeps the type, which no corpus case reads: inside an asserterror, a Codeunit.Run or a trigger, under AutoRollback and None, with a layout, by SaveAs, Execute or the static RunModal, after another report only, and when the report uses the database.",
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
