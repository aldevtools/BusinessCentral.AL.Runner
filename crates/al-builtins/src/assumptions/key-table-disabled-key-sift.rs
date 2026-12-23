KeyTableDisabledKeySift => {
    id: "key-table-disabled-key-sift",
    assumed: "In the Key virtual table (2000000063), a key declared with `Enabled = false` and SumIndexFields reads MaintainSIFTIndex = No, also when it says `MaintainSIFTIndex = true`: a live key, one with ObsoleteState Pending or Removed, declared by the table or by a table extension of its own or of another app, in a table with no TableType or with TableType Normal or Temporary. SumIndexFields still lists the declared names. A table of another type keeps the earlier answer. A row whose No. also counts a Removed key before it is flagged as key-table-removed-key-row instead.",
    tests: "No Microsoft test. Standalone apps on a local BC of the 28 series, minor 5: live, Pending and Removed keys, `MaintainSIFTIndex = true`, a temporary table, keys of the table, of its own extension and of extensions of other apps on a dependency table.",
    probe: "Corpus PR 2486 (open): DisabledKeyWithSumIndexFields_MaintainSIFTIndexIsNo. Not measured: a table with a TableType other than Normal and Temporary.",
    awaiting: Awaiting {
        issues: &[10802],
        cases: &[r#"corpus-pr2486:"LT RKR Removed Key Rows"/DisabledKeyWithSumIndexFields_MaintainSIFTIndexIsNo"#],
        since: "2026-12-23",
    },
}
