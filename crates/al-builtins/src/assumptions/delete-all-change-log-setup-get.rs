DeleteAllChangeLogSetupGet => {
    id: "delete-all-change-log-setup-get",
    assumed: "A DeleteAll of a record sorted descending keeps its row order when an OnDatabaseDelete subscriber makes a `Get` by one Integer that finds its row, on a temporary Record Change Log Setup (Table) (403), while no other descending DeleteAll runs (al-vm `records/delete_all_order.rs` `change_log_setup_get`). Base App's change log makes this read once a codeunit turned the change log on. The DeleteAll is of a Record variable set `Ascending(false)` on its primary key, without filters or MarkedOnly, not temporary, in the session's company. The record that reads is temporary, without filters, in the session's company, in its default order, without SetAutoCalcFields or a load list, with the default ReadIsolation and security filtering. The row code of OnBeforeDeleteEvent, OnDelete and OnAfterDeleteEvent, and a `Get` that finds no row, refuse, as main.",
    tests: "No Microsoft test. The probe's local run on major 28 (minor 5): the Get gives true and the order is 3,2,1 with DeleteAll(true) and with DeleteAll(false). Codeunit 90667 \"DRO Probe\" passes on real BC in the corpus CI, which runs it after codeunit 75887, the one that turns the change log on (that BC makes this read there is read from Base App's source, not printed).",
    probe: "Corpus PR CORPUSPR: tests/al-language/datatypes/record/deleteall/DeleteAllRowCodeTempSetup.al, codeunit 90669 \"DRO Setup Probe\": RowCodeReads_TempChangeLogSetupGet_Descending_RunTriggerTrue and _Descending_RunTriggerFalse.",
    awaiting: Awaiting {
        issues: &[10811],
        cases: &[
            r#"corpus-prCORPUSPR:"DRO Setup Probe"/RowCodeReads_TempChangeLogSetupGet_Descending_RunTriggerTrue"#,
            r#"corpus-prCORPUSPR:"DRO Setup Probe"/RowCodeReads_TempChangeLogSetupGet_Descending_RunTriggerFalse"#,
        ],
        since: "2026-12-25",
    },
}
