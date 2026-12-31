TestfilterFindTempListViewOrRecCopy => {
    id: "testfilter-find-temp-list-view-or-rec-copy",
    assumed: "The List of assumption testfilter-find-temp-list-lands-at-start is asked OnFindRecord('-') after TestPage.Filter.SetFilter also when it has a SourceTableView that only names the primary key in sorting, or when its OnAfterGetRecord hands Rec by value to a codeunit procedure that only reads its fields (al-vm pages/filter.rs, find_temp_list_lands_at_start). As it opens it reads its rows as temp-list-opens-from-rec does. Every other view, and Rec handed by var, keeps '=><'.",
    tests: "No Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 3082 (merged, not yet pinned), tests/al-language/pages/list-key-navigation/GvTempFindListViewAndRecCallFilter.al, codeunit \"LT GV GoTo After Filter Tests\": the View_*, Call_* and Both_* cells with no, one, two and 25 matching rows, and corpus PR 3149 (open), its *_45Rows_* cells (Rec on row 1, 23 and 45 of 45, moves past the rows held, also a non-temporary parameter); the SetFilter of its Log_* cells (a Rec field read before the Find; their open matches) and the GoToRecord of its 25-row cells (past a full window) are not served.",
    awaiting: Awaiting {
        issues: &[12535],
        cases: &[
            r#"corpus-pr3082:"LT GV GoTo After Filter Tests""#,
            r#"corpus-pr3149:"LT GV GoTo After Filter Tests""#,
        ],
        since: "2026-12-30",
    },
}
