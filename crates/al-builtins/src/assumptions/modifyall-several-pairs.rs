ModifyallSeveralPairs => {
    id: "modifyall-several-pairs",
    assumed: "`Record.ModifyAll` with 2 to 5 field and value pairs (the runtime of the 30 series) makes one pass over the rows of the filters: each row gets every value and then one Modify. With RunTrigger true OnModify runs once per row; without it or with false it does not run. OnBeforeModifyEvent and OnAfterModifyEvent run once per row either way. A filter on a written field drops no row. A temporary record, a platform table, RecordRef.ModifyAll, a primary key, SystemId, AutoIncrement or audit field in a pair and a value its field cannot take are not run (al-vm records/modify_all.rs).",
    tests: "No Microsoft test. The reporter of al-runner issue 10437 measured the shapes S1 to S8 on a real service of the 30 series (comment of 2026-12-07).",
    probe: "Corpus PR 2498: the reporter's shapes S1 to S8 for the 30 series, and a temporary record, five pairs and a Boolean last value. No corpus CI leg runs that series yet.",
    awaiting: Awaiting {
        issues: &[10437],
        cases: &[r#"corpus-pr2498:"LT MA Pairs Tests""#],
        since: "2026-12-22",
    },
}
