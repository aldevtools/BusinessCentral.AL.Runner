PartOpenRowsBeforeFirst => {
    id: "part-open-rows-before-first",
    assumed: "The first read of a ListPart with OnFindRecord, OnNextRecord and OnAfterGetRecord but no OnAfterGetCurrRecord, on a Card, Document, ListPlus or List host that is not opened new or in lookup mode, in an ascending view (any key and filters: the client asks the part's own triggers), whose view ends inside the first window and has rows before the row that read starts on (its Rec stood on a row when its first OnFindRecord was asked, set after its OnOpenPage, so by its host) and at most 20 rows in all: after the open read the client steps back with OnNextRecord(-1), reading each row, until that answers 0; the cursor stays on the row read first and the rows held start at the first row of the view (al-vm pages/rows.rs `read_rows_before_the_first`). Previous on that first row then answers false without reading (al-vm pages/part_filled_before_read.rs). At the close the cursor row of each such part (one or two, the second first) is read before the close triggers: by the test's Close() on a page that is not modal, at the end of a handler that left the page open, and by OK. Refused: Rec positioned by an OnOpenPage or only by the OnFindRecord, more than 20 rows in all, a later open read of the part that has rows before, a row set by the open (temporary Worksheet), a descending view, a part with only one of OnFindRecord and OnNextRecord, another host kind, a host that is itself a part, a close by Close() on a modal page, by another action or from AL, three such parts, a hidden one, a changed row or a Rec moved off the cursor row in one, the close after a page handler error.",
    tests: "No Microsoft test. The repro of al-runner issue 12634 passes on real BC.",
    probe: "Corpus PR 3127 (merged, not at the pin yet), pages/parts/PartHostFilledOpenTests.al, codeunit 68822 \"PHF Part Open Tests\": the same trigger log on every version the corpus runs for a part filled by its host, with 1, 2, 18 and 19 rows before (and rows after the start row; 27 and 29 rows before stop 20 rows back and are refused), hosts Card, Document, ListPlus, List (FactBox) and linked Card, routes OpenView, OpenEdit, Trap and RunModal, over a temporary and a stored table, with and without inserts allowed, with First, Next, Previous, Last, GoToKey and Close after the open. Corpus PR 3146 (open), the close cells of the same codeunit: 3 and 18 rows after, two parts, host and part close triggers, OK, Page.Run handlers, and what BC does at the closes refused here.",
    awaiting: Awaiting {
        issues: &[12634],
        cases: &[
            r#"corpus-pr3127:"PHF Part Open Tests""#,
            r#"corpus-pr3146:"PHF Part Open Tests""#,
        ],
        since: "2026-12-31",
    },
}
