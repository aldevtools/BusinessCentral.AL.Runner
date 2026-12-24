KeyrefActiveDisabledKey => {
    id: "keyref-active-disabled-key",
    assumed: "KeyRef.Active() answers false for every secondary key declared with `Enabled = false`, alone or with SumIndexFields, Unique = true, MaintainSQLIndex, MaintainSIFTIndex, Clustered = false or true or ObsoleteState = Pending (with or without ObsoleteReason and ObsoleteTag): declared by the table or by a table extension of its own or of another app, on a table of an app under test, of a dependency app or of Microsoft, read from a RecordRef made by Open, a temporary Open, or GetTable of a Record or of a temporary Record. The key stays counted and listed. The primary key (which BC does not let be disabled, AL0263) and a disabled key with any other property answer true.",
    tests: "No Microsoft test. Corpus PR 2224 (merged, tests/al-language/recordref-fieldref/recordref/KeyRefActiveDisabledKey.al, codeunit 73620 LT KRA Disabled Key Tests, CI run 49144443172, the three majors of the corpus CI identical; KeyRefActiveDisabledKeyMore.al, PropertyKeys_Open and the keys of Microsoft tables) and corpus PR 2220 (FvcIntegerIntoDateKeyPositions.al, codeunit 73612, test KeyList). A standalone app on a local BC of the 28 series, minor 5 (four apps): the same for the dependency table, the extensions of a second and a third app, one and two extensions, and the Microsoft tables G/L Account, Lot No. Information and Territory.",
    probe: "Corpus PR 2224; the further shapes were measured with a standalone app. Corpus PR 2486 (merged, not yet pinned) holds cells for the other properties, the table's own extension, the temporary holders and G/L Account (KeyRefActiveDisabledKeyShapes.al), and for a dependency table and an extension of another app on it (KeyRefActiveDisabledKeyDep.al). Not measured: a disabled key with another property, such as IncludedFields.",
    awaiting: Awaiting {
        issues: &[10789],
        cases: &[r#"corpus-pr2224:"LT KRA Disabled Key Tests""#, r#"corpus-pr2224:"LT KRA Disabled Key More"/PropertyKeys_Open"#, r#"corpus-pr2220:"LT FKP Secondary Key Tests"/KeyList"#],
        since: "2026-12-13",
    },
}
