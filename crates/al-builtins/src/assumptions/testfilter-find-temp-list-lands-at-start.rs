TestfilterFindTempListLandsAtStart => {
    id: "testfilter-find-temp-list-lands-at-start",
    assumed: "After TestPage.Filter.SetFilter a List over a temporary table that declares OnFindRecord as a Find of Rec and OnAfterGetRecord is asked OnFindRecord('-') and stands on the first row it answers, also when it stood on a later row that is still in the filter; GoToRecord to a row of the filtered view then runs no trigger (al-vm pages/filter.rs, find_temp_list_lands_at_start). Served only on a page that the test opened with OpenView, with no part, no page extension, no OnNextRecord and no OnAfterGetCurrRecord, for the first call of the test but reads, when Rec stands on the last row of a filtered view of 2 or 5 rows. Every other shape keeps '=><'.",
    tests: "No Microsoft test run on BC for this shape here. The issue's repro passed on the three measured versions.",
    probe: "Corpus PR 3038 (open), tests/al-language/pages/list-key-navigation/GfTempFindListGoToAfterFilter.al, codeunit \"LT GF GoTo After Filter Tests\": tests LastTwo, FirstTwo, MiddleTwo, LastOnly and MiddleFive with OnFindRecord('-') logged, and the PlainFind_* tests with OnFindRecord as exit(Rec.Find(Which)).",
    awaiting: Awaiting {
        issues: &[12431],
        cases: &[r#"corpus-pr3038:"LT GF GoTo After Filter Tests""#],
        since: "2026-12-29",
    },
}
