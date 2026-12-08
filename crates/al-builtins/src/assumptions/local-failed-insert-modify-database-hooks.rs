LocalFailedInsertModifyDatabaseHooks => {
    id: "local-failed-insert-modify-database-hooks",
    assumed: "An assigned FindSet or Next buffer can move to another key and run statement-form Modify(false) after one duplicate Insert(false), with both database hooks enabled and an unchanged buffer through the callback. The scan starts after a same-table Insert, or an Insert and Modify. The latter covers the FindSet row and a forward Next after one measured save from the previous source row. The transaction stays open and no write intervenes between the read and the duplicate Insert and Modify.",
    tests: "Corpus PR 2037 checks the first FindSet row, Next with no intervening write, and Next after a measured save, including stored values and the Modify callback count. Reading before a table write raises DB:RecordChanged. All four passed on native BC 27.5, 28.5 and 29.0.",
    probe: "Pin the copied FindSet buffer and the database callback boundary for Modify after a duplicate Insert.",
    awaiting: Awaiting {
        issues: &[10467, 8721],
        cases: &[r#"corpus-pr2037:"REC Failed Insert DB Hook""#],
        since: "2026-12-02",
    },
}
