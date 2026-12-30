SetTableCarriesAutoCalc => {
    id: "set-table-carries-auto-calc",
    assumed: "RecordRef.SetTable from a RecordRef that is not temporary into a record that is not temporary replaces the target's SetAutoCalcFields with the RecordRef's, Blob fields as FlowFields: a later Find or Next of the target calculates the RecordRef's fields and none of its own earlier ones (al-vm refs.rs `rr_set_table_into`). Flagged: a SetTable after which the target's SetAutoCalcFields differ from what it held before. With a temporary record on either side the target keeps its own.",
    tests: "No Microsoft test. An outside report (al-runner issue 10586), and a standalone app on a local Business Central server of the 28 series: SetAutoCalcFields of a Blob, a FlowField, both, and two of each, through a Variant and through GetTable, on another key descending, with an unsaved Blob, and into a target with SetAutoCalcFields of its own.",
    probe: "Corpus branch probe-recordref-parameters-and-blob-autocalc: the cells named above. Still to measure: a temporary RecordRef or target.",
}
