DeleteAllChangeLogSetupGet => {
    id: "delete-all-change-log-setup-get",
    assumed: "A DeleteAll of a record sorted descending keeps its row order when an OnDatabaseDelete subscriber makes a `Get` by one Integer that finds its row, on a temporary Record Change Log Setup (Table) (403), while no other descending DeleteAll runs (al-vm `records/delete_all_order.rs` `change_log_setup_get`). Base App's change log makes this read once a codeunit turned the change log on. The DeleteAll, with `RunTrigger` true or false, is one of a Record variable or a RecordRef whose order `delete-all-row-code-scan-order` covers: `Ascending(false)` on the primary key or on a secondary key, or `SetAscending(Field, false)` of the one field of a secondary key. It is served without filters, with filters in filter group 0 (on the primary key or on another field), and with MarkedOnly. The record of the DeleteAll is not temporary, is in the session's company, and has no SetAutoCalcFields, no load list and the default ReadIsolation and security filtering. The record that reads is temporary, without filters, in the session's company, in its default order, without SetAutoCalcFields or a load list, with the default ReadIsolation and security filtering. The row code of OnBeforeDeleteEvent, OnDelete and OnAfterDeleteEvent, and a `Get` that finds no row, refuse, as main.",
    tests: "No Microsoft test. The probe's local run on major 28 (minor 5), each form with DeleteAll(true) and with DeleteAll(false): the Get gives true for every row, and the order is that of `delete-all-row-code-scan-order`. Codeunit 90667 \"DRO Probe\" passes on real BC in the corpus CI, which runs it after codeunit 75887, the one that turns the change log on (that BC makes this read there is read from Base App's source, not printed).",
    probe: "Corpus PR 2820: tests/al-language/datatypes/record/deleteall/DeleteAllRowCodeTempSetup.al, codeunit 90669 \"DRO Setup Probe\": RowCodeReads_TempChangeLogSetupGet_Descending_RunTriggerTrue and _Descending_RunTriggerFalse (primary key), and _Filter_Order, _SecondaryKey_Order, _SetAscending_Order, _MarkedOnly_Order and _RecordRef_Order (the other forms of the statement).",
    awaiting: Awaiting {
        issues: &[10811],
        cases: &[
            r#"corpus-pr2820:"DRO Setup Probe"/RowCodeReads_TempChangeLogSetupGet_Descending_RunTriggerTrue"#,
            r#"corpus-pr2820:"DRO Setup Probe"/RowCodeReads_TempChangeLogSetupGet_Descending_RunTriggerFalse"#,
            r#"corpus-pr2820:"DRO Setup Probe"/RowCodeReads_TempChangeLogSetupGet_Filter_Order"#,
            r#"corpus-pr2820:"DRO Setup Probe"/RowCodeReads_TempChangeLogSetupGet_SecondaryKey_Order"#,
            r#"corpus-pr2820:"DRO Setup Probe"/RowCodeReads_TempChangeLogSetupGet_SetAscending_Order"#,
            r#"corpus-pr2820:"DRO Setup Probe"/RowCodeReads_TempChangeLogSetupGet_MarkedOnly_Order"#,
            r#"corpus-pr2820:"DRO Setup Probe"/RowCodeReads_TempChangeLogSetupGet_RecordRef_Order"#,
        ],
        since: "2026-12-25",
    },
}
