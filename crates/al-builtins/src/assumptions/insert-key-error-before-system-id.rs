InsertKeyErrorBeforeSystemId => {
    id: "insert-key-error-before-system-id",
    assumed: "An Insert of a database record whose SystemId a table trigger or an event subscriber put into the record (a Get, a copy or an assignment of another row, so the record holds the key of a stored row and the SystemId of a stored row) raises the primary key's error (`The record in table ... already exists. Identification fields and values: ...`, DB:RecordExists), not the SystemId's unique-index error (al-vm `records.rs` `check_system_id_unique` with `key_first`, called from the set-by-code branch of `records/op_inner.rs`: it answers nothing when the key exists, so the write raises the key's error). Served only when the key is that of a row the store write of a nested statement itself stored and the row at the key still has the row version of that write (al-vm `running_ops.rs` `Produced::Row`, the same host condition as above, no TryFunction running), not through the guarded form (`check_system_id_unique` without it), which keeps main's answer on a table trigger, a subscriber and a table without an extension (neighbor rows `Keep_Sys_*`). An `Insert(false, true)` (InsertWithSystemId) of a key and a SystemId that both exist keeps main's answer, the SystemId's error: no cell measures it (the order of the two errors there needs a probe, see the neighbor row `Plain_InsertWithKeyAndSystemIdExisting`).",
    tests: "No Microsoft test. Found by the var-transfer cells written for al-runner issue 6924.",
    probe: "Corpus PR 2401 (open; the var-transfer cells of corpus PR 2358, issue 6924); tests/al-language/objects/tableextension/general/XRecVarTransferTests.Codeunit.al, codeunit \"LT XRV Var Tests\": EI_R1V_ModOther, EI_R1V_RenOther, EI_R1V_InsOther_NoTrig (the extension's OnInsert hands Rec by var to a codeunit that fetches or writes another row into it, so the outer Insert goes on with a key and a SystemId that both exist); identical on the latest minor of majors 27, 28 and 29 on a local BC.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr2358:"LT XRV Var Tests""#],
        since: "2026-12-18",
    },
}
