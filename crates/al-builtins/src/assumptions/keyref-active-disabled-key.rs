KeyrefActiveDisabledKey => {
    id: "keyref-active-disabled-key",
    assumed: "KeyRef.Active() answers false for a key taken with RecordRef.KeyIndex (called on the KeyRef or directly on KeyIndex) from a RecordRef made by Open, a temporary Open, or GetTable of a Record or of a temporary Record, where the key is a secondary key of one or more fields that the table or a table extension of the table's own app declares and whose only property is `Enabled = false`; the key stays counted and listed (KeyCount, KeyIndex, FieldCount, FieldIndex answer as for any key). Every other key answers true as before: the primary key, a disabled key with another property (SumIndexFields, Unique, ObsoleteState = Pending, not measured yet), a disabled key of a table extension of another app, and a key of a dependency app's table (a Microsoft table).",
    tests: "No Microsoft test. Corpus PR 2224 (tests/al-language/recordref-fieldref/recordref/KeyRefActiveDisabledKey.al, codeunit 73620 LT KRA Disabled Key Tests, CI run 49144443172, the three majors of the corpus CI identical): Active is No for every key with Enabled = false and Yes for every other key including $systemId, through all five RecordRef forms above, for two disabled keys of a table extension of the same app, and for the disabled key after a key with ObsoleteState = Removed. Corpus PR 2220 (FvcIntegerIntoDateKeyPositions.al, codeunit 73612, test KeyList, CI run 49136795311): key 6 reads active=No. The reporter of al-runner issue 10789 measured the same.",
    probe: "Corpus PR 2224 for the shapes above. Still in its observe round: a disabled key with another key property, as the current key, a KeyRef kept after Close or Clear, a Microsoft table and an extension of one. Wanted: a disabled key of a table extension of another app, and the primary key with Enabled = false.",
    awaiting: Awaiting {
        issues: &[10789],
        cases: &[r#"corpus-pr2224:"LT KRA Disabled Key Tests""#, r#"corpus-pr2220:"LT FKP Secondary Key Tests"/KeyList"#],
        since: "2026-12-13",
    },
}
