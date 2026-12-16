StaleBufferLockOtherCompany => {
    id: "stale-buffer-lock-other-company",
    assumed: "A buffer from a variable's own write or from a Get in that write's transaction, whose row another variable modified and committed since, is refused with DB:RecordChanged also when the open transaction holds a LockTable of the same table in another company: only a LockTable in the record's own company counts as contact with the table (al-vm records/stale_rule.rs step 4; state.rs `table_locked_in`). The number of Commits, the steps before and after that lock, whether it runs through a RecordRef, and the write (Modify or Delete, with or without triggers) do not matter. Refused without a cell: a buffer of another company, and beside that lock a LockTable of another table through a RecordRef.",
    tests: "No Microsoft test is known to need it. Found by reading while the locks of al-runner issue 10598 got their company: the runtime wrote the row.",
    probe: "Corpus PR 2293 (aldevtools/BusinessCentral.AL.Language.Tests#2293, open), tests/al-language/record/crud/FailedInsertTargetNotLastKeys.al, codeunit \"REC Stale Lock Company\": Q1 (nothing in between) and Q2 (LockTable in the other company) both raise DB:RecordChanged. Corpus PR 2313 (aldevtools/BusinessCentral.AL.Language.Tests#2313, open, measured in its run 49723358255 on 1fe69d36), tests/al-language/record/crud/StaleModifyLockOtherCompany.al, codeunit \"REC Stale Lock Company Beside\": beside that lock a Get of the row (Q3), an Insert into another table (Q4), a LockTable of another table (Q5) and all three (Q8) before a Modify(false), and the lock alone before a Modify(true) (Q6) and a Delete(false) (Q7), all raise DB:RecordChanged and keep the row. The same on every supported major. Corpus PR 2325 (aldevtools/BusinessCentral.AL.Language.Tests#2325, open), tests/al-language/record/crud/FailedInsertEdgeShapes.al, codeunit \"REC FailEd Stale Lock Tests\": with that lock all raise DB:RecordChanged two and three Commits after the Insert (K1 to K3); beside a FindSet, FindFirst, Count, IsEmpty, a Get of no row, of another row or of another table (R1 to R7); before a Modify(true), Delete(false) or Delete(true) after such steps (W1 to W10); with a read, a write or a lock of another table before it (O1 to O4); through a RecordRef (F1 to F3); beside an Insert into the table there (X3); and with a buffer from an own Modify or a Get (M3, M4, G3, G4). A write of another row or a LockTable in the own company beside it writes (O5 to O8). Still to measure: the two refused shapes, a Rename, and a locking ReadIsolation beside the lock.",
    awaiting: Awaiting {
        issues: &[10598],
        cases: &[
            r#"corpus-pr2293:"REC Stale Lock Company""#,
            r#"corpus-pr2313:"REC Stale Lock Company Beside""#,
            r#"corpus-pr2325:"REC FailEd Stale Lock Tests""#,
        ],
        since: "2026-12-15",
    },
}
