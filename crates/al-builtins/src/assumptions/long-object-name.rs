LongObjectName => {
    id: "long-object-name",
    assumed: "A table with TableType = CDS may have a name of up to 118 characters. AllObj and AllObjWithCaption hold the first 30 characters of a longer name in Object Name, and Field and Key hold them in TableName. AllObjWithCaption holds the same 30 characters in Object Caption for an enum, an enum extension and a permission set extension with a longer name, also over a declared Caption; a CDS table keeps its whole caption there, which is its whole name when it declares no Caption. A read of such a cut name or caption from a returned row is flagged. A filter on it is flagged only when the cut and the uncut value answer the filter differently, and a sort only when they put the rows the filter keeps in another order. For a CDS table with a longer name every read that returns or counts one of its rows is flagged. Table Metadata holds the full name in Name, the full caption in Caption and CRM in TableType for any table with TableType = CDS; only ID, Name, Caption and TableType of such a row are served, and the row is flagged, as is a filter or an order on Name, Caption or TableType that could be what leaves it out. The Name column of the AllObj tables is refused for a table with a longer name.",
    tests: "No Microsoft test. Compile side: alc compiles a quoted name of up to 118 characters for a CDS table.",
    probe: "Corpus PR 3121 (aldevtools/BusinessCentral.AL.Language.Tests, open): record/table-properties/TestCdsLongTableNames.al, TestLongObjectNames.al and must-not-compile cases 6331 to 6335. Measured on a local BC of the 28 series, minor 5, with a standalone app; the 27 and 29 series are not measured yet.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[
            r#"corpus-pr3121:"Test Cds Long Table Names"/AllObjObjectNameIsCutTo30"#,
            r#"corpus-pr3121:"Test Cds Long Table Names"/AllObjWithCaptionNameIsCutCaptionIsNot"#,
            r#"corpus-pr3121:"Test Cds Long Table Names"/TableMetadataNameAndCaptionAreNotCut"#,
            r#"corpus-pr3121:"Test Cds Long Table Names"/FieldAndKeyTableNameAreCutTo30"#,
            r#"corpus-pr3121:"Test Cds Long Table Names"/ShortNamedCdsTableIsOfTypeCrm"#,
            r#"corpus-pr3121:"Test Cds Long Table Names"/TableTypeFilterSeesACdsTableAsCrmNotNormal"#,
            r#"corpus-pr3121:"Test Long Object Names"/AllObjNameAndCaptionAreCutTo30"#,
            r#"corpus-pr3121:"Test Long Object Names"/NameFilterTakesOnlyTheCutName"#,
            r#"corpus-pr3121:"Test Long Object Names"/TwoEnumsWithTheSameFirst30CharactersAreTwoEqualNames"#,
        ],
        since: "2026-12-31",
    },
}
