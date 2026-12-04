FailedInsertSystemIdTempAndWithId => {
    id: "failed-insert-system-id-temp-and-with-id",
    assumed: "A guarded Insert whose result is used and that fails on an existing key leaves the variable's SystemId null also for a temporary record (Insert(), with and without a SystemId assigned before) and for Insert(false, true) on a temporary and a database record (the probe assigns a SystemId first; a null one stays null either way). Insert(true, true) keeps what the variable held (main).",
    tests: "No Microsoft test. Corpus PR 1313 (merged, not pinned yet): tests/al-language/record/crud/RecordPathsUnpinned.al:376-430 FailedGuardedInsert_SystemIdAfter (codeunit 76624 'REC RPU Probe'), green on the corpus CI.",
    probe: "Corpus PR 1313 (pinned by the next corpus bump). Not measured: Insert(true, true) (keeps main's answer).",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr1313:"REC RPU Probe"/FailedGuardedInsert_SystemIdAfter"#],
        since: "2026-12-04",
    },
}
