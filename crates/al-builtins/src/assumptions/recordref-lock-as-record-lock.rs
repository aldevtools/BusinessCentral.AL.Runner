RecordRefLockAsRecordLock => {
    id: "recordref-lock-as-record-lock",
    assumed: "For a write through a buffer from a variable's own write or from a Get in that write's transaction, whose row another variable modified and committed since, a RecordRef.LockTable in the open transaction counts as a Record.LockTable: of the buffer's table it lets the write pass, of other tables only it does not and the write raises DB:RecordChanged (al-vm records/stale_rule.rs, `open_tx_contact`). Beside a locking ReadIsolation and after a rollback such a lock stays refused.",
    tests: "No Microsoft test is known to need it. Found while the stale buffers of al-runner issue 10598 were measured: the runtime refused the write.",
    probe: "Corpus PR 2335 (aldevtools/BusinessCentral.AL.Language.Tests#2335, open, measured in its run 49871579274), tests/al-language/record/crud/StaleWriteRecordRefLock.al, codeunit \"REC RefLm Tests\": every cell with a RecordRef lock reads as the same steps with a Record lock, on every supported major. Modify(false), Modify(true), Delete(false) and Delete(true); one and two Commits after the Insert; a RecordRef from Open and from GetTable; a buffer of an Insert, of an own Modify and of a Get before the row was committed; a Get and a FindFirst of the row after the lock; a lock of another table alone (raises), with a Get of the row after it (raises) and before or after the lock of this table, each of the two through a Record or a RecordRef (written). Corpus PR 2315 (aldevtools/BusinessCentral.AL.Language.Tests#2315, open, measured), tests/al-language/record/crud/StaleModifyRecordRefLock.al: the lock alone (S5) and after an Insert into another table (S7). Not measured with a RecordRef lock: another read or write beside it, a table with triggers, and a buffer of another company.",
    awaiting: Awaiting {
        issues: &[10598],
        cases: &[
            r#"corpus-pr2315:"REC RefLk Stale Tests""#,
            r#"corpus-pr2335:"REC RefLm Tests""#,
        ],
        since: "2026-12-16",
    },
}
