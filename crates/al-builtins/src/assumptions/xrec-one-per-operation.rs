XrecOnePerOperation => {
    id: "xrec-one-per-operation",
    assumed: "Two shapes of corpus PR 1864 that main refuses or answers with the blank xRec (al-vm `records/xrec_operation.rs`). (1) `RecordRef.GetTable` of a Variant that holds the xRec of a table extension's insert or delete trigger that `xrec-insert-delete-call` serves, while that xRec (normal or temporary) has no filters or only `SetRange` filters with both ends in filter group 0, filter group 0, no marks, not MarkedOnly, the primary key, ascending order, no field in descending order and the session company, and while a measured call runs and every measured call that runs is a single `Insert` or `Delete` statement (no row of a `DeleteAll`): the RecordRef holds the xRec's fields; only RecordRef.Number, RecordRef.Field and FieldRef.Value run on it, every other method refuses. (2) A procedure of the table called on a record variable in the statement right after a `Rename` statement of the same call of a `[Test]` method on that variable (both expression statements, next to each other in one statement list; no record method on the variable between), on a table outside Microsoft's apps: its xRec holds the field values of the Rename's xRec as the Rename left it (the record with the old key, and a table procedure's assignment to xRec in the Rename's triggers). Only the first such call; every other call after a Rename keeps main's blank xRec.",

    tests: "No Microsoft test. Outside reports: al-runner issues 6924 (a partner suite), 9609.",
    probe: "Corpus PR 1864 (open), record/xrec-whole/XRecWholeTests.al, codeunit \"LT XRM Tests\" (Row_Fresh_InsertTrue :192, Row_Fresh_DeleteTrue :304, Row_Get_Rename :660-686, Row_Mutate_TableProcInRename), XRecWholeObjects.al:1268-1333 (the GetTable read), identical in a standalone app on the latest minor of majors 27, 28 and 29 on a local BC.",
    awaiting: Awaiting {
        issues: &[6924, 9609],
        cases: &[r#"corpus-pr1864:"LT XRM Tests""#],
        since: "2026-12-03",
    },
}
