SetTableCarriesAutoCalc => {
    id: "set-table-carries-auto-calc",
    assumed: "RecordRef.SetTable replaces the target's SetAutoCalcFields with the RecordRef's, Blob fields as FlowFields, with a temporary record on neither side, on either side or on both: a later Find or Next of the target calculates the RecordRef's fields and none of its own earlier ones. With ShareTable true (two temporary records) the target is left with no SetAutoCalcFields at all (al-vm refs.rs `rr_set_table_into`). Flagged: a SetTable after which the target's SetAutoCalcFields differ from what it held before.",
    tests: "No Microsoft test. An outside report (al-runner issue 10586), and standalone apps on a local Business Central server of the 28 series: SetAutoCalcFields of a Blob, a FlowField, both, and two of each, through a Variant and through GetTable, on another key descending, with an unsaved Blob, into a target with SetAutoCalcFields of its own, and with a temporary source, target and both.",
    probe: "corpus PR 3106 (aldevtools/BusinessCentral.AL.Language.Tests, open), \"RRA AutoCalc Handoff Tests\": the cells with a database record on both sides. Still to assert in the corpus: a temporary RecordRef or target, and ShareTable true with fields on the source, the target or both (measured locally).",
    awaiting: Awaiting {
        since: "2026-12-30",
        issues: &[10586],
        cases: &[r#"corpus-pr3106:"RRA AutoCalc Handoff Tests""#],
    },
}
