XrecOnePerOperation => {
    id: "xrec-one-per-operation",
    assumed: "One xRec per Insert, Modify, Delete or Rename of a Record variable that AL code calls (al-vm `records/xrec.rs`). (1) In a table extension's OnBeforeInsert, OnInsert, OnAfterInsert, OnBeforeDelete, OnDelete or OnAfterDelete trigger, xRec is the operation's one xRec: the record variable as passed to the call (its in-memory fields, for an insert the SystemId the variable had before the insert, for a delete the buffer before the missing fields of a partial load are read), the same handle the table's own trigger, the other extensions' triggers and a table procedure called on Rec get; a write of a trigger to Rec does not reach it, an assignment to it through a var parameter is seen by every later site of the same operation. A test is flagged when code reads that xRec (a field read, Format, a record method on it) while such a trigger runs. (2) After a Rename, a table procedure called on the variable reads the xRec of the Rename (the record with the old key) until the next record method on the variable or a whole-record write into it; then that read refuses. A test is flagged when it reads that xRec. Main's answer, not covered: Insert called from Base Application code and an assignment to the implicit xRec of a table procedure under a write trigger (both keep main's path, `records/xrec.rs` hooks), RecordRef.Insert and RecordRef.Delete, page saves, the own table's OnBefore/OnAfterValidateEvent subscribers.",
    tests: "No Microsoft test. Outside reports: al-runner issues 6924 (a partner suite), 9498, 9995, 8986, 9180, 9206.",
    probe: "Corpus PR 1864 (open), record/xrec-whole/XRecWholeTests.al, codeunit \"LT XRM Tests\": 405 cells (Row_Fresh_InsertTrue :177, Row_Fresh_ModifyTrue :230, Row_Fresh_DeleteTrue :284, Row_Get_Rename, Row_Mutate_*, Ext12_Mutate7_InsertTrue :10595, Row_LoadFields_DeleteTrue), identical in a standalone app on the latest minor of majors 27, 28 and 29 on a local BC.",
    awaiting: Awaiting {
        issues: &[6924, 9498, 9995],
        cases: &[r#"corpus-pr1864:"LT XRM Tests""#],
        since: "2026-12-02",
    },
}
