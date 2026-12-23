OpenNewDialogFirstRow => {
    id: "open-new-dialog-first-row",
    assumed: "`TestPage.OpenNew()` of a StandardDialog or NavigatePage over a source table that does not say `Editable = false` opens as OpenEdit does, on the first row of its view, whatever `InsertAllowed` and `ModifyAllowed` say, also when OnOpenPage inserted that one row. Flagged: such an open. Not covered: a page of the shapes of open-new-temp-navigate-page-edits-inserted-row (that entry), and an open whose OnOpenPage left Rec on a stored row of a view with several rows (it keeps the new row of OpenNew).",
    tests: "No Microsoft test.",
    probe: "Corpus PR 2511 (open), testpage/open-modes/, \"PAG OMb ByPageType\", \"PAG OMe EmptyAndView\". One row that OnOpenPage inserted into a temporary source (table subscribers, TableType Temporary, a part, InsertAllowed or ModifyAllowed false): also a standalone app on a local BC of the 28 series, minor 5.",
    awaiting: Awaiting {
        issues: &[10776],
        cases: &[
            r#"corpus-pr2511:"PAG OMb ByPageType""#,
            r#"corpus-pr2511:"PAG OMe EmptyAndView""#,
        ],
        since: "2026-12-22",
    },
}
