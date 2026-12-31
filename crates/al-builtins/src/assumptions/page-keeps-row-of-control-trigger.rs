PageKeepsRowOfControlTrigger => {
    id: "page-keeps-row-of-control-trigger",
    assumed: r#"After OnDrillDown, OnAssistEdit or OnLookup of a control changed Rec (with or without Rec.Modify), TestPage.First on that row, the first row of the list, answers Yes, reads nothing and shows the changed values: a List the test opened with OpenView, over a temporary or a stored table, without parts, with OnAfterGetRecord as its only row trigger and no subscriber to it, no SetValue on the row, no CurrPage.Update asked and no write to a table after the trigger. On a list whose ModifyAllowed is false, an OnDrillDown that changed no field of Rec, wrote and loaded no Blob of it and left the stored row as the page read it leaves nothing to save, also when the table has a Blob field."#,
    tests: "None: no Microsoft test run on BC for this rule here.",
    probe: "Corpus PR 3164 (open), pages/control-trigger-row/CrTests.al: DrillDown, AssistEdit, Lookup and an action that change the row, change nothing, delete it or write a Blob, each followed by a move, Read or Close.",
    awaiting: Awaiting {
        issues: &[12761, 12759],
        cases: &[r#"corpus-pr3164:"LT CR Control Row Tests""#],
        since: "2026-12-31",
    },
}
