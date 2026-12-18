InsertKeyErrorBeforeSystemId => {
    id: "insert-key-error-before-system-id",
    assumed: "An Insert of a database record whose primary key a stored row holds and whose SystemId a stored row holds raises the primary key's error (`The record in table ... already exists. Identification fields and values: ...`, DB:RecordExists), not the SystemId's unique-index error (al-vm `records.rs` `check_system_id_unique` answers nothing when the key exists, so the write raises the key's error).",
    tests: "No Microsoft test. Found by the var-transfer cells written for al-runner issue 6924.",
    probe: "Corpus PR 2358 (open; the var-transfer cells are local commit 9b5829dff of branch p1218-xrec-var-transfer, not pushed yet), tests/al-language/objects/tableextension/general/XRecVarTransferTests.Codeunit.al, codeunit \"LT XRV Var Tests\": EI_R1V_ModOther, EI_R1V_RenOther, EI_R1V_InsOther_NoTrig (the extension's OnInsert hands Rec by var to a codeunit that fetches or writes another row into it, so the outer Insert goes on with a key and a SystemId that both exist); identical on BC 27.5, 28.5 and 29.0 on a local BC.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr2358:"LT XRV Var Tests""#],
        since: "2026-12-18",
    },
}
