FailedInsertSystemIdTempAndWithId => {
    id: "failed-insert-system-id-temp-and-with-id",
    assumed: "A guarded Insert whose result is used, called on the Record variable (not through a RecordRef), that fails on an existing key leaves the variable's SystemId null for a temporary record that shares its table (Copy(x, true)) by Insert(), with and without a SystemId set before, and by Insert(false, true) with a SystemId set before, and for a database record by Insert(false, true) with a SystemId set before. The mark is taken where that null SystemId is read: a Record field or FieldRef.Value of the variable or of a := or Copy copy of it, and an Insert, Modify or Rename of such a variable, which writes the null SystemId into the table (a later read of that row through another variable is then already marked by the write). Every other shape keeps what the variable held (main).",
    tests: "No Microsoft test. Corpus PR 1313 (merged, not pinned yet): tests/al-language/record/crud/RecordPathsUnpinned.al:376-430 FailedGuardedInsert_SystemIdAfter (codeunit 76624 'REC RPU Probe'), green on the corpus CI.",
    probe: "Corpus PR 1313 (pinned by the next corpus bump). Not measured: Insert(true) and Insert(true, true) on a temporary record, a temporary record with a table of its own, a RecordRef.Insert, Insert(false, true) with a null SystemId (all keep main's answer).",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr1313:"REC RPU Probe"/FailedGuardedInsert_SystemIdAfter"#],
        since: "2026-12-04",
    },
}
