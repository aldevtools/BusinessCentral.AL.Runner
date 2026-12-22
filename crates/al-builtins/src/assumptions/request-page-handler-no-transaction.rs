RequestPageHandlerNoTransaction => {
    id: "request-page-handler-no-transaction",
    assumed: "The own code of a [RequestPageHandler] has no transaction, whether Report.Run, Report.RunModal or Report.RunRequestPage opened the request page, with and without TransactionType = Snapshot, in a test with TransactionModel AutoCommit or None: an Insert, Modify, Delete, DeleteAll, ModifyAll or Rename of a table that is not temporary, and a LockTable without arguments, raise DB:BWTMissing (\"A transaction must be started before changes can be made to the database.\"), also after a Commit of the handler, and the page closes with Cancel. Own code is also a procedure of another codeunit, a subscriber of an event it raises, a table trigger that Validate runs, and a RecordRef. In a TryFunction whose result the handler uses, an Insert raises TryFunctionWrite, which names the report (\"Report <id> - <name>\") as the caller. What the handler starts has a transaction of its own and writes: OnValidate, OnQueryClosePage and OnClosePage of the request page, a TestPage, a report without a request page, and a Codeunit.Run, whose rows stay when the handler's own write is refused later. Under TransactionModel AutoRollback everything writes. Pinned, so not through this entry: an Insert in the body of the handler of a RunRequestPage (corpus:\"PA Report Contracts\"/RequestPage_TableWriteInsideHandler) and of a static Report.Run of a report without a TransactionType (corpus:\"LT AZ Handler Tests\"/RequestPageHandler_InsertBeforeOk).",
    tests: "None: no Microsoft test is known whose request page handler writes a table that is not temporary.",
    probe: "Corpus PR 2494 (open), tests/al-language/reports/transaction-type/ReportRequestHandlerWrites.al, codeunit \"LT RHW Tests\", and corpus PR 2472 (open), tests/al-language/reports/transaction-type/ReportSnapshotWritePlaces.al, codeunit \"LT RSW Tests\", the Snapshot_Handler_ and Snapshot_RequestPageHandler_ cells, both alike on every supported major in their CI.",
    awaiting: Awaiting {
        issues: &[11124],
        cases: &[r#"corpus-pr2494:"LT RHW Tests""#, r#"corpus-pr2472:"LT RSW Tests""#],
        since: "2026-12-22",
    },
}
