KeyTableDisabledKeySift => {
    id: "key-table-disabled-key-sift",
    assumed: "In the Key virtual table (2000000063), a key declared with `Enabled = false` and SumIndexFields reads MaintainSIFTIndex = No, also when it says `MaintainSIFTIndex = true`: a live key, one with ObsoleteState Pending or Removed, declared by the table or by a table extension of its own or of another app, in a table of any TableType (none written, Normal, Temporary, CRM, CDS, ExternalSQL, Exchange or MicrosoftGraph). SumIndexFields still lists the declared names. A row that also rests on another assumption is flagged for both.",
    tests: "No Microsoft test. Standalone apps on a local BC of the 28 series, minor 5: live, Pending and Removed keys, `MaintainSIFTIndex = true`, a temporary table, keys of the table, of its own extension and of extensions of other apps on a dependency table; the same live, Pending and Removed keys in a table of each TableType.",
    probe: "Corpus PR 2486 (merged, not yet pinned): DisabledKeyWithSumIndexFields_MaintainSIFTIndexIsNo. The other table types: corpus PR 2781, codeunits LT Key Type Matrix and LT Key OnPrem Matrix.",
    awaiting: Awaiting {
        issues: &[10802],
        cases: &[r#"corpus-pr2486:"LT RKR Removed Key Rows"/DisabledKeyWithSumIndexFields_MaintainSIFTIndexIsNo"#],
        since: "2026-12-23",
    },
}
