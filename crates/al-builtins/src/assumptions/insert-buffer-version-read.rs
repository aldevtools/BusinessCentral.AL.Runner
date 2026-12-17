InsertBufferVersionRead => {
    id: "insert-buffer-version-read",
    assumed: "A read of SystemRowVersion through a Record field of the very Record variable that ran a plain Insert into a table of the open transaction sends the table's waiting Inserted rows: the rows keep the row versions their Inserts handed out when none of them is at or below a row version sent before (`first > committed.max(sent)`), `Database.LastUsedRowVersion` then equals the last of them, and the buffer shows the version of the last row of the batch, also on a re-read (al-vm records/restamped.rs `send_on_version_read`, `RowVersionTx::insert_buffers`). Every other shape keeps main's answer: a buffer that is a copy, a Copy, a by-value parameter or a FieldRef, a waiting row at or below a row version sent before it (BC gives it a new, higher one), a row of another table that still waits with a lower row version (the Insert(false) prelude of the `Notrig` cells), more than 6 batch rows of a narrow table or 5 of a wide one, journal tables with table extensions, a second company.",
    tests: "al-runner issue 10600. Corpus PR 2152 (aldevtools/BusinessCentral.AL.Language.Tests, open), session-system/row-version-writes/RowVersionJournalBatch.al, measured on the latest minor of majors 27, 28 and 29 on a local BC with the same relations: `Steps.Run` with `BeforeRead` reads `Before := Batch.SystemRowVersion` right after `Batch.Insert`, and the read of the own record without it, with none, one or more batch rows ahead.",
    probe: "session-system/row-version-writes/RowVersionJournalBatch.al of corpus PR 2152, not yet merged or pinned. Only relations are measured, never a number.",
    awaiting: Awaiting {
        issues: &[10600],
        cases: &[r#"corpus-pr2152:"RVJ Narrow Tests""#],
        since: "2026-12-17",
    },
}
