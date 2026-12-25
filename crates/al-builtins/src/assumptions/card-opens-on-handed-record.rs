CardOpensOnHandedRecord => {
    id: "card-opens-on-handed-record",
    assumed: "A Card given a record or a view (SetRecord or SetTableView on its variable, or the record of Page.Run or Page.RunModal) opens from the row Rec stood on when OnOpenPage started, whatever OnOpenPage did to Rec. Where the page's source has a row with that primary key, in the view OnOpenPage left or not, it opens on that row where the view shows it, else on the next or previous row, found from that row's key values over a temporary source and from the values Rec had over a stored one. Where no row has the key, Rec stays as OnOpenPage left it. Where that next or previous row is the row OnOpenPage left Rec on, the page opens as it did before this rule and the entry is not named. SetRecord hands a Card neither the filters of its record nor its ascending sorting by a declared key of the table (SetCurrentKey). A descending sorting (Ascending(false), SetAscending(Field, false)) and an order of fields that no key starts with are not measured: the Card keeps them. Run modally over any source and with Page.Run over a stored one: Run over a temporary one (SourceTableTemporary or TableType = Temporary) keeps OnOpenPage's row, and one that shows the form a RunModal left is refused where this rule would change the row. Without OnFindRecord and OnNextRecord, not in lookup mode, not as a part, not with TestPage.Trap(), not from an action and not with marked records only.",
    tests: "No Microsoft test. al-runner issue 11561; corpus PR 2701, pages/page-variable-runs.",
    probe: "Corpus PR 2701 (open), pages/page-variable-runs.",
    awaiting: Awaiting {
        issues: &[11561],
        cases: &[
            r#"corpus-pr2701:"PVH Handed ST Tests""#,
            r#"corpus-pr2701:"PVH Handed TT Tests""#,
            r#"corpus-pr2701:"PVH Handed S Tests""#,
        ],
        since: "2026-12-25",
    },
}
