StaleWriteAfterFreeRead => {
    id: "stale-write-after-free-read",
    assumed: "A Modify, Delete or Rename raises DB:RecordChanged when another variable changed the row since the buffer read it, the row was committed at that read, the read took no lock, and the open transaction had not written or locked the table before it. The read is a Get, Find, FindFirst, FindLast, FindSet, Next or GetBySystemId, through a Record or a RecordRef. The buffer may have been assigned, copied, transferred or moved through a RecordRef. The other write is a Modify, a Delete and Insert, or a Rename and back. These keep the runner's earlier answer: a Delete or Rename that runs triggers or subscribers, a test right after a TransactionModel::None test (BC accepts the write there, not explained), a write by another session, a page variable, a ModifyAll that runs row by row, an Insert or Rename through a RecordRef as the other write, a changed LockTimeout, a rollback in the open transaction, another company, a temporary table. FindSet over more rows than one fetch and a ReadIsolation on the other variable are not measured.",
    tests: "None of Microsoft's tests; al-runner issue 12735.",
    probe: "Corpus pull request 3180 (open), tests/al-language/datatypes/record/modify/StaleWriteCommittedRowTests.al and StaleWriteCommittedRowModels.al; a local BC of the 28 series answered each cell.",
    awaiting: Awaiting {
        issues: &[12735],
        cases: &[r#"corpus-pr3180:"LT SW Tests""#, r#"corpus-pr3180:"LT SW Model Tests""#],
        since: "2026-12-31",
    },
}
