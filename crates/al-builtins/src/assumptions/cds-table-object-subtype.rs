CdsTableObjectSubtype => {
    id: "cds-table-object-subtype",
    assumed: "AllObjWithCaption holds `CRM` in Object Subtype for a table with TableType = CDS (its Table row and its TableData row). The mark goes with the value: a test is flagged when it reads the Object Subtype of such a row, from a record that took the row from the database, now or in an earlier test, or from a copy of it (an assignment, a temporary record and its stored rows, TransferFields, a RecordRef, a page or a report over the table, a link or a lookup that takes it from such a row), when a FlowField looks it up or takes its min or max, and when a scan filters or orders on Object Subtype and such a row is in reach. A test that only reads the other columns of the row, or counts it, is not flagged.",
    tests: "No Microsoft test. The corpus install tests of codeunit \"LT CM Install Objects\" describe CDS tables.",
    probe: "Corpus PR 2743 (aldevtools/BusinessCentral.AL.Language.Tests, open): metadata/CdsTableObjectSubtype.al, the Table row, TableData row, temporary copy, TransferFields, FlowFields and page control of a CDS table. Measured only on a local BC of the 28 series, minor 5, with a standalone app; the 27 and 29 series are not measured yet.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2743:"LT CDS Object Subtype Tests"/CdsTable_TableRowAndTableDataRow_SubtypeIsCRM"#],
        since: "2026-12-24",
    },
}
