RecordRefGetTableCrmConnection => {
    id: "recordref-gettable-crm-connection",
    assumed: "A record of a table with TableType = CRM that is not temporary is used when `RecordRef.GetTable` takes it and when it is assigned to a Variant variable: with no default CRM table connection (none registered, or one that is not the default) both raise the error of every other use (code `Argument`, the text of al-vm `crm.rs` `MUST_REGISTER`), and the RecordRef or the Variant stays as it was. With the CRM test connection registered and set as default both take the record. A temporary record needs no connection.",
    tests: "No Microsoft test. Corpus PR https://github.com/aldevtools/BusinessCentral.AL.Language.Tests/pull/2479 (open), measured by that PR's CI on every supported major. Al-runner issue 10886.",
    probe: "recordref-fieldref/recordref/FieldIndexKeyOrder.al of corpus PR 2479 (open): Order_TableTypeCRM_GetTableNoConnection_RaisesArgument, the GetTable cell with a connection that is not the default, the Variant cells with no connection, with one that is not the default and with the default test connection, Order_TableTypeCRM_GetTableTestConnection_KeyFirst and Order_TableTypeCRM_GetTableTemporary_KeyFirst. Pin that PR with the next corpus bump.",
    awaiting: Awaiting {
        issues: &[10886],
        cases: &[r#"corpus-pr2479:"LT FIX Field Index Tests"/Order_TableTypeCRM_GetTableNoConnection_RaisesArgument"#],
        since: "2026-12-22",
    },
}
