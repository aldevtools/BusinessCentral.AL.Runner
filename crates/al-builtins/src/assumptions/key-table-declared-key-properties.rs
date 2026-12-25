KeyTableDeclaredKeyProperties => {
    id: "key-table-declared-key-properties",
    assumed: "In the Key virtual table (2000000063), in a table with no TableType or with TableType Normal or Temporary, for every key (declared by the table or a table extension, live or Removed, and the SystemId key): SQLIndex reads the names of the SQLIndex property, comma-joined, and `$systemId` for the SystemId key; it is empty when the key declares none or says `MaintainSQLIndex = false`. MaintainSQLIndex reads Yes unless the key is disabled or says `MaintainSQLIndex = false` (also a disabled key that says true reads No). Clustered reads Yes for a key that says `Clustered = true`; the primary key reads Yes when no key of the table says true, the Removed keys counted. A table with TableType = Temporary has no SystemId key: no row in this table, and KeyRef, KeyCount and CurrentKeyIndex do not count it, also on a record opened from it; a temporary record of another table keeps the key. A table of another TableType keeps the earlier answer: SQLIndex and MaintainSQLIndex are refused.",
    tests: "No Microsoft test. Standalone apps on a local BC of the 28 series, minor 5: a table with seventeen keys of mixed properties in an ordinary and in a temporary-type table, primary keys that declare Clustered, SQLIndex or nothing, keys of a table extension, Removed keys, a table without a keys section, and the tables Customer, G/L Entry, Integer and User.",
    probe: "Corpus PR 2781 (open): the codeunit 83300 LT Key Property Rows. Not measured: a table with a TableType other than Normal and Temporary.",
    awaiting: Awaiting {
        issues: &[11181, 8583],
        cases: &[
            r#"corpus-pr2781:"LT Key Property Rows"/OrdinaryA_Row18"#,
            r#"corpus-pr2781:"LT Key Property Rows"/TemporaryTypeT_RowCount"#,
            r#"corpus-pr2781:"LT Key Property Rows"/Ref_TemporaryTypeTableHasNoSystemIdKey"#,
        ],
        since: "2026-12-25",
    },
}
