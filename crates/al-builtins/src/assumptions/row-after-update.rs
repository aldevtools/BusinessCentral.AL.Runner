RowAfterUpdate => {
    id: "row-after-update",
    assumed: "A top-level page of PageType List or NavigatePage, opened with OpenView, OpenEdit or run modal, over an own stored table or the virtual Field table, with no part, no page extension and no event subscriber, that declares exactly OnOpenPage, or OnOpenPage and OnAfterGetCurrRecord, and shows a stored row with nothing pending. An action changes Rec's filters (all in filter group 0, primary key ascending) or its primary key fields, leaves the other fields as they were, and calls CurrPage.Update(false) or CurrPage.Update(true). Update(true) drops the assigned key and keeps the row shown. The page then shows: the blank row when the view has no row (Next and Previous answer false, no OnAfterGetCurrRecord); else the row it showed when it and Rec's key are both in the view, the row of Rec's key when only that is in the view, and when Rec's key names no row of the view the first row after it, else the last row; OnAfterGetCurrRecord runs once on that row and nothing is saved. Rec in the action keeps the assigned key after Update(false). Whole-row copy (R9, RowUpdateWholePlain.al): on a page with no row trigger at all, over an own stored table, with no filter, `Rec := Other` (the SystemId copied) moves the page to Other's row with Update(false) and with no Update, Update(true) shows the old row and drops the key (R10, R11); another key with other fields changed (m4, m6) keeps the row and saves nothing; a name edit with the key kept and no Update, after OpenView, saves nothing (R12). TransferFields(Other, true), a filter with a whole-row copy, the Field table with a whole-row copy, a page with a row trigger, a Card or a Worksheet: main's path (refused as before). Every other page, trigger set, filter group or table keeps the runner's refresh as before; Update(true) over the Field table with an unchanged key on a page without OnAfterGetCurrRecord raises 'The Field table is read-only.' and stops the action (rule R8; why only without the trigger is not measured).",
    tests: "No Microsoft test. al-runner issue 10627 (issues 10563 and 10564, combined) (outside reporter's repro, with the probe).",
    probe: "Open corpus pull request 2096, RowUpdateRowNavOpen.al, RowUpdateFieldNavOpen.al, the Modal, List and Trigger files, 90 tests, identical on the latest minor of majors 27, 28 and 29 (rules R1 to R7) and, at head 8a6ad8412, RowUpdateWholePlain.al and RowUpdateRowEditOpenEdit.al (rules R9 to R13).",
    awaiting: Awaiting {
        issues: &[10627],
        cases: &[
            r#"corpus-pr2096:"PGU FieldList Open""#,
            r#"corpus-pr2096:"PGU FieldNav Modal""#,
            r#"corpus-pr2096:"PGU FieldNav Open""#,
            r#"corpus-pr2096:"PGU FieldTrig Open""#,
            r#"corpus-pr2096:"PGU RowEdit Open""#,
            r#"corpus-pr2096:"PGU RowEdit OpenEdit""#,
            r#"corpus-pr2096:"PGU RowList Open""#,
            r#"corpus-pr2096:"PGU RowNav Modal""#,
            r#"corpus-pr2096:"PGU RowNav Open""#,
            r#"corpus-pr2096:"PGU RowTrig Open""#,
            r#"corpus-pr2096:"PGU Whole Plain Test""#,
        ],
        since: "2026-12-10",
    },
}
