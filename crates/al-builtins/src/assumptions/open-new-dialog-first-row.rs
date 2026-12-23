OpenNewDialogFirstRow => {
    id: "open-new-dialog-first-row",
    assumed: "`TestPage.OpenNew()` of a StandardDialog or NavigatePage over a source table that does not say `Editable = false` opens as OpenEdit does, on the stored row Rec's key names when OnOpenPage left it there (also under a filter or with unsaved values, which the page reads again) and else on the first row of its view, with `InsertAllowed` and `ModifyAllowed` absent or a literal, also when OnOpenPage inserted that one row. With `ModifyAllowed = false` the fields of that row read not editable, a SetValue is accepted and Close raises `Page cannot be saved.`. Over a view that holds no row, such a dialog without a repeater lands once on a blank record however it is opened (the test's OpenNew, OpenEdit and OpenView, Page.Run under a Trap, RunModal under a handler; a filter, a temporary source, a part and DelayedInsert change nothing; no marks on Rec and no record handed over): OnNewRecord runs, the fields read not editable and a SetValue raises `The row does not exist on the TestPage.`; a dialog that is not editable as a whole runs no OnNewRecord. An `Error` of that OnNewRecord, of a page extension's or of a subscriber of OnNewRecordEvent is held: the open succeeds, the text is the last error, the page caption and Editable read, and a control on a page variable reads what it showed before the landing. A TestField of the page's own OnNewRecord under RunModal raises the TestField error; on the other routes the error is raised as the open's error (not what BC does: it ends the test). A StandardDialog with a repeater on a stored row of an unfiltered view shows the data caption behind its caption. Flagged: such an OpenNew, and the blank record of an editable dialog. Not covered: a page of the shapes of open-new-temp-navigate-page-edits-inserted-row (that entry). Marks are not measured: an open whose OnOpenPage left MarkedOnly keeps the new row of OpenNew.",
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
