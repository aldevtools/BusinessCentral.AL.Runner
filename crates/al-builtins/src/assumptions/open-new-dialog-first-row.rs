OpenNewDialogFirstRow => {
    id: "open-new-dialog-first-row",
    assumed: "`TestPage.OpenNew()` of a StandardDialog or NavigatePage over a source table that does not say `Editable = false` opens as OpenEdit does, on the stored row Rec's key names when OnOpenPage left it there (also under a filter or with unsaved values, which the page reads again) and else on the first row of its view, with `InsertAllowed` and `ModifyAllowed` absent or a literal, also when OnOpenPage inserted that one row. With `ModifyAllowed = false` the fields of that row read not editable, a SetValue is accepted and Close raises `Page cannot be saved.`. Over a view that holds no row (a database table, no filter and no marks on Rec), the test's OpenNew and OpenEdit of such a dialog land once on a blank record: OnNewRecord runs, the fields read not editable and a SetValue raises `The row does not exist on the TestPage.`; a dialog that is not editable as a whole runs no OnNewRecord. Flagged: such an OpenNew, and the blank record of an editable dialog. Not covered: a page of the shapes of open-new-temp-navigate-page-edits-inserted-row (that entry). Marks are not measured: an open whose OnOpenPage left MarkedOnly keeps the new row of OpenNew.",
    tests: "No Microsoft test.",
    probe: "Corpus PR 2511 (open), testpage/open-modes/, \"PAG OMb ByPageType\", \"PAG OMe EmptyAndView\", \"PAG OMn NavigatePageRow\", \"PAG OMr RecRow\". The view without a row: corpus PR 2550 (open), testpage/open-modes/, the Empty_* cells. One row that OnOpenPage inserted into a temporary source (table subscribers, TableType Temporary, a part, InsertAllowed or ModifyAllowed false): also a standalone app on a local BC of the 28 series, minor 5.",
    awaiting: Awaiting {
        issues: &[10776],
        cases: &[
            r#"corpus-pr2511:"PAG OMb ByPageType""#,
            r#"corpus-pr2511:"PAG OMe EmptyAndView""#,
            r#"corpus-pr2511:"PAG OMn NavigatePageRow""#,
            r#"corpus-pr2511:"PAG OMr RecRow""#,
            r#"corpus-pr2550:"PAG OMx DialogViewReuse""#,
        ],
        since: "2026-12-22",
    },
}
