QueryOuterJoinColumnFilter => {
    id: "query-outer-join-column-filter",
    assumed: "Every join of a query runs first, in declaration order, then one pass filters the finished rows. A row where a dataitem is missing never passes a DataItemTableFilter of that dataitem, nor any filter on the first dataitem. Any other filter judges a missing dataitem with the type default: a ColumnFilter on a column or `filter()` element, or the `SetRange` or `SetFilter` that replaces it. So a filter on an outer joined child leaves the join outer. A link that reads a dataitem without a row compares the type default. `SetRange(Element)` without a value removes the static ColumnFilter. Served for filters on stored Code, Text, Integer, Boolean, Option and Enum fields (a DataItemTableFilter below the first dataitem: Code only), for a link that reads a missing dataitem below the first from an Integer to an Integer field, and for removal on a Code field. A right or full outer join that is not the innermost, or that links further out, runs when every filter is of those types and none is a wildcard filter on a group column; there a link from a missing dataitem that is not measured refuses when a row holds the default value. Every other shape keeps the earlier answer: with a filter on a FlowField, the joins stay as before. A row is flagged only when this rule keeps or drops it, and every row of a right or full outer join that was refused before.",
    tests: "An outside reporter's query (al-runner issue 12454): a left join with `ColumnFilter = const('')` on the child's link field.",
    probe: "Corpus PR 3045 (open), queries/joins-links/OuterFilterMissingRow.al and OuterFilterMissingRowMatrix.al, measured on the 27, 28 and 29 series.",
    awaiting: Awaiting {
        issues: &[12454],
        cases: &[r#"corpus-pr3045:"LT OF Left Tests""#, r#"corpus-pr3045:"LT OF Shape Tests""#, r#"corpus-pr3045:"LT OF Matrix Tests""#],
        since: "2026-12-29",
    },
}
