PostLeftOtherKeyOnNewLine => {
    id: "post-left-other-key-on-new-line",
    assumed: "A Worksheet with the new-row line (AutoSplitKey, DelayedInsert), filtered to one batch in filter group 2, whose action deleted its only row and left Rec, with CurrPage.Update(false), on a primary key no row has, runs as when the action only deleted the row (corpus:\"LT PnG Refresh\"/QL_Jnl_SheetFG2_DeleteWithUpdate_OnlyRow): OnAfterGetRecord of the deleted row, then OnNewRecord and OnAfterGetCurrRecord on the blank line three times (`R:10000;N:0;C:0;N:0;C:0;N:0;C:0;`). Built only for the reporter's page (under any object and variable names: the repro's and the probe's names give the same answer), one row shown before, no other row in the table and no subscriber of the page; the test only closes the page after the Post.",
    tests: "No Microsoft test: al-runner issue 7821 (the reporter's real-BC run of NewRowPageOpenedWithPageRun and NewRowPageOpenedWithOpenEdit on real BC).",
    probe: "testpage/R7821JournalPostNewLine.al: the repro's page with one, two and three rows, opened with OpenEdit and with Page.Run, on every supported major.",
    awaiting: Awaiting {
        issues: &[7821],
        cases: &[r#"corpus-pr1333:"TP R7821 Tests""#],
        since: "2026-11-12",
    },
}
