FailedInsertTargetBatched => {
    id: "failed-insert-target-batched",
    assumed: "A Modify after a guarded Insert that failed on an existing key, through a buffer whose row version is above 0 and below the stored row's, follows two rules before the one of `failed-insert-after-table-write`. 1: when the transaction holds a LockTable of the table in the session's company at the Modify, it is written; by any Record variable, any number of times, before or after the Inserts, the read or the failed Insert; a Commit ends the lock. 2: otherwise, when BC sent the stored row in one insert batch with a row of the table inserted after it and nothing modified the row since, it raises DB:RecordChanged with the text `Sorry, we just updated this page. Reopen it, and try again.` (al-vm records/followed_target.rs; which rows those are: records/insert_buffer.rs `FollowedBatch`). A locking ReadIsolation and FindSet(true) are no LockTable. Rule 1 rests on this entry only where rule 2 would raise without the lock. Not asked, because no cell shows that it matters: the number of rows, of Commits, of LockTables and of writes; Insert() or Insert(true); what sent the batch; a write of another row or another table before the failed Insert; Get or any Find method, SetLoadFields, and the filter of the read; `:=` into another variable or the key moved in the buffer that read the row; TransferFields of the source row, before or after the failure, or none; a Modify whose result is used; the layout of the primary key, a second key, triggers of the table that write nothing. Two more answers rest on the same cells, for a target that was the last row of its batch: a Modify(true) after a failed Insert through a Find buffer of a committed source row, with no write and no Commit between the read and the failed Insert, raises the long text when the transaction did not write or lock the table before the read (I2) and is written when it did (I5, L2). What refuses is the list `Unserved` in records/followed_target.rs, each with its reason: a batch that BC may not have sent so, a target that may have changed since, another buffer or failure than that of the cells, a LockTable through a RecordRef, of another table or in another company without one that rule 1 accepts, and a table with a subscriber, a table extension trigger or a global trigger.",
    tests: "al-runner issue 10598 (the reporter's four cells: two target rows inserted after one or two source rows raise). Corpus PR 2275 (aldevtools/BusinessCentral.AL.Language.Tests#2275, open), tests/al-language/record/crud/FailedInsertTargetNotLast.al, 72 cells; corpus PR 2285 (aldevtools/BusinessCentral.AL.Language.Tests#2285, open), FailedInsertTargetNotLastLock.al, 7 cells; corpus PR 2293 (aldevtools/BusinessCentral.AL.Language.Tests#2293, open), FailedInsertTargetNotLastShapes.al and FailedInsertTargetNotLastKeys.al. The same on every supported major. Raised: A3, A4, B1-B3, B6, B7, C2, D4-D8, D11-D13, E1-E3, F3, G1, G3, H2, I1, I3, I6, I7, K2, K3, L1, L3-L6, M5-M7, M12, M15, M17, N3, P1-P4, R1-R4, U1, U2, U4, U5, V1-V3, X1, X2, Y2, Y4-Y7, Z1, Z2. Written under a LockTable: M4, M10, M11, M13, M14, M16, M18-M20, W1-W3. Written: I5, L2. Raised with the long text: I2. The other cells are written by `failed-insert-after-table-write` (the target is the last row of its batch, or was modified since), by main's own check (D3, F1, F2, H1: the buffer is not older) or as a never-read buffer (O1-O4), or refuse as before (U3, Y1: the target is the last row, with the result of the Modify used or with table triggers).",
    probe: "The four files named above (corpus PRs 2275, 2285 and 2293, all open), not yet pinned. Still to measure: every entry of `Unserved`.",
    awaiting: Awaiting {
        issues: &[10598],
        cases: &[
            r#"corpus-pr2275:"REC FailIns A3""#,
            r#"corpus-pr2275:"REC FailIns I2""#,
            r#"corpus-pr2275:"REC FailIns M12""#,
            r#"corpus-pr2285:"REC FailIns M14""#,
            r#"corpus-pr2285:"REC FailIns M15""#,
            r#"corpus-pr2285:"REC FailIns M20""#,
            r#"corpus-pr2293:"REC FailIns R4""#,
            r#"corpus-pr2293:"REC FailIns V1""#,
            r#"corpus-pr2293:"REC FailIns W1""#,
            r#"corpus-pr2293:"REC FailIns X1""#,
            r#"corpus-pr2293:"REC FailIns Z1""#,
        ],
        since: "2026-12-14",
    },
}
