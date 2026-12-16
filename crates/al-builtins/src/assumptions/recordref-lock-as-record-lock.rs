RecordRefLockAsRecordLock => {
    id: "recordref-lock-as-record-lock",
    assumed: "For a write through a buffer from a variable's own write or from a Get in that write's transaction, whose row another variable modified and committed since, a RecordRef.LockTable in the open transaction counts as a Record.LockTable: of the buffer's table it lets the write pass, of other tables only it does not and the write raises DB:RecordChanged (al-vm records/stale_rule.rs, `open_tx_contact`). Beside a locking ReadIsolation and after a rollback such a lock stays refused.",
    tests: "No Microsoft test is known to need it. Found while the stale buffers of al-runner issue 10598 were measured: the runtime refused the write.",
    probe: "Corpus PR 2315 (aldevtools/BusinessCentral.AL.Language.Tests#2315, open, measured), tests/al-language/record/crud/StaleModifyRecordRefLock.al: the Modify(false) is written after a RecordRef.LockTable of the table (S5), also after an Insert into another table (S7). Corpus PR 2335 (aldevtools/BusinessCentral.AL.Language.Tests#2335, open, measured in its run 49855471450), tests/al-language/record/crud/StaleWriteRecordRefLock.al, codeunit \"REC RefLm Tests\": a Modify(true), a Delete(false) and, two Commits after the Insert, a Modify(false) pass; a lock of another table only raises; that lock and then one of this table pass. Each cell reads as the same steps with a Record lock, on every supported major. Taken from that rule and not measured: a Record lock and a RecordRef lock of two tables in one transaction, a buffer of an own Modify or of a Get in the write's transaction, a read or a write beside the lock other than that Insert, Delete(true), and a RecordRef from GetTable.",
    awaiting: Awaiting {
        issues: &[10598],
        cases: &[
            r#"corpus-pr2315:"REC RefLk Stale Tests""#,
            r#"corpus-pr2335:"REC RefLm Tests""#,
        ],
        since: "2026-12-16",
    },
}
