CloseInActionRestoresRow => {
    id: "close-in-action-restores-row",
    assumed: "`CurrPage.Close()` in an action of a top-level list puts the row and view the list showed back into `Rec`, whatever the action did to `Rec`: the field values the action started with, the filters of group 0, the sort key and its direction. Marks, MarkedOnly, the filter group and the filters of other groups stay. OnQueryClosePage and OnClosePage see the restored row. When the action left another primary key, the shown row is read first and OnAfterGetRecord runs on the stored values; the restored values are the ones from the start of the action. After the action the client reads the row from the table once more. Measured: a List (also not editable, also with a temporary source) and a Worksheet, any of OnAfterGetRecord, OnAfterGetCurrRecord, OnQueryClosePage and OnClosePage, OpenView, OpenEdit, `Page.RunModal` and a lookup, the move by Next, Get, FindLast or a filter, a row not in the table, an unsaved change, a modify of the moved-to or the shown row, `CurrPage.Update(false)`. A close that OnQueryClosePage refuses, or raises an error in, is refused. Every other page (OnFindRecord, OnNextRecord, a page extension, a subscriber, a part, a tree, another page type, SetAscending, OpenNew, a filter the test set, SaveRecord or Update saving in the action, a second close, a shown row no longer stored) keeps main's path (`pages/close_in_action.rs`).",
    tests: "No Microsoft test.",
    probe: "Corpus PR 2589 (merged, not yet pinned), testpage/close-after-move, \"TPG CAM Tests\".",
    awaiting: Awaiting {
        issues: &[11249],
        cases: &[
            r#"corpus-pr2589:"TPG CAM Tests"/Page_CloseInAction_Agr_Walk_ShownRowBack"#,
        ],
        since: "2026-12-23",
    },
}
