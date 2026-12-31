PageKeepsRowOfControlTrigger => {
    id: "page-keeps-row-of-control-trigger",
    assumed: r#"After OnDrillDown, OnAssistEdit or OnLookup of a control changed Rec (with or without Rec.Modify), the page holds the changed row: a List or Card the test opened with OpenView, without parts, OnAfterGetCurrRecord, OnFindRecord, OnNextRecord, OnQueryClosePage or page event subscribers, no SetValue, no CurrPage.Update asked and the stored row not written after the trigger. First and GoToKey on the first row of a List answer Yes, read nothing and show the change. ModifyAllowed = true: another move, GoToKey of the row from a later row, or Close saves the row again (OnModify runs again, an assigned value is stored); with Editable = false over a table with a Blob field only. ModifyAllowed = false and Editable = false (List): a move drops the change, Close on the row leaves the last error SaveAbort without raising. ModifyAllowed = false on an editable List: Close raises, a move stays and leaves SaveAbort as the last error (Last answers Yes, the others No), and Close after it does not run OnClosePage. An action that stored the row leaves nothing to save there, also with a Blob field. On a list whose ModifyAllowed is false, an OnDrillDown that changed no field of Rec, wrote and loaded no Blob of it and left the stored row as the page read it leaves nothing to save, also when the table has a Blob field."#,
    tests: "None: no Microsoft test run on BC for this rule here.",
    probe: "Corpus PR 3164 (open), pages/control-trigger-row/CrTests.al: DrillDown, AssistEdit, Lookup and an action that change the row, change nothing, delete it or write a Blob, each followed by a move, Read or Close.",
    awaiting: Awaiting {
        issues: &[12761, 12759],
        cases: &[r#"corpus-pr3164:"LT CR Control Row Tests""#],
        since: "2026-12-31",
    },
}
