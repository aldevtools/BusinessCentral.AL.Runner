ByValueValidateRowSetTable => {
    id: "by-value-validate-row-set-table",
    assumed: "An AL test validates a non-key Integer with an explicit value on a permanent, unextended table without table subscribers. OnValidate passes Rec and xRec together by value to a plain global procedure of the same instance. Each copy keeps its field image with a fresh view. The input has the ascending primary key and one group-zero Code key equality range.",
    tests: "Corpus PR 3027, recordref-fieldref/recordref/P92SetTable.al. The pair comes from Find('='), a two-step Next after a forward read, Rename or same-table TransferFields. The subscriber checks both images and their views after RecordRef.SetTable.",
    probe: "LT P92 SetTable, RecordRef_SetTable_{FindEqual,NextTwo,Rename,TransferFields}_KeepsBothRows.",
    awaiting: Awaiting {
        issues: &[10867],
        cases: &[
            r#"corpus-pr3027:"LT P92 SetTable"/RecordRef_SetTable_FindEqual_KeepsBothRows"#,
            r#"corpus-pr3027:"LT P92 SetTable"/RecordRef_SetTable_NextTwo_KeepsBothRows"#,
            r#"corpus-pr3027:"LT P92 SetTable"/RecordRef_SetTable_Rename_KeepsBothRows"#,
            r#"corpus-pr3027:"LT P92 SetTable"/RecordRef_SetTable_TransferFields_KeepsBothRows"#,
        ],
        since: "2026-12-28",
    },
}
