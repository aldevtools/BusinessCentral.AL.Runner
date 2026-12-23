ModifyallSeveralPairs => {
    id: "modifyall-several-pairs",
    assumed: "`Record.ModifyAll` with 2 to 5 field and value pairs (the runtime of the 30 series) makes one pass over the rows of the filters: each row gets every value and then one Modify. With RunTrigger true OnModify runs once per row; without it or with false it does not run. OnBeforeModifyEvent and OnAfterModifyEvent run once per row either way. A filter on a written field drops no row. Served: written fields that are normal Text, Integer, Decimal or Option fields the table itself declares, outside the primary key and not AutoIncrement; a table of TableType Normal whose table extensions declare no trigger, not temporary, not a platform table; at least one row, no MarkedOnly, no global Modify trigger; a row that holds every value already only where no trigger or event runs per row; no table of the calling dependency app where one does. Everything else is not run (al-sema lower/tables.rs several_pairs_field, al-vm records/modify_all.rs). The compiler rejects a field named twice (AL0937) and a variable, constant or expression where a field is named (AL0166).",
    tests: "No Microsoft test. The reporter of al-runner issue 10437 measured the shapes S1 to S8 on a real service of the 30 series (comment of 2026-12-07); the reporter's repro adds an Option field and rows that already hold the values.",
    probe: "Corpus PR 2498: the reporter's shapes S1 to S8 for the 30 series, and must-not-compile cases 4020 (AL0937), 4021 and 4022 (AL0166). Its cells for a temporary record and a Boolean field are not served. No corpus CI leg runs that series yet.",
    awaiting: Awaiting {
        issues: &[10437],
        cases: &[r#"corpus-pr2498:"LT MA Pairs Tests""#],
        since: "2026-12-22",
    },
}
