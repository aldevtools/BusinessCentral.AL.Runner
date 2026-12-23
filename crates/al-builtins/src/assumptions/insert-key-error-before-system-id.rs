InsertKeyErrorBeforeSystemId => {
    id: "insert-key-error-before-system-id",
    assumed: "An Insert whose SystemId another row of the table holds reports the primary key, not the SystemId, when a row with its primary key exists too: the statement form raises `The record in table ... already exists. Identification fields and values: ...` (DB:RecordExists) and the guarded form answers false. A temporary record has no unique index on the SystemId: only its primary key is checked, so a free key is inserted. Both for `Insert(false|true, true)` and for a SystemId a table trigger or an event subscriber put into the record, whatever wrote the stored row (al-vm `records/system_id_unique.rs` `check_system_id_unique`: it answers nothing when the record is temporary or a row is at the key, so the write decides). The guarded form of a database Insert whose SystemId a trigger or subscriber set answers false before this entry is reached and leaves the platform's SystemId in the variable (`records/op_inner.rs`, not measured by this entry).",
    tests: "No Microsoft test. Found by the var-transfer cells written for al-runner issue 6924.",
    probe: "Corpus PR 2478 (open): tests/al-language/record/system-fields/InsertDupKeyOrderTests.al, codeunit \"LT DKO Tests\" (sites: table OnInsert, table extension OnInsert, OnBeforeInsertEvent subscriber and a plain Insert; writers; states), measured on a local BC on 28 series, minor 5; corpus PR 2401 (open), codeunit \"LT XRV Var Tests\": EI_R1V_ModOther, EI_R1V_RenOther, EI_R1V_InsOther_NoTrig, identical on the latest minor of three majors on a local BC.",
    awaiting: Awaiting {
        issues: &[6924, 10948],
        cases: &[r#"corpus-pr2478:"LT DKO Tests""#],
        since: "2026-12-23",
    },
}
