RowAfterUpdate => {
    id: "row-after-update",
    assumed: "A top-level page of PageType List or NavigatePage, opened with OpenView, over an own stored table or the virtual Field table, with no part, no page extension and no event subscriber, that declares exactly OnOpenPage, or OnOpenPage and OnAfterGetCurrRecord, and shows a stored row with nothing pending. An action changes Rec's filters (all in filter group 0, primary key ascending) or its primary key fields, leaves the other fields as they were, and calls CurrPage.Update(false) or CurrPage.Update(true). Update(true) drops the assigned key and keeps the row shown. The page then shows: the blank row when the view has no row (Next and Previous answer false, no OnAfterGetCurrRecord); else the row it showed when it and Rec's key are both in the view, the row of Rec's key when only that is in the view, and when Rec's key names no row of the view the first row after it, else the last row; OnAfterGetCurrRecord runs once on that row and nothing is saved. Rec in the action keeps the assigned key after Update(false). Every other page, mode (OpenEdit is not measured), trigger set, filter group or table keeps the runner's refresh as before; Update(true) over the Field table with an unchanged key on a page without OnAfterGetCurrRecord raises 'The Field table is read-only.' and stops the action (rule R8; why only without the trigger is not measured).",
    tests: "No Microsoft test. al-runner issues 10563 and 10564 (outside reporter's repro, with the probe).",
    probe: "Open corpus pull request 2096, RowUpdateRowNavOpen.al, RowUpdateFieldNavOpen.al, the Modal, List and Trigger files, 90 tests, identical on BC 27.5, 28.5 and 29.0 (rules R1 to R7).",
    awaiting: Awaiting {
        issues: &[10563, 10564],
        cases: &[],
        since: "2026-12-10",
    },
}
