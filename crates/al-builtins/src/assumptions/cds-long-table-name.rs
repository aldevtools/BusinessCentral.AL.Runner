CdsLongTableName => {
    id: "cds-long-table-name",
    assumed: "A table with TableType = CDS may have a name of up to 118 characters. AllObj and AllObjWithCaption hold its first 30 characters in Object Name (Table and TableData rows), and Field and Key hold the first 30 in TableName. Table Metadata holds the full name in Name and the full caption in Caption. A platform table row of a table whose name is longer than 30 characters is flagged when a test reads it, and the Name column of the AllObj tables is refused for it. Table Metadata holds CRM in TableType for any table with TableType = CDS, and only ID, Name, Caption and TableType of such a row are served; the row is flagged when read.",
    tests: "No Microsoft test. Compile side: alc compiles a quoted name of up to 118 characters for a CDS table only.",
    probe: "Corpus PR 3121 (aldevtools/BusinessCentral.AL.Language.Tests, open): record/table-properties/TestCdsLongTableNames.al and must-not-compile cases 6331 to 6335. Measured on a local BC of the 28 series, minor 5, with a standalone app; the 27 and 29 series are not measured yet.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[
            r#"corpus-pr3121:"Test Cds Long Table Names"/AllObjObjectNameIsCutTo30"#,
            r#"corpus-pr3121:"Test Cds Long Table Names"/AllObjWithCaptionNameIsCutCaptionIsNot"#,
            r#"corpus-pr3121:"Test Cds Long Table Names"/TableMetadataNameAndCaptionAreNotCut"#,
            r#"corpus-pr3121:"Test Cds Long Table Names"/FieldAndKeyTableNameAreCutTo30"#,
        ],
        since: "2026-12-31",
    },
}
