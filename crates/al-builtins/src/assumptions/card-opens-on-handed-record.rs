CardOpensOnHandedRecord => {
    id: "card-opens-on-handed-record",
    assumed: "A Card given a record (SetRecord on its variable, or the record of Page.Run or Page.RunModal) whose OnOpenPage leaves Rec on another primary key opens on the given record's row, where the page's source has that row after OnOpenPage. Over a stored source for Run and RunModal; over a temporary one (SourceTableTemporary or TableType = Temporary) for RunModal only: Run stays on OnOpenPage's row, as does a key no row has. Without filters and in the primary key, without OnFindRecord and OnNextRecord, not in lookup mode, not as a part, not with TestPage.Trap() and not from an action.",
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
