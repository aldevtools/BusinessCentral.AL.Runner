RecordPositionOptionOrdinal => {
    id: "record-position-option-ordinal",
    assumed: "`GetPosition(false)` of a record whose primary key holds an Option field writes that key value as the option's ordinal (`Field1=0(1)`), not as its name (al-vm recmeta.rs `get_position`). Served for every table and every Option field of the primary key. With names (`GetPosition()`), main's answer. An enum key without names is the ordinal too and is pinned, not this entry.",
    tests: "Corpus PR 3140 (aldevtools/BusinessCentral.AL.Language.Tests, open), objects/page/properties/runpagemode/RunPageModeCreateSourceTableView.al: `position=Field1=0(0),Field2=0()` and `position=Field1=0(1),Field2=0(B2)` of a key that starts with an Option field, the same on the three supported majors by the author's measurement.",
    probe: "Open: corpus PR 3140, codeunit 92225 \"LT RCV Tests\".",
    awaiting: Awaiting {
        issues: &[11503],
        cases: &[r#"corpus-pr3140:"LT RCV Tests""#],
        since: "2026-12-31",
    },
}
