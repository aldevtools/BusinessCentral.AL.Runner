UpdateReportBySessionType => {
    id: "update-report-by-session-type",
    assumed: "A TransactionType = Update report that a report variable runs without its request page enters no transaction world while the session's type is Update, and a world for every other type, also where the run is not the exact one of a pinned cell (al-vm `Session::update_report_pinned`): a database call since the Commit or the set came from a trigger or an event subscriber, or through a RecordRef; or a run that enters a world inside an asserterror has no pending write. Marked too, but not in the probe: other combinations of the measured calls, Run where a cell has RunModal and the other way round, and a report that is not ProcessingOnly. (Pinned: corpus:\"TxU Update Report Tx\" and corpus:\"TxU Type Next Test\"/TxN12_StartsWithUpdateAndAnUpdateReportJoinsTheTransaction. Every other moment is refused.)",
    tests: "None known.",
    probe: "session-system/transaction-type/TxTypeOtherStates.al of corpus pull request 2891, codeunit TxO Update Report Tx.",
    awaiting: Awaiting {
        issues: &[10765],
        cases: &[
            r#"corpus-pr2891:"TxO Update Report Tx""#,
        ],
        since: "2026-12-26",
    },
}
