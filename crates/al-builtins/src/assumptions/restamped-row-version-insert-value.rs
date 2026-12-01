RestampedRowVersionInsertValue => {
    id: "restamped-row-version-insert-value",
    assumed: "A read of SystemRowVersion or an SQLTimestamp field, through a Record field or a FieldRef, of the very Record variable that ran an Insert, while that row is the only inserted row nothing sent yet in the open transaction and the buffer still holds its provisional value, sends that row first (al-vm records/row_version_send.rs `read_provisional`): it gets the next row version, and the read and every later read give that value. Every other read of a provisional value (a copy of the buffer, two or more unsent inserted rows) keeps main's numbering for the rest of the transaction, and is refused with main's reason when an unsent row is at or below a row version sent before it (`kept_ahead`).",
    tests: "al-runner issue 8993. Corpus PR 1613 (aldevtools/BusinessCentral.AL.Language.Tests, merged, not pinned), session-system/row-version-writes/RowVersionReReadShapes.al, measured on three BC majors with the same result: `Run` reads `Before := Row.SystemRowVersion` right after `Row.Insert`, then send `other` (Other.Insert, Other.Modify), `othercommit` or `same`, then one re-read (`get`, `findfirst`, `findset`, `findminus`, `next`, `recref`, `getrecref`, `assign`, `copy`): `before/0` greater, `read/0` greater, `read/before` same.",
    probe: "session-system/row-version-writes/RowVersionReReadShapes.al of corpus PR 1613, merged on corpus master, not yet pinned. Only relations are measured, never a number. Still to measure: a read of a provisional value while two or more inserted rows are unsent, a read through a copy of the Insert buffer.",
    awaiting: Awaiting {
        issues: &[8993],
        cases: &[r#"corpus-pr1613:"RVR ReRead Shapes""#],
        since: "2026-11-26",
    },
}
