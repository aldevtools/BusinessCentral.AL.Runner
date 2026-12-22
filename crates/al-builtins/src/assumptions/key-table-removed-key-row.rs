KeyTableRemovedKeyRow => {
    id: "key-table-removed-key-row",
    assumed: "The Key virtual table (2000000063) has a row for a key declared with `ObsoleteState = Removed`, by the table or by a table extension, although KeyCount and KeyIndex leave the key out. The row is built as the row of a live key is, from the key's own fields and properties: Enabled, SumIndexFields, MaintainSIFTIndex, Unique and Clustered as declared, ObsoleteState = Removed, the Key column with the names the fields declare. Its No. is its place among all the declared keys (Removed ones counted), so the keys declared after it and the SystemId key have a No. one higher per Removed key before them. This holds where a key is declared before the Removed key, in a table with no TableType or with TableType Normal or Temporary; another table type has no row for it.",
    tests: "No Microsoft test. Corpus PR 2224 (merged, tests/al-language/recordref-fieldref/recordref/KeyRefActiveDisabledKeyMore.al, test KeyTable_OwnTables, CI run 49147478506, the three majors agree): a Removed key between live keys has a row, Enabled = Yes, and KeyIndex does not list it. Corpus PR 2486 (open): the declared properties, several Removed keys, field name case, a Removed field, a temporary table and a table extension.",
    probe: "Corpus PR 2224 for the row. Corpus PR 2486 for the columns and numbering; its cells were measured with a standalone app on a local BC of the 28 series, minor 5. Not measured: other table types, two table extensions that both declare keys, a table whose only keys before the Removed one come from no keys section. A Removed key declared first does not compile in BC (AL0691).",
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
