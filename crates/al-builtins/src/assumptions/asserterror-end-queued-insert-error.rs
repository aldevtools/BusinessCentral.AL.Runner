AssertErrorEndQueuedInsertError => {
    id: "asserterror-end-queued-insert-error",
    assumed: "An `asserterror` whose body is the one statement `Rec.Insert(true);` on a Record variable does not catch the duplicate-key error that this Insert left in the insert queue: the end of the body sends nothing, and the asserterror raises `An error was expected inside an ASSERTERROR statement.` (code AssertError). Nothing was deferred when the body started, and the Insert ran in the frame of the asserterror. The row has a taken primary key, with a free SystemId, or with the SystemId of a stored row that a table trigger put into the record (`insert-key-error-before-system-id`). The queued error stays in the queue; the error of the asserterror goes on as any error (in the cells a `Codeunit.Run` with a used result catches it and rolls back, and the database is unchanged). Any other body with a deferred Insert error at its end is refused (al-vm `records/insert_buffer.rs` `pending_at_assert_end`, `lone_insert`). The other keys of the table are not read: the cells' table has a unique secondary key whose value is free.",
    tests: "No Microsoft test. Al-runner issue 11188, found by a neighbor run.",
    probe: "Corpus PR 2478 (open): the cells A_S_Key, A_S_KeyId_Set and A_S_KeyId_GetMod (tests/neighbors/xrec-loadfields-review-r3 of al-runner PR 11106 holds the same sources), measured on a local BC on 28 series, minor 5: each answers `An error was expected inside an ASSERTERROR statement.`, the database unchanged.",
    awaiting: Awaiting {
        issues: &[11188],
        cases: &[r#"corpus-pr2478:"LT DKO Tests""#],
        since: "2026-12-23",
    },
}
