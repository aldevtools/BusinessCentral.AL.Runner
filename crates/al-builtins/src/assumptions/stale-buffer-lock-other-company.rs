StaleBufferLockOtherCompany => {
    id: "stale-buffer-lock-other-company",
    assumed: "A buffer from a variable's own Insert, whose row another variable modified and committed since, is refused with DB:RecordChanged also when the open transaction holds a LockTable of the same table in another company: only a LockTable in the record's own company counts as contact with the table (al-vm records/stale_rule.rs, step 4 and `other_company_lock_cell`; state.rs `table_locked_in`). Served for a buffer one Commit old, in the session's company, where that lock is the first step of the transaction: a Modify(false) after nothing else, or after any of a Get of the row, an Insert(false) into another table and a LockTable of another table, all in the session's company; a Modify(true) of a table without OnModify triggers and a Delete(false) after nothing else. Every other read, write, lock (one through a RecordRef too), order or buffer with such a lock refuses, and so does a Delete(true).",
    tests: "No Microsoft test is known to need it. Found by reading while the locks of al-runner issue 10598 got their company: the runtime wrote the row.",
    probe: "Corpus PR 2293 (aldevtools/BusinessCentral.AL.Language.Tests#2293, open), tests/al-language/record/crud/FailedInsertTargetNotLastKeys.al, codeunit \"REC Stale Lock Company\": Q1 (nothing in between) and Q2 (LockTable in the other company) both raise DB:RecordChanged. Corpus PR 2313 (aldevtools/BusinessCentral.AL.Language.Tests#2313, open, measured in its run 49723358255 on 1fe69d36), tests/al-language/record/crud/StaleModifyLockOtherCompany.al, codeunit \"REC Stale Lock Company Beside\": beside that lock a Get of the row (Q3), an Insert into another table (Q4), a LockTable of another table (Q5) and all three (Q8) before a Modify(false), and the lock alone before a Modify(true) (Q6) and a Delete(false) (Q7), all raise DB:RecordChanged and keep the row. The same on every supported major. Still to measure: another read beside the lock (Find, Count, a Get that finds nothing), Delete(true), a Rename, a lock through a RecordRef, a locking ReadIsolation or a write of the table in the other company.",
    awaiting: Awaiting {
        issues: &[10598],
        cases: &[
            r#"corpus-pr2293:"REC Stale Lock Company""#,
            r#"corpus-pr2313:"REC Stale Lock Company Beside""#,
        ],
        since: "2026-12-15",
    },
}
