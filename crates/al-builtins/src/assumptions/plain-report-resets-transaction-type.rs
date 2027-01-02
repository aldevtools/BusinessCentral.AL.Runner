PlainReportResetsTransactionType => {
    id: "plain-report-resets-transaction-type",
    assumed: "A report without a TransactionType that runs without its request page sets Database.CurrentTransactionType to UpdateNoLocks as it starts, after OnInitReport and before OnPreReport, when the open transaction has not started and another report of any kind ran in the test codeunit before (al-vm `Session::later_report_sets_type`). What the report contains and what starts it do not matter: Run, RunModal, the static forms, Execute and SaveAs as Xml, in a procedure, a TryFunction, an asserterror, a table trigger, an event subscriber or a Codeunit.Run that is not guarded, under AutoCommit and AutoRollback. The transaction has started, and the type stays, after a database call, a lock, a query, a test page or an isolated storage call, and the first report of the codeunit starts it itself; a number sequence call, CompanyName and UserId do not start it. An Update report after such a report runs in a transaction world of its own. Marked where AL code reads the type, until a set that takes effect, and in every test where the type was Snapshot, Browse or Report, because a write raises there. Main's type stays in a guarded Codeunit.Run and under TransactionModel None, in a report, after another session call, after a SaveAs in another format, and outside a test.",
    tests: "None known.",
    probe: "session-system/transaction-type/ReportStartType.al, branch 10765-report-start-type of the corpus fork (153 tests, its pull request is not open yet), and TxTypeOtherStates.al of corpus pull request 2891, codeunit TxO Plain Report.",
    awaiting: Awaiting {
        issues: &[10765],
        cases: &[
            r#"corpus-pr2891:"TxO Plain Report""#,
        ],
        since: "2027-01-01",
    },
}
