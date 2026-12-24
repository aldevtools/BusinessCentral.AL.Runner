CdsTableObjectSubtype => {
    id: "cds-table-object-subtype",
    assumed: "AllObjWithCaption holds `CRM` in Object Subtype for a table with TableType = CDS (its Table row and its TableData row). The mark goes with the value: a test is flagged when it reads the Object Subtype of such a row, from a record that took the row from the database, now or in an earlier test, or from a copy of it (an assignment, a temporary record and its stored rows, TransferFields, a RecordRef, a page or a report over the table), when a FlowField looks it up or takes its min or max, and when a scan filters or orders on Object Subtype and such a row is in reach. A test that only reads the other columns of the row, or counts it, is not flagged.",
    tests: "No Microsoft test. The corpus install tests of codeunit \"LT CM Install Objects\" describe CDS tables.",
    probe: "Corpus PR 1932 (aldevtools/BusinessCentral.AL.Language.Tests, open): metadata/session-system/AllObjNamespace.al, a CDS table of the test app and Base Application's table 5341 \"CRM Account\".",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr1932:"LT P163 AllObj Namespace"/Y79_AllObjWithCaption_TableDataRow_AppColumns_TableTypes"#],
        since: "2026-12-24",
    },
}
