TestPageRowReread => {
    id: "testpage-row-reread",
    assumed: "The page reads its current row again (OnFindRecord `=` when declared, OnAfterGetRecord, OnAfterGetCurrRecord): (1) after the built-in View or Edit really changed the mode of a page without a repeater (its parts read their rows too; a part without rows runs OnAfterGetCurrRecord before the page's read), or View that of a page of type List without a card opened for edit; a typed value is saved first, and when the stored row changed under it nothing is saved or read; (2) on a page the test opened or trapped, after the action, the control OnValidate or the table field's OnValidate of another such page or of a modal page changed the stored row it stands on, also of a part. Before that action the typed value of another page is saved when its table has no modify code. A page without a repeater whose row is not in its view any more, or whose OnFindRecord answers another row, closes: OnQueryClosePage and OnClosePage run and the TestPage is not open. With (2) it closes without a read when the row was deleted, and follows a renamed row, with one more OnAfterGetRecord. A list or part keeps the row it showed when that row left the view, was deleted or renamed; View on such a list refuses. An unchanged row, a temporary source and the new line are not read by (2). Expression controls read after (1) are computed as they are then.",
    tests: "No Microsoft test. Two outside repros, al-runner issues 12427 and 12428.",
    probe: "The cells C, S, U, B, L, T, D and F, measured on a local BC, are the tests of corpus PR 3043. The rows of tests/neighbors/testpage-reread (row left the view, deleted, renamed, trapped and modal pages, table OnValidate) were measured on a local BC too.",
    awaiting: Awaiting {
        issues: &[12427, 12428],
        cases: &["no-open-probe:TestPageRowReread"],
        since: "2026-12-29",
    },
}
