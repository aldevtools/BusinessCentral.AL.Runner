StaleBufferLockOtherCompany => {
    id: "stale-buffer-lock-other-company",
    assumed: "A buffer from a variable's own write, whose row another variable modified and committed since, is refused with DB:RecordChanged also when the open transaction holds a LockTable of the same table in another company: only a LockTable in the record's own company counts as contact with the table (al-vm records/stale_rule.rs, step 4; state.rs `table_locked_in`). Served for a Modify(false) in a transaction that did nothing else. Beside a database read, a write of another table or a LockTable of another table, and for a Modify(true) or a Delete, it refuses.",
    tests: "No Microsoft test is known to need it. Found by reading while the locks of al-runner issue 10598 got their company: the runtime wrote the row.",
    probe: "Corpus PR 2293 (aldevtools/BusinessCentral.AL.Language.Tests#2293, open), tests/al-language/record/crud/FailedInsertTargetNotLastKeys.al, codeunit \"REC Stale Lock Company\": Q1 (nothing in between) and Q2 (LockTable in the other company) both raise DB:RecordChanged, the same on every supported major. Still to measure: a Get of the row under such a lock, a write of another table beside it, Modify(true) and Delete.",
    awaiting: Awaiting {
        issues: &[10598],
        cases: &[r#"corpus-pr2293:"REC Stale Lock Company""#],
        since: "2026-12-15",
    },
}
