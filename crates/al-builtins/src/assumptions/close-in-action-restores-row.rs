CloseInActionRestoresRow => {
    id: "close-in-action-restores-row",
    assumed: "`CurrPage.Close()` in an action of a top-level list puts the row and view the list showed back into `Rec`, whatever the action did to `Rec`: the field values the action started with, the filters of group 0, the sort key and its direction. Marks, MarkedOnly, the filter group and the filters of other groups stay. OnQueryClosePage and OnClosePage see the restored row. When the action left another primary key, the shown row is read first and OnAfterGetRecord runs on the stored values; the restored values are the ones from the start of the action. After the action the client reads the row from the table once more. Measured: a List (also not editable, also with a temporary source) and a Worksheet, any of OnAfterGetRecord, OnAfterGetCurrRecord, OnQueryClosePage and OnClosePage, OpenView, OpenEdit, `Page.RunModal` and a lookup, the move by Next, Get, FindLast or a filter, a row not in the table, a sort set by the test, a SourceTableView, a FlowField, `Page.Run`, code and an error after the close, an unsaved change, a modify of the moved-to or the shown row, `CurrPage.Update(false)`. A close that OnQueryClosePage refuses is refused. One it raises an error in, on the routes OpenView, OpenEdit, the View action and `Page.RunModal`, leaves the page open and is asked again after the action; another error keeps it open. `true` of that second query closes the page and `false` leaves it open. What the action does to Rec after the close stays, and the read after the action is of that row. When Rec is in no row, on those routes, unfiltered in the ascending primary key (cleared or temporary: without OnAfterGetCurrRecord): the row at its key or after it, else before it; no read for an empty table, a temporary source or a cleared Rec. On any other route or view a Rec in no row keeps the read it had, and is refused where the action left another primary key before the close on a page without both row triggers. Every other page (OnFindRecord, OnNextRecord, a page extension, a subscriber, a part, a tree, another page type, SetAscending, OpenNew, a filter the test set, SaveRecord or Update saving in the action, a second close, a shown row no longer stored; for the error and the gone Rec also a lookup and `Page.Run`) keeps main's path (`pages/close_in_action.rs`).",
    tests: "No Microsoft test.",
    probe: "Corpus PRs 2589 (merged, not yet pinned) and 2643 and 2679 (merged, not yet pinned) and 2746 (open), testpage/close-after-move, \"TPG CAM Tests\", \"TPG CAM More Tests\" and \"TPG CAM Q Tests\".",
    awaiting: Awaiting {
        issues: &[11249],
        cases: &[
            r#"corpus-pr2589:"TPG CAM Tests"/Page_CloseInAction_Agr_Walk_ShownRowBack"#,
            r#"corpus-pr2643:"TPG CAM More Tests"/Page_CloseInAction_MoreErr_CloseOnly_PageStaysOpen"#,
            r#"corpus-pr2679:"TPG CAM More Tests"/Page_CloseInAction_OnceTrue_Walk_ClosedBySecondQuery"#,
            r#"corpus-pr2746:"TPG CAM Q Tests"/Page_CloseInAction_EdYes_CloseOnly_Edit_ClosedBySecondQuery"#,
        ],
        since: "2026-12-23",
    },
}
