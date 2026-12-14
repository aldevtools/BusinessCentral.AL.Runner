FailedInsertSystemIdTempAndWithId => {
    id: "failed-insert-system-id-temp-and-with-id",
    assumed: "A guarded Insert whose result is used, called on the Record variable (not through a RecordRef), that fails on an existing key leaves the variable's SystemId null for a temporary record that got its table as the target of Record.Copy(x, true), while that Copy's source still holds the table and no other record state, RecordRef or page holds it, by Insert(), with and without a SystemId set before, and by Insert(false, true) with a SystemId set before, and for a database record by Insert(false, true) with a SystemId set before. The mark is taken where that null SystemId is read: a Record field or FieldRef.Value of the variable or of a := or Copy copy of it, and an Insert, Modify or Rename of such a variable. Insert and Rename write the null SystemId into the table (a later read of that row through another variable is then already marked by the write); Modify keeps the stored row's SystemId, and the mark is taken there too. Every other shape keeps what the variable held (main).",
    tests: "No Microsoft test. Corpus PR 1313 (merged, not pinned yet): tests/al-language/record/crud/RecordPathsUnpinned.al:376-430 FailedGuardedInsert_SystemIdAfter (codeunit 76624 'REC RPU Probe'), green on the corpus CI.",
    probe: "Corpus PR 1313 (pinned by the next corpus bump). Not measured: a table also held by a RecordRef (GetTable, or RecordRef.Copy(x, true) and SetTable), by a page over a temporary source or by a second Copy, a failed Insert of the Copy's source (all keep main's answer; probe matrix in al-runner issue 10301), Insert(true) and Insert(true, true) on a temporary record, a temporary record with a table of its own, a RecordRef.Insert, Insert(false, true) with a null SystemId (all keep main's answer).",
    awaiting: Awaiting {
        issues: &[10301],
        cases: &[r#"corpus-pr1313:"REC RPU Probe"/FailedGuardedInsert_SystemIdAfter"#],
        since: "2026-12-04",
    },
}
