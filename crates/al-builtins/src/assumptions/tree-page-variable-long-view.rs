TreePageVariableLongView => {
    id: "tree-page-variable-long-view",
    assumed: "A List over a stored table without code, its repeater a tree (ShowAsTree, TreeInitialState = CollapseAll) indented by an Integer page variable that OnAfterGetRecord sets, with that as its only trigger and a part linked by SubPageLink, opened with TestPage.OpenView, over more than 20 rows whose levels are 0,1,1,1,1 repeated: the open, and each Filter.SetFilter on a primary key field that leaves more than 20 rows, reads rows 1 to 20, row 1, then row 20 to the last one. A later Filter.SetFilter to fewer than 20 rows without the row the page stood on reads them once. GoToRecord and Expand(true) read no row; a GoToRecord that answers false for a row hidden under one of the last two rows shown leaves the page on its row and the part on the last row shown (under an earlier row the cells do not tell the last shown row from the one after the parent). Only Filter.SetFilter, GoToRecord, Expand(true), value reads and Close are served after such a read. The number of rows is not bounded: the reads are the same at 49, 50, 51, 60, 70 and 200 rows (and at 25 and 45 on the pinned shape of this tree), one load after the first whatever the count.",
    tests: "No Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 2627 (open), tests/al-language/pages/long-list-open/LongOpenTreeVariable.al (codeunit 59414, VTL Tree Variable Long): the Rows49 to Rows200 tests and TwoGroups_FilterShorterThenLonger, passed on real BC in the corpus CI.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2627:"VTL Tree Variable Long""#],
        since: "2026-12-23",
    },
}
