DeleteAllWebhookIsEmpty => {
    id: "delete-all-webhook-is-empty",
    assumed: "A DeleteAll of a record sorted descending keeps its row order when the row code of a row makes one of the measured reads below, while no other descending DeleteAll runs (al-vm `records/delete_all_order.rs` `row_code_read_starts`). The row code is OnBeforeDeleteEvent, OnDelete, OnDatabaseDelete or OnAfterDeleteEvent. From OnDatabaseDelete only: `IsEmpty` of a Record API Webhook Subscription (2000000095) without filters, in the session's company, while that table is empty (Base App's own subscriber asks it for every deleted row where the server has API subscriptions enabled); and a `Get` by one Integer that finds its row, of a temporary Record Change Log Setup (Table) (403) (Base App's change log asks it once a codeunit turned the change log on). At all four places, in a `DeleteAll` of a Record variable set `Ascending(false)` on its primary key, without filters or MarkedOnly, not temporary, in the session's company (with `DeleteAll(false)` from OnDatabaseDelete only): a read of a database table of an app, of the normal type, through a record in the session's company that is not temporary, without SetAutoCalcFields or a load list, with the default ReadIsolation and security filtering. `CalcFields` of one `count` FlowField without conditions over another such table, on a record of the DeleteAll's table. Through a record in its default order, for the table of the DeleteAll a variable of the row code's own (not Rec or xRec of the row, nor the record of the DeleteAll): `IsEmpty` and `Count` of another table or of the table of the DeleteAll, with rows or empty; `FindSet` of either and the `Next` that directly follows it, or another such `Next`, on the same record; of another table also `IsEmpty` with a `SetRange` of one value on its one Integer primary key field (a row has it or none has), `Get` by the one Integer of that key (not by a RecordId), `FindFirst`, and `Count` of a RecordRef. A `Get`, a `FindFirst` and a `FindSet` of another table must find a row. Every other read of a stored row in the row code of a descending DeleteAll refuses, as main.",
    tests: "No Microsoft test. The probe's local run on major 28 (minor 5): the order is 3,2,1 with the webhook read and without it; its CI measured the other reads on 27, 28 and 29. The `Get` of table 403: codeunit 90667 \"DRO Probe\" passes on real BC in the corpus CI, which runs it after codeunit 75887, the one that turns the change log on (that BC makes this read there is read from Base App's source, not printed).",
    probe: "Corpus PR 2642: tests/al-language/datatypes/record/deleteall/DeleteAllRowCodeReads.al with the RowCodeReads_* of codeunit 90667 \"DRO Probe\" (the 11 reads at the four places), and tests/al-language-onprem/datatypes/record/deleteall/DeleteAllRowCodeWebhook.al RowCodeReads_WebhookIsEmpty_Order, d_descending (DeleteAll(true)) and d_false_descending (DeleteAll(false)). No probe measures the `Get` of table 403 alone; its pin is codeunit 90667 in BC's order.",
    awaiting: Awaiting {
        issues: &[10811],
        cases: &[
            r#"corpus-pr2642:"DRO Webhook Probe"/RowCodeReads_WebhookIsEmpty_Order"#,
            r#"corpus-pr2642:"DRO Probe"/RowCodeReads_OtherTableIsEmpty_Order"#,
            r#"corpus-pr2642:"DRO Probe"/RowCodeReads_OtherTableFilteredIsEmpty_Order"#,
            r#"corpus-pr2642:"DRO Probe"/RowCodeReads_OtherTableCount_Order"#,
            r#"corpus-pr2642:"DRO Probe"/RowCodeReads_OtherTableGet_Order"#,
            r#"corpus-pr2642:"DRO Probe"/RowCodeReads_OtherTableFindFirst_Order"#,
            r#"corpus-pr2642:"DRO Probe"/RowCodeReads_OtherTableFindSet_Order"#,
            r#"corpus-pr2642:"DRO Probe"/RowCodeReads_OtherTableRecordRefCount_Order"#,
            r#"corpus-pr2642:"DRO Probe"/RowCodeReads_FlowField_Order"#,
            r#"corpus-pr2642:"DRO Probe"/RowCodeReads_OwnTableIsEmpty_Order"#,
            r#"corpus-pr2642:"DRO Probe"/RowCodeReads_OwnTableCount_Order"#,
            r#"corpus-pr2642:"DRO Probe"/RowCodeReads_OwnTableFindSet_Order"#,
        ],
        since: "2026-12-23",
    },
}
