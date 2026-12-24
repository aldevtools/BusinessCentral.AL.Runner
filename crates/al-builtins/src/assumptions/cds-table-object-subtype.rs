CdsTableObjectSubtype => {
    id: "cds-table-object-subtype",
    assumed: "AllObjWithCaption holds `CRM` in Object Subtype for a table with TableType = CDS (its Table row and its TableData row). Flagged: a test whose record takes such a row from the database (Get, Find, Next), a scan that filters or orders on Object Subtype and could return one, and a lookup FlowField that returns the value (a lookup over this table is measured, al-language/install-upgrade/install-triggers/AllObjInstallColumns.al:561). Not flagged: a count or an existence check that does not look at the column. Refused: a query column and a min or max FlowField that would return the value.",
    tests: "No Microsoft test. The corpus install tests of codeunit \"LT CM Install Objects\" describe CDS tables.",
    probe: "Corpus PR 1932 (aldevtools/BusinessCentral.AL.Language.Tests, open): metadata/session-system/AllObjNamespace.al, a CDS table of the test app and Base Application's table 5341 \"CRM Account\".",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr1932:"LT P163 AllObj Namespace"/Y79_AllObjWithCaption_TableDataRow_AppColumns_TableTypes"#],
        since: "2026-12-24",
    },
}
