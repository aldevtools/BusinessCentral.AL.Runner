ListHeaderFilterNewLine => {
    id: "list-header-filter-new-line",
    assumed: "On a List page (DelayedInsert, no AutoSplitKey, over a database table, opened by the test with OpenEdit on an empty view, no part, no OnFindRecord or OnNextRecord) that declares OnAfterGetCurrRecord alone, or OnAfterGetRecord alone, or OnAfterGetRecord with OnNewRecord, or all three, standing on its untouched new-row line: when the OnValidate of a header control bound to a page variable changes only the filters (each one value on a field outside the primary key) and calls CurrPage.Update(false), and the new view has no rows, the page shows the new-row line twice. An action on the untouched line the page then shows (also when the new view has rows, up to one load) reads the blank Rec with OnAfterGetRecord before its trigger when the view has rows. After a trigger that leaves Rec and its filters alone and stores nothing, or rows that sort after the last row of the view, with or without CurrPage.Update(false), the client reads the first row once when the view had rows before the action, then the rows as when the page opens, then shows the new-row line once; without rows it shows the line twice.",
    tests: "None in Microsoft's tests; al-runner issue 11888.",
    probe: "Open: corpus pull request 2830, codeunit 80990 \"HFA Tests\" in HeaderFilterThenActionTests.al. Its 66 cells were observed on one Business Central container of the 28 series, minor 5. The line with rows after the header control alone is pinned (codeunit 78862, QV_Edit_*). Still to measure: rows that sort first, a view longer than one load, SaveRecord or Update(true) in the action, other row triggers.",
    awaiting: Awaiting {
        issues: &[11888],
        cases: &[r#"corpus-pr2830:"HFA Tests""#],
        since: "2026-12-25",
    },
}
