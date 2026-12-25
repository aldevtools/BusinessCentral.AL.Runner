StaleDeleteTriggersOneCommit => {
    id: "stale-delete-triggers-one-commit",
    assumed: "A statement-form Delete(true) or Delete(false) of a Record variable through a stale buffer whose version the buffer's own Insert, or its own Modify after that Insert, gave one Commit back, with the key, company and test of that write, in a transaction that has written and locked nothing: the OnBeforeDeleteEvent subscribers run, then (Delete(true)) the table's OnDelete trigger, then DB:RecordChanged; an error of the trigger comes before that; OnAfterDeleteEvent does not run. The table's database insert, modify and rename triggers are all off or all on: they raise nothing on a Delete. OnDatabaseDelete, where on, runs on Delete(true) and Delete(false), after the OnDelete trigger with the deleting variable's buffer, before the raise, and not after a trigger that raised. All four on has no measured cell yet (a judgement). Served only while the hooks do not Commit, roll back, lock, write this table, make a write the runtime does not note or change the buffer's version (`stale_delete_hooks_left_the_row`); a write of another table is served, rolled back by the error as an Insert is under asserterror (corpus \"LT CU Commit Tests\"/Commit_InOnInsertTrigger). The other facts: `stale_delete_one_commit` (al-vm records/stale_rule.rs).",
    tests: "No Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 2626 (open), tests/al-language/record/crud/StaleDeleteTriggers.al, codeunit \"SDL Stale Delete\": 16 tests, :221-:383, passed on real BC in the corpus CI; and tests/al-language/record/crud/StaleDeleteDatabaseTriggers.al, codeunit \"SDD Stale Delete\": the DbDelete_*, DbDeleteNobodyActs_* and DbOtherTriggersOnly_* tests passed there too.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2626:"SDL Stale Delete""#, r#"corpus-pr2626:"SDD Stale Delete""#],
        since: "2026-12-23",
    },
}
