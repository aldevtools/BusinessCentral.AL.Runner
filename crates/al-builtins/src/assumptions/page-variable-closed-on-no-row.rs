PageVariableClosedOnNoRow => {
    id: "page-variable-closed-on-no-row",
    assumed: "A page variable runs modally a Worksheet with InsertAllowed and DeleteAllowed false after LookupMode(true), or a List with Editable false over a source table that is not temporary, and the page shows no row. No OnAfterGetCurrRecord trigger of the page or a page extension and no OnAfterGetCurrRecordEvent subscriber runs for it. Invoking OK of the worksheet finds no such action. After a TestPage handler closed the page, CurrPage.SetSelectionFilter run through the variable, into a record without filters or marks, gives the filter on the blank key and a count of 0, with MarkedOnly off (al-vm pages/closed_on_no_row.rs). Flagged: the two answers. Other page types and properties keep their refusal.",
    tests: "Observed on a local BC, 28 series minor 5, with a standalone app (16 cells: no rows, a TestPage filter, SetTableView, rows deleted by an action). An outside reporter measured the same selection on an empty table (al-runner issue 10579).",
    probe: "Corpus PR 2677 (open), tests/al-language/pages/lookup-no-row/LookupNoRowClose.al. Corpus PR 2571 (merged, not yet in the pin) measures the worksheet OK after a header OnValidate moved the filters.",
    awaiting: Awaiting {
        issues: &[10579, 11480],
        cases: &[r#"corpus-pr2677:"LT NR Tests""#],
        since: "2026-12-24",
    },
}
