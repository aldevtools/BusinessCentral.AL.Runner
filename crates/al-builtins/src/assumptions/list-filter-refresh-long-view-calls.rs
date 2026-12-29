ListFilterRefreshLongViewCalls => {
    id: "list-filter-refresh-long-view-calls",
    assumed: "The page of `list-header-filter-new-line` after a refresh that left it on a row, because the view has more rows after that row than its two loads reach (40 rows or more; 39 rows leave it on the new-row line). The page itself declares OnNewRecord and OnAfterGetRecord, with or without OnAfterGetCurrRecord; a page with another set of row triggers, with OnFindRecord or OnNextRecord, or with a row trigger from a page extension or a subscriber is refused. The state holds until a move, New() or a write of the test to the page's table. Visible(), Enabled() and Editable() of a control or an action answer from the page as it stands: no trigger, no move. An action with an OnAction trigger, in a view in the ascending primary key without marks, on a page whose row triggers do not read xRec: the server reads the row the page stands on, when it stood on another row, then reads it once more, and the trigger runs with Rec on that row. When the action leaves the stored fields and the filters of Rec as they were, calls nothing of CurrPage or only CurrPage.Update(false), and writes to the page's table nothing but Insert calls of a Record variable, the page then reads its row once, fills its rows from it as after an action on the line, and stays on it, also when an inserted row sorts before it; with OnAfterGetCurrRecord it reads the row again and runs that trigger. The number of rows the action inserts is not limited; 0 and 1 are measured. Every other call there is refused, and so are an action of another kind and a view that the loads read to its end after the action. A second SetValue there is refused as well.",
    tests: "None in Microsoft's tests; al-runner issue 12135.",
    probe: "Open: corpus pull request 3052, codeunit 87402 \"HLV Property Tests\" in HeaderFilterLongViewPropertyTests.al (64 tests: the property reads with 39, 40, 41 and 55 rows, and a second SetValue to a view without rows) and codeunit 87403 \"HLV Action Tests\" in HeaderFilterLongViewActionTests.al (56 tests: an action that only reads Rec, calls CurrPage.Update(false), or inserts a row that sorts first or last, with and without that call). Not measured: an action that changes, renames or deletes a row, or moves Rec, a call after a move, two or more inserted rows, and other row trigger sets (refused).",
    awaiting: Awaiting {
        issues: &[12135],
        cases: &[
            r#"corpus-pr3052:"HLV Property Tests""#,
            r#"corpus-pr3052:"HLV Action Tests""#,
        ],
        since: "2026-12-29",
    },
}
