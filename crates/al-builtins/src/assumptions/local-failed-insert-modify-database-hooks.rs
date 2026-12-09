LocalFailedInsertModifyDatabaseHooks => {
    id: "local-failed-insert-modify-database-hooks",
    assumed: "One guarded Insert(false) returns false after an assigned FindSet or Next buffer moves to an existing key. A following statement-form Modify(false) saves the row with both global database hooks enabled and the buffer unchanged across both callbacks. An unfiltered forward primary-key scan has the measured Record write sequence and key relationships. The row counts (three for Insert-only FindSet and two for Modify-first) are facts of the probe fixture. No writes since the read, table locks, commit, rollback, company change, or test boundary intervene. Insert and Modify table triggers, table extensions' triggers and table-event subscribers are excluded. The Delete case also excludes all Delete hooks.",
    tests: "Corpus PR 2037 checks writes before the first FindSet row or one forward Next, after a Delete and Insert, after earlier writes of the source or target, and after one measured save. It checks row values and database callback counts, and has before-write, no-hook and single-hook controls. Callback reads are unmeasured. One hook alone, a used Modify result, RecordRef, TryFunction, callback buffer changes, table locks and a second Next are outside the write gate.",
    probe: "Corpus PR 2037, tests/al-language/record/crud/FailedInsertDatabaseHooks.al:116,140,172,204,254,289,320,353,384 and FailedInsertDatabaseHookControls.al:67,91,121,151.",
    awaiting: Awaiting {
        issues: &[10467, 8721],
        cases: &[r#"corpus-pr2037:"REC Failed Insert DB Hook""#, r#"corpus-pr2037:"REC Failed Insert Controls""#],
        since: "2026-12-07",
    },
}
