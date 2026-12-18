DisabledKeyCurrentKeyIndex => {
    id: "disabled-key-current-key-index",
    assumed: "RecordRef.CurrentKeyIndex(i) of a key declared with `Enabled = false` as its only property raises DB:KeyNotFound (\"The <table> table does not have an active key at index <i>.\") and leaves the current key as it was; after Record.SetCurrentKey of that key's fields and RecordRef.GetTable, RecordRef.CurrentKeyIndex() reads -1 while CurrentKey() still names the key. This holds for a secondary key that the table itself declares, on a stored RecordRef (Open, or GetTable of a stored Record). Every other key, and a temporary RecordRef, a key of a table extension, a disabled key with another property and a key of a dependency app's table keep their answer as before.",
    tests: "No Microsoft test. Corpus PR 2224 (tests/al-language/recordref-fieldref/recordref/KeyRefActiveDisabledKeyMore.al, codeunit 73640 LT KRA Disabled Key More, CI run 49147478506, the three majors of the corpus CI identical): CurrentKeyIndex_DisabledKey, SetCurrentKey_DisabledKey, and the controls CurrentKeyIndex_EnabledKey and SetCurrentKey_EnabledKey. The reporter of al-runner issue 10800 measured the same.",
    probe: "Corpus PR 2224 for the shapes above. Not measured: a temporary RecordRef, a disabled key of a table extension, a disabled key with another property, reading rows while a disabled key is the current key.",
    awaiting: Awaiting {
        issues: &[10800],
        cases: &[r#"corpus-pr2224:"LT KRA Disabled Key More"/CurrentKeyIndex_DisabledKey"#, r#"corpus-pr2224:"LT KRA Disabled Key More"/SetCurrentKey_DisabledKey"#],
        since: "2026-12-13",
    },
}
