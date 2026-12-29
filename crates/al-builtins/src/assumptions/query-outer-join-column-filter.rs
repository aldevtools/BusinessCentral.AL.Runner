QueryOuterJoinColumnFilter => {
    id: "query-outer-join-column-filter",
    assumed: "A ColumnFilter on a column or `filter()` element of the child of a left or full outer join (also the default join) leaves the join outer: a parent row without a match meets the filter with the type default and is returned when the default passes. So does a `SetRange` or `SetFilter` that replaces that ColumnFilter. Served where every filtered column of that dataitem reads a stored Code, Text, Integer, Boolean, Option or Enum field; with a filter on a Date or Decimal field, on a FlowField or FlowFilter, or in a query with a right or full outer join below the first level, the join stays inner as before. In a query of two dataitems joined by a right or full outer join, a DataItemTableFilter or a ColumnFilter on a Code field of the parent drops every row without a parent, also when the blank value passes it. A run-time filter on the parent does not. A row is flagged only when this rule keeps or drops it.",
    tests: "An outside reporter's query (al-runner issue 12454): a left join with `ColumnFilter = const('')` on the child's link field.",
    probe: "Corpus PR 3045 (open), queries/joins-links/OuterFilterMissingRow.al, codeunits 52074 and 52075, measured on the 28 series.",
    awaiting: Awaiting {
        issues: &[12454],
        cases: &[r#"corpus-pr3045:"LT OF Left Tests""#, r#"corpus-pr3045:"LT OF Shape Tests""#],
        since: "2026-12-29",
    },
}
