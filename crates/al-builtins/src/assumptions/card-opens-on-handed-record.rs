CardOpensOnHandedRecord => {
    id: "card-opens-on-handed-record",
    assumed: "A Card that AL code opens with Page.Run, Page.RunModal or a Page variable (Run, RunModal, or Run caught by TestPage.Trap()), given a record, a view or neither, opens from the row Rec stood on when OnOpenPage started, whatever OnOpenPage did to Rec; that row's key is blank where no record was given and no earlier RunModal of the variable left a row. Where the page's source has a row with that primary key after OnOpenPage, in the view OnOpenPage left or not, the page opens on that row where the view shows it, else on the next or previous row, found from that row's key values over a temporary source and from the values Rec had over a stored one. Where no row has the key, Rec stays as OnOpenPage left it. Where both rows are the same and the page has no OnFindRecord, the page opens as it did before this rule and that row does not name the entry. SetRecord hands a Card the field values of its record only: no filters of any group, no key, no order without a key and no descending order, of the record or of one field (SetAscending). The view of SetTableView stays. A Run that a Trap() caught leaves the variable without its record and its view: its next run has neither, and a SetRecord before that run finds no view. Where the view hides the row and the page has OnFindRecord, the trigger is asked `=` and, after a no, `=><`: the row the page shows is measured, the order of these calls is not. Where a record was given and the trigger answers no to `=`: refused where the view shows the row and the page's SourceTableView has no filter, where the trigger moved Rec or changed its key or order, and where it answers no to `=><` too. Where it answers yes, the page opens on the row the trigger left Rec on. In lookup mode or not, with OnFindRecord and OnNextRecord or without, run modally over any source and with Run over a stored one: Run over a temporary source (SourceTableTemporary or TableType = Temporary) keeps OnOpenPage's row, and one that shows the form a RunModal left is refused where OnOpenPage moved Rec, or where Rec is in another key than the primary key and the view hides the row. Not for a page that a TestPage opened (OpenEdit, OpenView, OpenNew), a part, an action's run, a lookup of a field with a TableRelation, the page of a DrillDownPageId that no Trap() took, and a Rec with MarkedOnly on after OnOpenPage. Where no record was given, not for a Rec that OnInit or a procedure of the page placed, not for a later run of a variable whose earlier RunModal left Rec on a row with a key that is not blank, and not for a page with OnFindRecord whose view hides the row, or whose trigger finds no row for `=` where the view shows it: that trigger has then been asked `=` once, which it was not before this rule, and Rec is put back as OnOpenPage left it. Not what the page reads of the marks of a record given with MarkedOnly off, and not what any call other than SetRecord (GetRecord, SetTableView, a procedure of the page) finds on the variable after a trapped Run. All of these stay as before this rule.",
    tests: "No Microsoft test. al-runner issue 11561; corpus PR 2701, pages/page-variable-runs.",
    probe: "Corpus PR 2701 (open), pages/page-variable-runs.",
    awaiting: Awaiting {
        issues: &[11561],
        cases: &[
            r#"corpus-pr2701:"PVH Handed ST Tests""#,
            r#"corpus-pr2701:"PVH Handed TT Tests""#,
            r#"corpus-pr2701:"PVH Handed S Tests""#,
            r#"corpus-pr2701:"PVW S Tests""#,
            r#"corpus-pr2701:"PVW SF Tests""#,
            r#"corpus-pr2701:"PVW SN Tests""#,
            r#"corpus-pr2701:"PVW SB Tests""#,
            r#"corpus-pr2701:"PVW ST Tests""#,
            r#"corpus-pr2701:"PVW STF Tests""#,
            r#"corpus-pr2701:"PVW STN Tests""#,
            r#"corpus-pr2701:"PVW STB Tests""#,
        ],
        since: "2026-12-25",
    },
}
