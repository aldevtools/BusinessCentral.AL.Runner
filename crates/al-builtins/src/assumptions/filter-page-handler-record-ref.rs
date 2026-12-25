FilterPageHandlerRecordRef => {
    id: "filter-page-handler-record-ref",
    assumed: "A FilterPageBuilder with one control. What its [FilterPageHandler] leaves in its var RecordRef is what the control keeps, whatever the handler answers and also when it raises: another record buffer (GetTable of the same or another table, also filtered or temporary; Close and Open; `:=` of another RecordRef) or none (Close, Clear). GetView gives the view of that record. A control that is not open raises `The record is not open.` (RecordNotOpened) on GetView, SetView and a filtering AddField or AddFieldNo, accepts AddFieldNo without a filter, and AddTable of its name fails as for a different table. With AddRecordRef the caller's RecordRef is the one the handler changes, also by `:=` into it; with AddRecord the caller's record keeps its filter. A move reaches the copies of the builder made before; a close, and the record of a closed control opened again, is this builder's alone. A raising handler of a RunModal whose result is used gives false, sets the last error and keeps its writes. Once a run of the variable answered true (Clear and `:=` into the variable keep that, a copy does not take it), a control that is not open answers false without a handler, and an open one starts with SetView of the view it was added with, field names included, on the record it is on now. A `:=` copy whose own run leaves its RecordRef not open keeps its control: GetView of the copy still gives the record's view, the caller's RecordRef of AddRecordRef stays open, and the copy's next run hands its handler a RecordRef that is not open. Refused: a handler that opens the closed RecordRef of AddRecordRef or of such a copy, and one that moves the RecordRef of a copied builder with AddRecordRef. A builder with more than one control is refused as before.",
    tests: "No Microsoft test. An outside suite has a FilterPageHandler that points its RecordRef at another record (al-runner issue 6924).",
    probe: "Corpus PR 2773 (open), tests/al-language/pages/filterpagebuilder/FilterPageHandlerRecordRefTests.al, codeunit \"PAG FPH RecordRef Tests\", equal on the three current BC majors. Corpus PR 2800 (open), tests/al-language/pages/filterpagebuilder, codeunits \"PAG FPH Cells A\", \"PAG FPH Cells BE\", \"PAG FPH Cells FGH\", \"PAG FPH Cells R\", \"PAG FPH Cells V\", \"PAG FPH Cells X\", \"PAG FPH Cells Y\" and \"PAG FPH Cells Z\", on the 28 series, minor 5.",
    awaiting: Awaiting {
        issues: &[6924, 11504],
        cases: &[
            r#"corpus-pr2773:"PAG FPH RecordRef Tests""#,
            r#"corpus-pr2800:"PAG FPH Cells V""#,
            r#"corpus-pr2800:"PAG FPH Cells R""#,
        ],
        since: "2026-12-25",
    },
}
