TestfilterFindTempListLandsAtStart => {
    id: "testfilter-find-temp-list-lands-at-start",
    assumed: "After TestPage.Filter.SetFilter a List over a temporary table that declares OnFindRecord as a Find of Rec and OnAfterGetRecord is asked OnFindRecord('-') and stands on the first row it answers; GoToRecord to a row of the filtered view then runs no trigger (al-vm pages/filter.rs, find_temp_list_lands_at_start). Served only for a page with Editable = false and no SourceTableView, tree repeater, part, page extension or event subscriber, opened by the test with OpenView, with an OnFindRecord that reads no field of Rec and calls no other object, with an OnAfterGetRecord that sets neither Rec nor a value shown outside the repeater, with no OnNextRecord and no OnAfterGetCurrRecord, for the first call of the test but reads, when one plain non-blank value on a stored Code field outside the primary key leaves 2 of more rows in primary key order and no other filter or mark is set and Rec's current filter group is 0. Of the positions of Rec only the last row of that view is served, a limit of the runner: from any other row '=><' is kept. Every other shape keeps '=><'.",
    tests: "No Microsoft test run on BC for this shape here. The issue's repro passed on the three measured versions.",
    probe: "Corpus PR 3038 (open), tests/al-language/pages/list-key-navigation/GfTempFindListGoToAfterFilter.al, codeunit \"LT GF GoTo After Filter Tests\": the served cell is PlainFind_LastTwo* (OnFindRecord as exit(Rec.Find(Which))); the tests that log OnFindRecord show it asked '-'.",
    awaiting: Awaiting {
        issues: &[12431],
        cases: &[r#"corpus-pr3038:"LT GF GoTo After Filter Tests""#],
        since: "2026-12-29",
    },
}
