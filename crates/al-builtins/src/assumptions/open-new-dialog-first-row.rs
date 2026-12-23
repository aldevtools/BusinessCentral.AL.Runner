OpenNewDialogFirstRow => {
    id: "open-new-dialog-first-row",
    assumed: "`TestPage.OpenNew()` of a StandardDialog or NavigatePage over a source table that does not say `Editable = false` opens as OpenEdit does, on the stored row Rec's key names when OnOpenPage left it there (also under a filter or with unsaved values, which the page reads again) and else on the first row of its view, whatever `InsertAllowed` and `ModifyAllowed` say, also when OnOpenPage inserted that one row. Flagged: such an open. Not covered: a page of the shapes of open-new-temp-navigate-page-edits-inserted-row (that entry). Marks are not measured: an open whose OnOpenPage left MarkedOnly keeps the new row of OpenNew.",
    tests: "No Microsoft test.",
    probe: "Corpus PR 2511 (open), testpage/open-modes/, \"PAG OMb ByPageType\", \"PAG OMe EmptyAndView\", \"PAG OMn NavigatePageRow\", \"PAG OMr RecRow\". One row that OnOpenPage inserted into a temporary source (table subscribers, TableType Temporary, a part, InsertAllowed or ModifyAllowed false): also a standalone app on a local BC of the 28 series, minor 5.",
    awaiting: Awaiting {
        issues: &[10776],
        cases: &[
            r#"corpus-pr2511:"PAG OMb ByPageType""#,
            r#"corpus-pr2511:"PAG OMe EmptyAndView""#,
            r#"corpus-pr2511:"PAG OMn NavigatePageRow""#,
            r#"corpus-pr2511:"PAG OMr RecRow""#,
        ],
        since: "2026-12-22",
    },
}
