StaleDeleteTriggersOneCommit => {
    id: "stale-delete-triggers-one-commit",
    assumed: "Delete or Delete(false) through a stale buffer whose version is the variable's own Insert, or its own Modify after that Insert, one Commit back, in a transaction that has written and locked nothing: the OnBeforeDeleteEvent subscribers run, then (Delete(true)) the table's OnDelete trigger, then DB:RecordChanged; an error of the trigger comes before that; OnAfterDeleteEvent does not run. Served only as `stale_delete_one_commit` lists (al-vm records/stale_rule.rs).",
    tests: "No Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 2626 (open), tests/al-language/record/crud/StaleDeleteTriggers.al, codeunit \"SDL Stale Delete\": 16 tests, :221-:383, passed on real BC in the corpus CI.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2626:"SDL Stale Delete""#],
        since: "2026-12-23",
    },
}
