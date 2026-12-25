DisabledKeyCurrentKeyIndex => {
    id: "disabled-key-current-key-index",
    assumed: "RecordRef.CurrentKeyIndex(i) of a secondary key declared with `Enabled = false` raises DB:KeyNotFound (\"The <table> table does not have an active key at index <i>.\") and leaves the current key as it was; after SetView('SORTING(..)') on its fields, or Record.SetCurrentKey or SetView and RecordRef.GetTable, RecordRef.CurrentKeyIndex() reads -1 while CurrentKey() still names the key. The same keys, declarers, apps and record holders as entry keyref-active-disabled-key. Every other key keeps its answer. <i> in the error is the Key table No. of the key, which counts the Removed keys declared before it; the i that is passed stays the KeyIndex position.",
    tests: "No Microsoft test. Corpus PR 2224 (merged, tests/al-language/recordref-fieldref/recordref/KeyRefActiveDisabledKeyMore.al, codeunit 73640 LT KRA Disabled Key More, CI run 49147478506): CurrentKeyIndex_DisabledKey, SetCurrentKey_DisabledKey and the two controls. The reporter of al-runner issue 10800 measured the same. A standalone app on a local BC of the 28 series, minor 5: the same on a temporary RecordRef, after GetTable of a temporary Record, for the extensions of its own and other apps, for dependency tables and Microsoft tables, and with the other properties.",
    probe: "Corpus PR 2224; the further shapes were measured with a standalone app. Corpus PR 2486 (merged, not yet pinned) holds cells for the other properties, the table's own extension, the temporary holders and G/L Account (KeyRefActiveDisabledKeyShapes.al), and for a dependency table and an extension of another app on it (KeyRefActiveDisabledKeyDep.al). Corpus PR 2778 holds the cells for IncludedFields. Not measured: reading rows while a disabled key is the current key, and what entry keyref-active-disabled-key names as not measured.",
    awaiting: Awaiting {
        issues: &[10800],
        cases: &[r#"corpus-pr2224:"LT KRA Disabled Key More"/CurrentKeyIndex_DisabledKey"#, r#"corpus-pr2224:"LT KRA Disabled Key More"/SetCurrentKey_DisabledKey"#, r#"corpus-pr2778:"LT DKS Included Fields""#],
        since: "2026-12-13",
    },
}
