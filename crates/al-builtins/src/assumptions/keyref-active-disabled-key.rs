KeyrefActiveDisabledKey => {
    id: "keyref-active-disabled-key",
    assumed: "KeyRef.Active() answers false for a key taken with RecordRef.KeyIndex from a RecordRef that was opened with Open on a table that is not temporary, where the key is a secondary key of one field that the table itself declares (not a table extension) and whose only property is `Enabled = false`; the same RecordRef still counts and lists the key (KeyCount, KeyIndex, FieldCount, FieldIndex answer as for any key). Every other key answers true as before: the primary key, a key a table extension declares, a key with another property or with Enabled = false next to one, a key of several fields, and a key of a temporary RecordRef (not measured).",
    tests: "No Microsoft test. Corpus PR 2220 (tests/al-language/recordref-fieldref/fieldref-value-convert/FvcIntegerIntoDateKeyPositions.al, codeunit 73612 LT FKP Secondary Key Tests, test KeyList): key 6 (OffD, Enabled = false) reads active=No and the other eight keys, among them the SystemId key and the key of the table extension, read active=Yes; CI run 49136795311 on BC 27.5, 28.5 and 29.0, the same on all three. The reporter of al-runner issue 10789 measured the same on 27.5, 28.5 and 29.0.",
    probe: "Corpus PR 2220 for the shape above. Wanted: a disabled key a table extension declares, a disabled key of several fields, the primary key with Enabled = false, Enabled = false with another property, and a key taken from a temporary RecordRef.",
    awaiting: Awaiting {
        issues: &[10789],
        cases: &[r#"corpus-pr2220:"LT FKP Secondary Key Tests"/KeyList"#],
        since: "2026-12-13",
    },
}
