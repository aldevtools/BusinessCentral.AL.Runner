BulkWriteRouteStaleBuffer => {
    id: "bulk-write-route-stale-buffer",
    assumed: "What a ModifyAll or DeleteAll leaves behind depends on its route: one SQL statement, or row by row (database trigger flags on, a subscriber of the table's events, or a trigger with RunTrigger). An installed app such as Tests-TestLibraries turns the database triggers on for every table, which selects row by row. (1) A buffer a Get gave, also one that modified the row after it, and a copy of it by assignment, by value or RecordRef.GetTable, whose row a later ModifyAll of the open transaction wrote, with no other write of the row in that transaction but its Insert: after one statement its Modify() raises \"Sorry, we just updated this page\", and so does its Delete() of a committed row, while its Delete() of an inserted row writes; row by row, its Modify() and Delete() of a committed row raise DB:RecordChanged and those of an inserted row write. (2) A stale buffer from its own write, after a ModifyAll or DeleteAll that matched no row: after one statement its Modify() or Delete() writes; row by row it raises DB:RecordChanged, unless the open transaction touched the row or wrote the table otherwise. (3) ModifyAll(.., true) as one statement gives a row that has the value already a new SystemModifiedAt and row version. Writes with RunTrigger through the buffer, a route that the session has not asked, and a DeleteAll of a table with media fields keep the earlier answer.",
    tests: "None of Microsoft's tests; al-runner issues 12659 and 12662.",
    probe: "Corpus pull request 3137 (open), tests/al-language/datatypes/record/modifyall/BulkWriteByRow.al; a local BC of the 28 series answered each cell of a standalone app with and without the flag subscriber, and a second app the Ref_*, Copy_* and Param_* cells of the three copies (Modify and Delete, committed and inserted row).",
    awaiting: Awaiting {
        issues: &[12659, 12662],
        cases: &[r#"corpus-pr3137:"Test Bulk Write By Row""#],
        since: "2026-12-31",
    },
}
