MissingObjectDirectCaller => {
    id: "missing-object-direct-caller",
    assumed: "The missing-object error of a table or an XmlPort that the [Test] method itself asks for (no frame above it) names \"Test Runner - Mgt\" as the caller under runner 130450: RecordRef.Open, also of a temporary record, FilterPageBuilder.AddTable, Xmlport.Export and Xmlport.Import (al-vm missing_object.rs `missing_object_caller`). Under another test runner codeunit a read of the text refuses. Pinned, not assumed: the runs by id from the test method (corpus:\"MOC Missing Caller Tests\"/Direct_XmlPort and the cells next to it) and the open of a moved table (corpus:\"LT AW Moved Tests\"/MovedTable_OwnApp_ReadAndWrite). RecordRef.Get has an entry of its own, `recordref-get-record-id-no-table-error`.",
    tests: "No Microsoft test.",
    probe: "Corpus PR 99999 (aldevtools/BusinessCentral.AL.Language.Tests, open), corpus:\"MOC Missing Caller Tests\": Direct_RecordRefOpen, Direct_RecordRefOpenTemporary, Direct_FilterPageBuilderAddTable, Direct_XmlPortExport and Direct_XmlPortImport. All pass on a local Business Central of the major 28 under runner 130450.",
    awaiting: Awaiting {
        issues: &[9715],
        cases: &[r#"corpus-pr99999:"MOC Missing Caller Tests"/Direct_RecordRefOpen"#, r#"corpus-pr99999:"MOC Missing Caller Tests"/Direct_RecordRefOpenTemporary"#, r#"corpus-pr99999:"MOC Missing Caller Tests"/Direct_FilterPageBuilderAddTable"#, r#"corpus-pr99999:"MOC Missing Caller Tests"/Direct_XmlPortExport"#, r#"corpus-pr99999:"MOC Missing Caller Tests"/Direct_XmlPortImport"#],
        since: "2026-12-26",
    },
}
