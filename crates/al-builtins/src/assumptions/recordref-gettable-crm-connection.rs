RecordRefGetTableCrmConnection => {
    id: "recordref-gettable-crm-connection",
    assumed: "`RecordRef.GetTable` of a record of a table with TableType = CRM that is not temporary is a use of that record: with no default CRM table connection it raises the error of every other use (code `Argument`, the text of al-vm `crm.rs` `MUST_REGISTER`), and the RecordRef stays as it was. With the CRM test connection registered and set as default it gives the reference. A temporary record needs no connection.",
    tests: "No Microsoft test. Corpus PR https://github.com/aldevtools/BusinessCentral.AL.Language.Tests/pull/2479 (open), measured by that PR's CI on every supported major. Al-runner issue 10886.",
    probe: "recordref-fieldref/recordref/FieldIndexKeyOrder.al of corpus PR 2479 (open): Order_TableTypeCRM_GetTableNoConnection_RaisesArgument (no connection registered), Order_TableTypeCRM_GetTableTestConnection_KeyFirst (the default test connection) and Order_TableTypeCRM_GetTableTemporary_KeyFirst (a temporary record). Pin that PR with the next corpus bump.",
    awaiting: Awaiting {
        issues: &[10886],
        cases: &[r#"corpus-pr2479:"LT FIX Field Index Tests"/Order_TableTypeCRM_GetTableNoConnection_RaisesArgument"#],
        since: "2026-12-22",
    },
}
