PlainReportResetsTransactionType => {
    id: "plain-report-resets-transaction-type",
    assumed: "A report without a TransactionType that runs without its request page sets Database.CurrentTransactionType to UpdateNoLocks as it starts, after OnInitReport and before OnPreReport, when the open transaction has not started and another report of any kind ran in the test codeunit before (al-vm `Session::later_report_sets_type`). What the report contains and what starts it do not matter: Run, RunModal, the static forms, Execute and SaveAs as Xml, in a procedure, a TryFunction, an asserterror, a table trigger, an event subscriber or a Codeunit.Run that is not guarded, under AutoCommit and AutoRollback. The transaction has started, and the type stays, after a database call, a lock, a query, a test page or an isolated storage call, and the first report of the codeunit starts it itself; a number sequence call (Exists, Insert, Next, Range, Current, Restart, Delete), CompanyName and UserId do not start it, and a rollback ends the transaction (after a record read or a test page main's type stays). Marked where AL code reads the type, until a set that takes effect, and in every test where the type was Snapshot, Browse or Report, because a write raises there. Main's type also stays where Business Central sets it: after a guarded Codeunit.Run that succeeded, and after a first report that quit in OnInitReport. Main's type stays in a guarded Codeunit.Run, in the subscriber of an isolated event and after such an event until the next Commit or rollback, and under TransactionModel None, in a report, after another session call, after a SaveAs in another format, and outside a test.",
    tests: "None known.",
    probe: "session-system/transaction-type/ReportStartType.al, branch 10765-report-start-type of the corpus fork (191 tests, its pull request is not open yet), and TxTypeOtherStates.al of corpus pull request 2891, codeunit TxO Plain Report.",
    awaiting: Awaiting {
        issues: &[10765],
        cases: &[
            r#"corpus-pr2891:"TxO Plain Report""#,
            "no-open-probe:ReportStartType",
        ],
        since: "2027-01-01",
    },
}
