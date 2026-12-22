ModifyallSeveralPairs => {
    id: "modifyall-several-pairs",
    assumed: "`Record.ModifyAll` with 2 to 5 field and value pairs (runtime 30.0) makes one pass over the rows of the filters: each row gets every value and then one Modify. With RunTrigger true OnModify runs once per row; without it or with false it does not run. OnBeforeModifyEvent and OnAfterModifyEvent run once per row either way. A filter on a written field drops no row. A temporary record, a platform table, RecordRef.ModifyAll, a primary key, SystemId, AutoIncrement or audit field in a pair and a value its field cannot take are not run (al-vm records/modify_all.rs).",
    tests: "No Microsoft test. The reporter of al-runner issue 10437 measured the shapes S1 to S8 on real BC 30.0.59494.0 (comment of 2026-12-07).",
    probe: "Corpus PR PROBEPR: the reporter's shapes S1 to S8 for BC 30. No corpus CI leg runs BC 30 yet.",
    awaiting: Awaiting {
        issues: &[10437],
        cases: &[r#"corpus-prPROBEPR:"PROBECODEUNIT""#],
        since: "2026-12-22",
    },
}
