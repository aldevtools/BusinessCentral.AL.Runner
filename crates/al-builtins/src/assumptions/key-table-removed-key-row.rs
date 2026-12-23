KeyTableRemovedKeyRow => {
    id: "key-table-removed-key-row",
    assumed: "The Key virtual table (2000000063) has a row for a key declared with `ObsoleteState = Removed`, by the table or by a table extension, although KeyCount and KeyIndex leave the key out. The row is built as the row of a live key is, from the key's own fields and properties: Enabled, SumIndexFields, Unique and Clustered as declared, MaintainSIFTIndex as for a live key (No when the key says `Enabled = false`, key-table-disabled-key-sift), ObsoleteState = Removed, the Key column with the names the fields declare. Its No. is its place among all the declared keys (Removed ones counted), so the keys declared after it and the SystemId key have a No. one higher per Removed key before them. This holds where a key is declared before the Removed key, in a table with no TableType or with TableType Normal or Temporary; another table type has no row for it.",
    tests: "No Microsoft test. Corpus PR 2224 (merged, tests/al-language/recordref-fieldref/recordref/KeyRefActiveDisabledKeyMore.al, test KeyTable_OwnTables, CI run 49147478506, the three majors agree): a Removed key between live keys has a row, Enabled = Yes, and KeyIndex does not list it. Corpus PR 2486 (open): the declared properties, several Removed keys, field name case, a Removed field, a temporary table and a table extension. Standalone apps on a local BC of the 28 series, minor 5: the rows of a dependency app's table with Removed keys, of extensions of a second and a third app on one table (both declaring keys, a Removed one in each, also with object ids in the reverse order of the extension names), of an own extension of a dependency table, and of two extensions of one app on one table written in one file (their keys come in file order, not in the order of ids or names); order and No. agree.",
    probe: "Corpus PR 2224 for the row. Corpus PR 2486 for the columns and numbering; its cells were measured with a standalone app on a local BC of the 28 series, minor 5. Not measured: other table types, two table extensions of one app on the same table declared in different source files, a table whose only keys before the Removed one come from no keys section. A Removed key declared first does not compile in BC (AL0691).",
    awaiting: Awaiting {
        issues: &[10802],
        cases: &[
            r#"corpus-pr2224:"LT KRA Disabled Key More"/KeyTable_OwnTables"#,
            r#"corpus-pr2486:"LT RKR Removed Key Rows"/RemovedKeys_ShowTheirDeclaredProperties"#,
            r#"corpus-pr2486:"LT RKR Removed Key Rows"/SeveralRemovedKeys_AreNumberedInDeclarationOrder"#,
        ],
        since: "2026-12-14",
    },
}
