TestfilterFindWorksheetLandsAtStart => {
    id: "testfilter-find-worksheet-lands-at-start",
    assumed: "After TestPage.Filter.SetFilter a Worksheet over a temporary table that declares OnFindRecord and OnNextRecord is asked OnFindRecord('-') and stands on the first row the trigger answers, also when it stood on a later row that is still in the filter; it is not asked '=><', and OnNextRecord(-1) does not follow (al-vm pages/filter.rs, find_worksheet_lands_at_start). Served only on a page that the test opened with its own OpenEdit or OpenView. A List, a Worksheet over a database table, a page without OnNextRecord, and SetCurrentKey or Ascending of the test filter keep '=><'.",
    tests: "No Microsoft test run on BC for this shape here. The 120 cells of the probe ran on a local BC of the 28 series, minor 5.",
    probe: "Corpus PR 2827 (open), tests/al-language/testpage/filters/WorksheetLandingEnum.al, codeunit \"WLE Tests\": 112 cells read the page's own trigger log after SetFilter, with OpenEdit and OpenView; all of them start with OnFindRecord('-').",
    awaiting: Awaiting {
        issues: &[8230],
        cases: &[r#"corpus-pr2827:"WLE Tests""#],
        since: "2026-12-25",
    },
}
