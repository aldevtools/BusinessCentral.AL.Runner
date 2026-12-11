ListOpenReadsOnEditableExpression => {
    id: "list-open-reads-on-editable-expression",
    assumed: "The open of a Worksheet or a List whose repeater has a control with an Editable expression over the page's variables (opened by TestPage.OpenEdit or OpenView on the first row of a view longer than the window, in its primary key, ascending, without a filter, with OnAfterGetRecord and without OnFindRecord and OnNextRecord) reads past the window: a flat list reads the last row of the window again and up to 20 rows after it right after the read of the row it opens on, then, with OnAfterGetCurrRecord, that row twice more and the trigger; a tree reads the last row of the window again and every row after it after its OnAfterGetCurrRecord. Last after a flat open that stopped after one block reads the last row held again and every row after it, then the last row once more and OnAfterGetCurrRecord (al-vm pages/open_read_on.rs). Refused: a view of exactly one window, and every call but Last, Close and reads of a field after an open that stopped after one block.",
    tests: "No Microsoft test. A partner app's test reads Editable() of a repeater control on a temporary tree Worksheet with OnAfterGetCurrRecord after walking past row 20; before this, al-runner held the first window only and refused that read.",
    probe: "Corpus PR 2147 (open), testpage/RowEditableAfterGetCurrRecord.al codeunit 69899 \"TP RE Agcr Tests\", asserted and green in its CI on every supported major: the `_OpenLog_` and `_WalkLog_` tests log the page triggers of the open, the moves, Last and First on flat and tree pages over 30, 60 and 102 rows, with and without OnAfterGetCurrRecord, stored and temporary, ExpandAll and CollapseAll, OpenEdit and OpenView, and the neighbors without the Editable expression that read the window only (OpenBarePlain, OpenBareList).",
    awaiting: Awaiting {
        issues: &[5808, 10751],
        cases: &[r#"corpus-pr2147:"TP RE Agcr Tests""#],
        since: "2026-12-11",
    },
}
