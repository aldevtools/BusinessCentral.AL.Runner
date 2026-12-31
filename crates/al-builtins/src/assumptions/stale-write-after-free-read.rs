StaleWriteAfterFreeRead => {
    id: "stale-write-after-free-read",
    assumed: "A Modify, Delete or Rename raises DB:RecordChanged when another variable changed the row since the buffer read it, the row was committed at that read, the read took no lock, and the open transaction had not written or locked the table before it. The read is a Get, Find, FindFirst, FindLast, FindSet, Next or GetBySystemId, through a Record or a RecordRef. The buffer may have been assigned, copied, transferred or moved through a RecordRef. The other write is a Modify, a Delete and Insert, or a Rename and back. These keep the runner's earlier answer: a Delete or Rename that runs triggers or subscribers, a test right after a TransactionModel::None test (BC accepts the write there, not explained), a write by another session, a read outside a test method (install, upgrade, login, company-open and test runner event code), a read inside a trigger or subscriber of a running write of the same table, a read through the Rec or xRec of a page, a read by the platform for a page or a report, a FindSet or Next on a table of more than 50 rows (it may need more than one fetch), a ReadIsolation on the variable that made the other write, a ModifyAll that runs row by row, an Insert or Rename through a RecordRef as the other write, a changed LockTimeout, a rollback in the open transaction, another company, a temporary table.",
    tests: "None of Microsoft's tests; al-runner issue 12735.",
    probe: "Corpus pull request 3180 (open), tests/al-language/datatypes/record/modify/StaleWriteCommittedRowTests.al and StaleWriteCommittedRowModels.al; a local BC of the 28 series answered each cell.",
    awaiting: Awaiting {
        issues: &[12735],
        cases: &[r#"corpus-pr3180:"LT SW Tests""#, r#"corpus-pr3180:"LT SW Model Tests""#],
        since: "2026-12-31",
    },
}
