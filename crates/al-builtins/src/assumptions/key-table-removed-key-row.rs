KeyTableRemovedKeyRow => {
    id: "key-table-removed-key-row",
    assumed: "The Key virtual table (2000000063) has a row for a key declared with `ObsoleteState = Removed`, by the table or by a table extension, although KeyCount and KeyIndex leave the key out. The row is built as the row of a live key is, from the key's own fields and properties: Enabled, SumIndexFields, Unique and Clustered as declared, MaintainSIFTIndex as for a live key (No when the key says `Enabled = false`, key-table-disabled-key-sift), ObsoleteState = Removed, the Key column with the names the fields declare. Its No. is its place among all the declared keys (Removed ones counted), so the keys declared after it and the SystemId key have a No. one higher per Removed key before them. This holds where a key is declared before the Removed key, in a table of any TableType.",
    tests: "No Microsoft test. Corpus PR 2224 (merged, tests/al-language/recordref-fieldref/recordref/KeyRefActiveDisabledKeyMore.al, test KeyTable_OwnTables, CI run 49147478506, the three majors agree): a Removed key between live keys has a row, Enabled = Yes, and KeyIndex does not list it. Corpus PR 2486 (merged, not yet pinned): the declared properties, several Removed keys, field name case, a Removed field, a temporary table and a table extension. Standalone apps on a local BC of the 28 series, minor 5: the rows of a dependency app's table with Removed keys, of extensions of a second and a third app on one table (both declaring keys, a Removed one in each, also with object ids in the reverse order of the extension names), of an own extension of a dependency table, and of two extensions of one app on one table written in one file (their keys come in file order, not in the order of ids or names); order and No. agree. Standalone apps on a local BC of the 28 series, minor 5: a Removed key between live keys and as the last key in a table of each TableType, the three on-premise ones with target OnPrem. Across files and in a table without a keys section the order is that of table-extension-key-order.",
    probe: "Corpus PR 2224 for the row. Corpus PR 2486 for the columns and numbering; its cells were measured with a standalone app on a local BC of the 28 series, minor 5. The rows of the other table types: corpus PR 2781. A Removed key declared first does not compile in BC (AL0691).",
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
