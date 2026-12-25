DisabledUniqueKeyWrite => {
    id: "disabled-unique-key-write",
    assumed: "A key with `Unique = true` and `Enabled = false` refuses no duplicate on a stored record: every write (Insert, Modify, Rename, ModifyAll, the RecordRef methods, a page save) that repeats the key's values in another row succeeds, whatever the key's fields, their value and the table's other fields are, whether the key sets Clustered or IncludedFields, and whichever app declares the table. A temporary record refuses the duplicate: Insert and Modify answer false when the result is used and raise else.",
    tests: "No Microsoft test. Corpus PR 2226 (codeunit 73673 LT DKU Disabled Unique Key, CI run 49148109158): a Code field in a table with a Blob field, Insert and Modify. The reporters of al-runner issues 10796 and 11353 measured the Insert. A standalone app on a local BC of the 28 series, minor 5: keys of one Text, Code, Integer, Decimal, Date, Guid, Option or Boolean field, a key of two fields, a key of one Enum, DateTime, Time, BigInteger or Duration field, a key with IncludedFields or Clustered = true, a table of another app, blank values, a table with AutoIncrement, and every writing method above; the temporary writes refuse.",
    probe: "Corpus PR 2778 (those shapes and the keys that also set SumIndexFields, MaintainSQLIndex, MaintainSIFTIndex, Clustered, IncludedFields or ObsoleteState = Pending). A table extension cannot declare a unique key (the compiler refuses the property).",
    awaiting: Awaiting {
        issues: &[10796, 11353],
        cases: &[r#"corpus-pr2226:"LT DKU Disabled Unique Key""#, r#"corpus-pr2778:"LT DKS Disabled Unique Shapes""#],
        since: "2026-12-13",
    },
}
