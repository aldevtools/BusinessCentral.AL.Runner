QueryFlowfieldOfTableFilteredItem => {
    id: "query-flowfield-of-table-filtered-item",
    assumed: "A plain query column over a min(), count() or exist() FlowField of a dataitem that has a DataItemTableFilter, no SqlJoinType and no child dataitem, below a parent, in a query without a right or full outer join, a ColumnFilter or TopNumberOfRows, whose other columns have no Method or Method = Count and whose OrderBy does not name the column: the FlowField is calculated per joined row, and a SetRange on the column filters by that value. The table filter makes the dataitem an inner join. Every other shape keeps the earlier rules.",
    tests: "An outside reporter's repro, issue 6924.",
    probe: "Corpus PR 3034, tests/al-language/objects/query/general/QueryTableFilterFlowField.al (133 tests), green on the newest minor of each tested major.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr3034:"QTF Table Filter Tests""#],
        since: "2026-12-29",
    },
}
