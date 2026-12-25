FilterPageHandlerRecordRef => {
    id: "filter-page-handler-record-ref",
    assumed: "A FilterPageBuilder with one control whose [FilterPageHandler] leaves its var RecordRef on another record buffer (GetTable of a record of the same or another table, also filtered or temporary; Close and Open; := of another RecordRef) or not open (Close, Clear): the builder has no copy of its own, GetView gives the view of that RecordRef, whatever the handler answers, and after Close or Clear it raises `The record is not open.` (RecordNotOpened). With AddRecordRef the caller's RecordRef is the one the handler changes; with AddRecord the caller's record keeps its filter. A second RunModal after an answer of true: after Close it is false and calls no handler; after a handler that changed the filters it starts with the filters the control was added with (none for AddTable, also after SetView), on the table the handler left. Refused, as before this entry: any other further run after a moved RecordRef (an answer of false, an AddField filter, a changed sorting), and other methods on a control that is not open. Not covered: a builder with more than one control.",
    tests: "No Microsoft test. An outside suite has a FilterPageHandler that points its RecordRef at another record (al-runner issue 6924).",
    probe: "Corpus PR 2773 (open), tests/al-language/pages/filterpagebuilder/FilterPageHandlerRecordRefTests.al, codeunit \"PAG FPH RecordRef Tests\", equal on the three current BC majors. Its author reports the GetTableOtherField, GetTableSorted and TwoTables cells as not confirmed by BC, so this entry does not claim a filter on a field the builder was not given, another sorting from GetTable, or two controls.",
    awaiting: Awaiting {
        issues: &[6924, 11504],
        cases: &[r#"corpus-pr2773:"PAG FPH RecordRef Tests""#],
        since: "2026-12-25",
    },
}
