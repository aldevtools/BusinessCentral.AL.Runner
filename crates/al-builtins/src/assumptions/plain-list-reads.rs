PlainListReads => {
    id: "plain-list-reads",
    assumed: "On a top-level List page without parts, page extension or page event subscriber, with a repeater and OnAfterGetRecord, without OnFindRecord and OnNextRecord, over a stored table, no SourceTableView, no filter or mark filter on Rec, in the primary key ascending or an order the test set, and two rows or more that end inside one load. Without OnAfterGetCurrRecord. With an action that has OnAction or a field with OnValidate, and with no write of the table, failed action, SetValue or filter of the test since the last OnAfterGetRecord: the page reads its row once more before an action, and at Close, when its last OnAfterGetRecord was of another row (not after a SetValue or filter of the test with no read since, and at Close, but not before an action, not when the last action wrote a row of the page's table); after an action that wrote no row and left the view alone and Rec holding its stored values it reads from the row also on the first row of the view; a SetCurrentKey or Ascending of the test does not read the first row again, and in another key than the primary key each action that left Rec holding its stored values reads the row once more after its trigger. Ascending with the order the list has reads no row on the first row of the view with nothing to save, and a GoToKey back to the row read last adds no read before an action. BC differs and al-runner keeps its other answer for the action after a failed action, and for Last on a list with OnAfterGetCurrRecord in another key. With OnAfterGetCurrRecord: after the test sets another key than the primary key the row is read once more, and the refresh after an action reads as on a list opened in that key.",
    tests: "No Microsoft test: al-runner issue 11547.",
    probe: "Corpus PR 2807, tests/al-language/testpage/list-read-order/ListReadOrderTests.al.",
    awaiting: Awaiting {
        issues: &[11547],
        cases: &[r#"corpus-pr2807:"TPG LRD Tests""#],
        since: "2026-12-25",
    },
}
