PlainListReads => {
    id: "plain-list-reads",
    assumed: "On a top-level List page without parts with OnAfterGetRecord, without OnFindRecord and OnNextRecord, over a stored table, no SourceTableView, no filter or mark filter on Rec, in the primary key ascending or an order the test set, and two rows or more that end inside one load: without OnAfterGetCurrRecord, an action reads the row and then the rows from it also on the first row of the view; after a Last() or Next() that ran no trigger the action reads the row once more first, and Close does too after such an action; whatever the action does; after the test changes the key or the order, with no move before or after it, the first row is not read again, the next action reads the row once more first, and in another key than the primary key once more after its trigger. With OnAfterGetCurrRecord, after the test sets another key than the primary key the row is read once more, and the refresh after an action reads as on a list opened in that key. Moves after such a sort, and what follows them, are not covered.",
    tests: "No Microsoft test: al-runner issue 11547.",
    probe: "Corpus PR 2807, tests/al-language/testpage/list-read-order/ListReadOrderTests.al.",
    awaiting: Awaiting {
        issues: &[11547],
        cases: &[r#"corpus-pr2807:"TPG LRD Tests""#],
        since: "2026-12-25",
    },
}
