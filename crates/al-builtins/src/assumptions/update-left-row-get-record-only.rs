UpdateLeftRowGetRecordOnly => {
    id: "update-left-row-get-record-only",
    assumed: "On a Worksheet that declares OnAfterGetRecord and none of OnAfterGetCurrRecord, OnNewRecord, OnFindRecord and OnNextRecord, with no part, opened by the test with OpenEdit over a table, or run in a lookup RunModal over a temporary table whose rows the caller handed over before the run: when the OnValidate of a control bound to a page variable (no SaveRecord, no record call that moves Rec, no field of Rec assigned, nothing written to the store) sets one single-value filter in filter group 0 on a field outside the primary key and calls CurrPage.Update(false) or CurrPage.Update(true), and the filter leaves the row the page stands on, the page reads the view from the row as a page with both row triggers does (the rows after the row it settles on, then back to the first), and stands on the next row of the new view, else the one before it; a kept row stays. Only when the new view holds a row. Any other page of this kind keeps the refresh it had.",
    tests: "None: an outside tester's suite reaches it (al-runner issue 6924); partner suites do not count.",
    probe: "Written, open: corpus pull request 2408 (branch probe-rz-temp-ws-update, head ec97b44d7), cells RTU_TempGetRec_* and RTU_DbGetRec_* in codeunit 88920 \"LT RZ Update From Validate\", measured on BC 27.5, 28.5 and 29.0 alike.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr2408:"LT RZ Update From Validate""#],
        since: "2026-12-20",
    },
}
