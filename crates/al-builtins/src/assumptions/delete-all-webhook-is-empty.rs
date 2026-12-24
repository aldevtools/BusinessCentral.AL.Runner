DeleteAllWebhookIsEmpty => {
    id: "delete-all-webhook-is-empty",
    assumed: "A DeleteAll of a record sorted descending keeps its row order when an OnDatabaseDelete subscriber of the row asks IsEmpty of a Record API Webhook Subscription (2000000095) without filters, in the session's company, while that table is empty and no other descending DeleteAll runs (al-vm `records/delete_all_order.rs` `webhook_is_empty_in_database_delete`). Base App's own subscriber (codeunit 49, then API Webhook Notification Mgt.) asks it for every deleted row where the server has API subscriptions enabled. Every other read of a stored row in the row code of a descending DeleteAll refuses, as main: that table with a filter, with a row in it, by Count or Find or through a RecordRef, from another place of the row code, and every other table.",
    tests: "No Microsoft test. The probe's local run on major 28 (minor 5): the order is 3,2,1 with the read and without it.",
    probe: "Corpus PR 2642, tests/al-language-onprem/datatypes/record/deleteall/DeleteAllRowCodeWebhook.al: RowCodeReads_WebhookIsEmpty_Order, d_descending (DeleteAll(true)) and d_false_descending (DeleteAll(false)). The same file and RowCodeReads_* of the DRO Probe measure the other reads and places; they refuse until they are served.",
    awaiting: Awaiting {
        issues: &[10811],
        cases: &[r#"corpus-pr2642:"DRO Webhook Probe"/RowCodeReads_WebhookIsEmpty_Order"#],
        since: "2026-12-23",
    },
}
