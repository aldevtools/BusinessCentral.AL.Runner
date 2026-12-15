TempRowVersionInWriteEvents => {
    id: "temp-row-version-in-write-events",
    assumed: "Rec.SystemRowVersion read by an OnAfterInsertEvent, OnAfterModifyEvent or OnAfterRenameEvent subscriber of a TEMPORARY record of a table without an SQLTimestamp field is what the buffer held before the write: 0 for a new row, the database row's version for a row filled by TransferFields from one, as the caller reads it after the write (pinned: tests/al-language/record/temporary/TempRowVersionCopies.al:23-44, `temp_never_stamps` in al-vm `records/stale.rs`); the write stamps no version into the record the subscriber receives. Table triggers (OnInsert, OnModify) of a temporary record read the same, and ModifyAll on a temporary table gives each row 0 and the changed field when the rows are read back. A persistent record reads 0 in OnInsert and above 0 in the After event. The call marks this entry when it raises one of the three After events for a temporary record of such a table that has a subscriber; whether the subscriber reads the version is not tracked. A table extension trigger on that table is not measured and is marked the same.",
    tests: "No Microsoft test. al-runner PR 10804, review round 5 (HIGH 4).",
    probe: "Corpus PR 2271, session-system/TempRowVersionEvents.al (codeunit 79195 \"PB Version Tests\"; measured on a local BC 27.5, 28.5 and 29.0 with the corpus app, 2026-12-15, the same on all three): persistent control (OnInsert 0, OnAfterInsert above 0, caller above 0), fresh temporary row (Insert(true), Insert(false), Insert(), Modify(true): trigger, subscriber and caller 0), transferred temporary row (trigger, subscriber and caller keep the database row's version), ModifyAll(Name, 'm', true) on two temporary rows (trigger and subscriber 0 per row, reloaded rows hold the changed name and version 0), a temporary row of a table with an SQLTimestamp field (subscriber 0, caller 0, field 0).",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2271:"PB Version Tests""#],
        since: "2026-12-15",
    },
}
