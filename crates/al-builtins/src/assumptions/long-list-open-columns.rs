LongListOpenColumns => {
    id: "long-list-open-columns",
    assumed: "The open of a list page whose first window of 20 rows is full and that has a column whose source is a function (of the page or of a page extension; corpus PR 2357 head 836ce9d13, LastOnLongListFnColumnCounts.al Fn_OpenView_20Rows to _60Rows, ExtBase_OpenView_*, FnEdit_OpenEdit_*, ExtEditBase_OpenEdit_*, Fn_LookupVar_41Rows, ExtBase_LookupVar_41Rows, FnEdit_LookupVar_41Rows, ExtEditBase_LookupVar_41Rows, FnEditNoC_OpenEdit_*; LastOnLongListFnColumn.al Fn_Plain_OpenView_25 and _41, Fn_Plain_LookupVar_25 and _41, Fn_Find_OpenView_25 and _41; identical on BC 27.5, 28.5 and 29.0). The page: PageType List, not a tree, not a part, no part on it, with OnAfterGetRecord, in the primary key, ascending, not temporary, no control with StyleExpr, opened by the test with OpenView or OpenEdit, or as a lookup variable (LookupMode(true), RunModal). The rows: with OnAfterGetCurrRecord (OpenView, OpenEdit, lookup variable) or without it (OpenEdit with the blank line only), without OnFindRecord and OnNextRecord, or with both (OpenView, with OnAfterGetCurrRecord, no blank line). The open runs each function column right after the OnAfterGetRecord of each of rows 1 to 20 (`R1;F1;...;R20;F20`), reads row 1 again without a column, and, with OnAfterGetCurrRecord, reads it once more with the column right after it and runs the column once more after OnAfterGetCurrRecord (`R1;R1;F1;C1;F1`; on a find page `R1;N(-1);F(=);R1;F1;C1;F1`); without OnAfterGetCurrRecord the open ends with the row read again and no column (`R20;F20;R1`). Reading a column of the TestPage runs nothing.",
    tests: "No Microsoft test. The cells are those of the partner suite of al-runner issue 6924, measured by the corpus probe on BC 27.5, 28.5 and 29.0 (equal on all three).",
    probe: "Corpus PR 2357 (open, head 836ce9d13), tests/al-language/pages/long-list-open/LastOnLongListFnColumnCounts.al and LastOnLongListFnColumn.al: the `open` observation of each cell.",
    awaiting: Awaiting {
        issues: &[10972, 6924],
        cases: &[r#"corpus-pr2357:"WA T1 Tests""#, r#"corpus-pr2357:"LLR Count Tests""#],
        since: "2026-12-19",
    },
}
