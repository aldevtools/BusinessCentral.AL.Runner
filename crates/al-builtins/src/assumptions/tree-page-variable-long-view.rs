TreePageVariableLongView => {
    id: "tree-page-variable-long-view",
    assumed: "Two shapes of a List over a stored table without code, its repeater a tree (ShowAsTree, TreeInitialState = CollapseAll) indented by an Integer page variable that OnAfterGetRecord sets, with that as its only trigger and a part linked by SubPageLink, opened with TestPage.OpenView, over more than 20 rows whose levels are 0,1,1,1,1 repeated: the open, and each Filter.SetFilter on a primary key field that leaves more than 20 rows, reads rows 1 to 20, row 1, then row 20 to the last one. A later Filter.SetFilter to fewer than 20 rows without the row the page stood on reads them once. GoToRecord and Expand(true) read no row; a GoToRecord that answers false for a row hidden under a collapsed parent leaves the page on its row and the part on the last row shown. Only Filter.SetFilter, GoToRecord, Expand(true), value reads and Close are served after such a read. The number of rows is not bounded: the reads are the same at 49, 50, 51, 60, 70 and 200 rows (and at 25 and 45 on the pinned shape of this tree), one load after the first whatever the count. Second shape, a page on which a column has a StyleExpr naming a page variable: the triggers OnAfterGetRecord and OnAfterGetCurrRecord, one part without SubPageLink, Editable, InsertAllowed, ModifyAllowed and DeleteAllowed not true, a SourceTableView that only sorts, further columns and AccessByPermission free. The open and each filter read the same rows as the first shape, but only after OnAfterGetCurrRecord and the part procedure it calls; a shorter view after a filter is read as any filtered list reads it; besides the calls above it serves First and Next. The source table of this second shape may declare code: the open and a filter run none of it. Measured with a table with code by corpus PR 2761, CellF_1_Open to CellF_3_FilterCode.",
    tests: "No Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 2627 (merged, not yet in the pinned corpus), tests/al-language/pages/long-list-open/LongOpenTreeVariable.al (codeunit 59414, VTL Tree Variable Long): the Rows49 to Rows200 tests and TwoGroups_FilterShorterThenLonger; LongOpenTreePageFacts.al at 026c7d4dcb, cells A, B, E2 and the walk, for the second shape. All passed on real BC in the corpus CI. The table with code: corpus PR 2761 (merged, not yet in the pinned corpus), LongOpenTreeLineFacts.al, cells F_1 to F_3, passed on BC 27.5, 28.5 and 29.0.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[
            r#"corpus-pr2627:"VTL Tree Variable Long""#,
            r#"corpus-pr2761:"VTF Tree Line Facts Tests"/CellF_1_Open"#,
            r#"corpus-pr2761:"VTF Tree Line Facts Tests"/CellF_2_FilterEnum"#,
            r#"corpus-pr2761:"VTF Tree Line Facts Tests"/CellF_3_FilterCode"#,
        ],
        since: "2026-12-23",
    },
}
