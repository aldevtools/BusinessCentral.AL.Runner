TestfilterFindTempListLandsAtStart => {
    id: "testfilter-find-temp-list-lands-at-start",
    assumed: "After TestPage.Filter.SetFilter a List over a temporary table that declares OnFindRecord and no OnNextRecord is asked OnFindRecord('-') and stands on the first row it answers, also when it stood on a later row that is still in the filter (al-vm pages/filter.rs, find_temp_list_lands_at_start). Served only on a page that the test opened with OpenView, with no part, no page extension and no OnAfterGetCurrRecord, when the filtered view holds rows and fewer than a window (20). Every other shape keeps '=><'.",
    tests: "No Microsoft test run on BC for this shape here. The issue's repro passed on BC 27.5, 28.5 and 29.0.",
    probe: "Corpus PR 3038 (open), tests/al-language/pages/list-key-navigation/GfTempFindListGoToAfterFilter.al, codeunit \"LT GF GoTo After Filter Tests\": the last, first and two middle rows of ten, one row and five rows of a filtered temporary list; OnFindRecord('-') after SetFilter and no trigger at GoToRecord.",
    awaiting: Awaiting {
        issues: &[12431],
        cases: &[r#"corpus-pr3038:"LT GF GoTo After Filter Tests""#],
        since: "2026-12-29",
    },
}
