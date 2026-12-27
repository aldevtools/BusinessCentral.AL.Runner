TempWorksheetRefillReadOrder => {
    id: "temp-worksheet-refill-read-order",
    assumed: "A top-level Worksheet over a temporary table with no filter, in its primary key, without OnFindRecord and OnNextRecord. (1) Empty at the open, on a page without parts, filled by a control's OnValidate that runs CurrPage.Update, before any test move, with no more rows than a window: the page shows Rec's row; the client reads from that row to the end, that row again when it moved, the rows before it, then the row twice and OnAfterGetCurrRecord, without that trigger it ends before those two (issue 12186). (2) With OnAfterGetRecord and no OnAfterGetCurrRecord, an action started on a later row reached by Next reads that row twice before its trigger, whatever the trigger then does. Evidence: issue 12186's repro and the cells of corpus pull request 2947 on BC 27.5, 28.5 and 29.0.",
    tests: "Partner repros only (issues 12186, 12187).",
    probe: "none: measured, waits for the pin.",
    awaiting: Awaiting { issues: &[12186, 12187], cases: &[r#"corpus-pr2947:"PGWR Empty AGR Tests""#, r#"corpus-pr2947:"PGWR Empty AGCR Tests""#, r#"corpus-pr2947:"PGWR Empty BOTH Tests""#, r#"corpus-pr2947:"PGWR Empty NONE Tests""#, r#"corpus-pr2947:"PGWR Empty BARE Tests""#, r#"corpus-pr2947:"PGWR Gone AGR Tests""#], since: "2026-12-27" },
}
