InsertQueueSentAtWrite => {
    id: "insert-queue-sent-at-write",
    assumed: "The write of a `Modify`, `Delete` or `Rename` on a database record sends the insert queue of its table: a duplicate-key Insert error that a statement of the operation's own triggers or subscribers left pending is raised after the table extensions' OnModify, OnDelete or OnRename and the OnDatabase trigger, before the row is written and before any OnAfter trigger or event (al-vm `records/insert_buffer.rs` `send_queue_at_write`, called from the three writes in `records/op_inner.rs` and `records.rs` `delete_row`). The row is not written. Only for an operation that is a single statement of `OpFacts::statement` (the outer statement of the cells) whose nested statement a trigger of a table extended by a table extension ran (al-vm `write_call_xrec.rs` `extended_table_trigger_at`): the table's own trigger of a table without such an extension, an event subscriber, `Modify(false)`, `Insert(false)`, `ModifyAll` and `DeleteAll` as the outer statement keep main's answer (neighbor rows `Plain_TableTrigger_*`, `Keep_Sys_*`, `Keep_Nested_*`). Main sends the queue at the statement's entry too.",
    tests: "No Microsoft test. Found by the var-transfer cells written for al-runner issue 6924.",
    probe: "Corpus PR 2358 (open, issue 6924), the var-transfer cells at 9b5829dff; tests/al-language/objects/tableextension/general/XRecVarTransferTests.Codeunit.al, codeunit \"LT XRV Var Tests\": EM_L1V_InsSame, EM_L1B_InsSame, EM_R1B_InsSame, EM_R1V_InsSame, ED_L1V_InsSame, ED_L1B_InsSame, ED_R1B_InsSame, ER_L1V_InsSame, ER_L1B_InsSame (an `Insert(true)` of the row that exists, from a codeunit the extension's OnModify, OnDelete or OnRename calls: 18 log lines, the last is the end of that trigger, then DB:RecordExists); identical on the latest minor of majors 27, 28 and 29 on a local BC.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr2358:"LT XRV Var Tests""#],
        since: "2026-12-18",
    },
}
