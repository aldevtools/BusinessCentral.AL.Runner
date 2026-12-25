TreePageRowsCutByKeys => {
    id: "tree-page-rows-cut-by-keys",
    assumed: "A tree page where no single primary key field's values tell the rows the tree shows from the ones it hides (line numbers that repeat across documents), short or long: the TestPage shows exactly the shown rows, by the same visibility rule as a tree one key field does tell, after the open, a filter and Expand(true); the page's AL code sees every row of Rec. Only First, Next, filters of the test, GoToRecord, Expand, IsExpanded, value reads and Close are served while such a cut holds: a write and a subscriber of a page event are refused, because table code and subscribers would see the cut rows.",
    tests: "No Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 2761 (merged, not yet in the pinned corpus), tests/al-language/pages/long-list-open/LongOpenTreeLineFacts.al, codeunit \"VTF Tree Line Facts Tests\" (62993): CellF_Walk_RowsShown (the rows shown, the collapsed child hidden) and CellF_5_Expand, CellF_6_Child, CellF_7_ParentAgain (the rows after Expand). All passed on BC 27.5, 28.5 and 29.0 in its corpus CI.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[
            r#"corpus-pr2761:"VTF Tree Line Facts Tests"/CellF_Walk_RowsShown"#,
            r#"corpus-pr2761:"VTF Tree Line Facts Tests"/CellF_5_Expand"#,
            r#"corpus-pr2761:"VTF Tree Line Facts Tests"/CellF_6_Child"#,
            r#"corpus-pr2761:"VTF Tree Line Facts Tests"/CellF_7_ParentAgain"#,
        ],
        since: "2026-12-25",
    },
}
