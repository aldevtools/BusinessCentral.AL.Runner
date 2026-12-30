FilterListClassOrder => {
    id: "filter-list-class-order",
    assumed: "Record.GetFilters, Record.GetView (with names and with field numbers), RecordRef.GetFilters, RecordRef.GetView and the filter list of a Find error list the filters of the current filter group by field class: stored fields, then FlowFilters, then FlowFields, each class in declaration order (a table extension's fields after the table's), whatever the order of the SetRange and SetFilter calls, the field numbers, the captions and the current key. A filter on SystemId stands after the FlowFields on the 27 and 28 series and right after the stored fields on the 29 series. A Find error with other filters leaves `Marked: Yes` out; GetFilters keeps it. The other system fields stay last, the FilterPageBuilder's GetView keeps position order, and a Find error of a record on MarkedOnly with no filter keeps `Marked: Yes`: none of these is measured (al-vm filter_order.rs, views.rs get_filters_order). A read is flagged when the listing differs from position order, when a FlowField and a FlowFilter filter stand in the pair main refused (outside the pinned by-value pair), and when `Marked: Yes` is left out. GetView with field numbers, from a Record or a RecordRef, writes a Boolean filter value as 1 or 0, like an Option ordinal (measured: true on a Boolean FlowField, `1(1)`; false and a stored field follow the same form); every such read is flagged. With names it stays `true` or `false`.",
    tests: "No Microsoft test. Corpus PR 3085, 196 tests, green on a local BC of the 27, 28 and 29 series.",
    probe: "Corpus PR 3085 (open), tests/al-language/datatypes/record/getfilters/FilterOrderFieldClassTests.al: GetFilters, GetView, RecordRef and the Find error over FlowFilter, FlowField and stored field filters in every set order, fields declared out of number order, a table extension, SystemId, a temporary record, MarkedOnly, filter group 2, CopyFilters, Copy, assignment, SetView, CopyFilter and a var parameter.",
    awaiting: Awaiting {
        issues: &[9510],
        cases: &[r#"corpus-pr3085:"GFO Filter Order Tests""#],
        since: "2026-12-30",
    },
}
