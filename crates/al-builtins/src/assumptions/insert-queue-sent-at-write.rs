InsertQueueSentAtWrite => {
    id: "insert-queue-sent-at-write",
    assumed: "The write of a `Modify`, `Delete` or `Rename` on a database record sends the insert queue of its table: a duplicate-key Insert error that a statement of the operation's own triggers or subscribers left pending is raised after the table extensions' OnModify, OnDelete or OnRename and the OnDatabase trigger, before the row is written and before any OnAfter trigger or event (al-vm `records/insert_buffer.rs` `send_queue_at_write`, called from the three writes in `records/op_inner.rs` and `records.rs` `delete_row`). The row is not written. No cell measures a plain statement without an extension trigger of the table; the rule changes nothing there, because the queue is sent at the statement's entry too and nothing runs between the entry and the write.",
    tests: "No Microsoft test. Found by the var-transfer cells written for al-runner issue 6924.",
    probe: "No open probe PR: the var-transfer cells (corpus PR 2358 will carry them) are local corpus commit 9b5829dff of branch p1218-xrec-var-transfer, not pushed; tests/al-language/objects/tableextension/general/XRecVarTransferTests.Codeunit.al, codeunit \"LT XRV Var Tests\": EM_L1V_InsSame, EM_L1B_InsSame, EM_R1B_InsSame, EM_R1V_InsSame, ED_L1V_InsSame, ED_L1B_InsSame, ED_R1B_InsSame, ER_L1V_InsSame, ER_L1B_InsSame (an `Insert(true)` of the row that exists, from a codeunit the extension's OnModify, OnDelete or OnRename calls: 18 log lines, the last is the end of that trigger, then DB:RecordExists); identical on the latest minor of majors 27, 28 and 29 on a local BC.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr2358:"LT XRV Var Tests""#],
        since: "2026-12-18",
    },
}
