QueryFlowfieldOfTableFilteredItem => {
    id: "query-flowfield-of-table-filtered-item",
    assumed: "A plain query column over a min(), count() or exist() FlowField, negated (a minus before count or exist) or not, of a dataitem that has a DataItemTableFilter, no SqlJoinType and no child dataitem, below a parent, in a query without a right or full outer join, a ColumnFilter property or a TopNumberOfRows property, whose other columns have no Method or Method = Count and whose OrderBy does not name the column: the FlowField is calculated per joined row. Every run-time filter on the column (SetRange with one value or two, SetFilter, a blank filter) filters by that value, and a run-time TopNumberOfRows limits the rows after that filter. The SqlJoinType of a dataitem above (none, InnerJoin, LeftOuterJoin) gives the same rows. The table filter makes the dataitem an inner join. Every other shape keeps the earlier rules.",
    tests: "An outside reporter's repro, issue 6924.",
    probe: "Corpus PR 3034, tests/al-language/objects/query/general/QueryTableFilterFlowField.al (133 tests), green on the newest minor of each tested major; corpus PR 3050 (open), QueryFlowFieldFilterTopJoin.al, measures the negated kinds, every filter form, run-time TopNumberOfRows and the join types above, on the 28 series.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[
            r#"corpus-pr3034:"QTF Table Filter Tests""#,
            r#"corpus-pr3050:"QFTJ Filter Top Join Tests""#,
        ],
        since: "2026-12-29",
    },
}
