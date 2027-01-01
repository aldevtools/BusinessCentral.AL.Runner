SetTableCarriesMarks => {
    id: "set-table-carries-marks",
    assumed: "RecordRef.SetTable into a record, or into a Variant holding a record, replaces the target's marked rows and MarkedOnly with a copy of the RecordRef's: between database records, temporary ones, shared or not, and from one kind to the other; a RecordRef without marks leaves the target without any. Marking on one side afterwards does not show on the other (al-vm refs.rs `rr_set_table_into`). Flagged: a SetTable after which the target's marks or MarkedOnly differ from what it held before.",
    tests: "No Microsoft test run on BC for this shape here. The reporter of al-runner issue 12344 measured the marks arriving on BC of the 27 and 29 series; a local server of the 28 series gave the same in 14 cells.",
    probe: "Corpus PR 3011, tests/al-language/record/MarksCalcSumsSetTable.al, codeunit 94762: marks from a record and set on the RecordRef, MarkedOnly off and on, an unmarked source over a marked target, an opened RecordRef, other marks on the target, no marks with MarkedOnly on, ShareTable false and true, temporary to temporary, to and from a database record, a later mark on each side, and a Variant target.",
    awaiting: Awaiting {
        issues: &[12344],
        cases: &[r#"corpus-pr3011:"LT Marks SetTable""#],
        since: "2026-12-28",
    },
}
