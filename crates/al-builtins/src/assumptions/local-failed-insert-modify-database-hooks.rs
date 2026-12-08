LocalFailedInsertModifyDatabaseHooks => {
    id: "local-failed-insert-modify-database-hooks",
    assumed: "After a same-table Insert, a buffer assigned from the first forward Next() after FindSet() can move to another key and run statement-form Modify(false) after one duplicate Insert(false). Both database hooks are enabled, the Modify callback preserves the buffer, and no write or transaction end intervenes.",
    tests: "The neutral failed-insert probe checks the saved row and database modify callback and contrasts a FindSet before the table write. Native BC 27.5, 28.5 and 29.0.",
    probe: "Pin the copied FindSet buffer and the database callback boundary for Modify after a duplicate Insert.",
    awaiting: Awaiting {
        issues: &[10467, 8721],
        cases: &[r#"corpus-pr2037:"REC Failed Insert DB Hook""#],
        since: "2026-12-02",
    },
}
