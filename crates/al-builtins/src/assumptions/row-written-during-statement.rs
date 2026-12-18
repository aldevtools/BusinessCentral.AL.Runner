RowWrittenDuringStatement => {
    id: "row-written-during-statement",
    assumed: "A `Modify` or `Delete` on a database record whose row another record variable wrote after the statement began (a statement of the operation's own triggers or subscribers changed the row's version, and the statement's record does not hold the new version) raises DB:RecordChanged after the table extensions' OnModify or OnDelete and the OnDatabase trigger, before the row is written and before any OnAfter trigger or event; the row keeps what the other statement wrote (al-vm `records/stale.rs` `raise_if_written_since`, called from the Modify write in `records/op_inner.rs` and from `records.rs` `delete_row`). Only while the record still holds the key the statement began on; a record whose key a trigger changed, a `Rename` and a temporary record keep main's answer.",
    tests: "No Microsoft test. Found by the var-transfer cells written for al-runner issue 6924.",
    probe: "Corpus PR 2358 (open; the var-transfer cells are local commit 9b5829dff of branch p1218-xrec-var-transfer, not pushed yet), tests/al-language/objects/tableextension/general/XRecVarTransferTests.Codeunit.al, codeunit \"LT XRV Var Tests\": TM_L1V_ModSame, TM_L1B_ModSame, TM_R1B_ModSame, EBM_L1V_ModSame, EBM_L1B_ModSame, EBM_R1B_ModSame, EM_L1V_ModSame, EM_L1B_ModSame, EM_L2V_ModSame, EM_L2B_ModSame, EM_R1B_ModSame, EM_R2B_ModSame, ED_L1V_ModSame, ED_L1B_ModSame, ED_R1B_ModSame (a `Modify(true)` of the outer statement's row through a local record or a by-value copy of Rec: 18 log lines, then DB:RecordChanged) against EM_R1V_ModSame (through Rec by var: no error); identical on BC 27.5, 28.5 and 29.0 on a local BC.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr2358:"LT XRV Var Tests""#],
        since: "2026-12-18",
    },
}
