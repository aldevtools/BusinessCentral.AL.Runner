TestfilterFindWorksheetLandsAtStart => {
    id: "testfilter-find-worksheet-lands-at-start",
    assumed: "After TestPage.Filter.SetFilter a Worksheet over a temporary table that declares OnFindRecord and OnNextRecord is asked OnFindRecord('-') and stands on the first row the trigger answers, also when it stood on a later row that is still in the filter; it is not asked '=><', and OnNextRecord(-1) does not follow, also when the filter shows two or more rows (al-vm pages/filter.rs, find_worksheet_lands_at_start). Served only on a page that the test opened with its own OpenEdit or OpenView. A List, a Worksheet over a database table and a page without OnNextRecord keep '=><' after SetFilter unless page-moves-in-held-rows serves them: that entry asks a page it covers, a List too, OnFindRecord('-'). SetCurrentKey and Ascending of the test filter keep '=><' on these pages. The list parts and unlinked parts that pages/filter.rs lands by their own pins are not meant here. Known gaps in the calls remain (issue 11988): views of 20 rows or more, and pages with only OnAfterGetCurrRecord.",
    tests: "No Microsoft test run on BC for this shape here. The 120 cells of the probe ran on a local BC of the 28 series, minor 5.",
    probe: "Corpus PR 2827 (open), tests/al-language/testpage/filters/WorksheetLandingEnum.al, codeunit \"WLE Tests\": 112 cells read the page's own trigger log after SetFilter, with OpenEdit and OpenView; all of them start with OnFindRecord('-'). They filter an Enum and a Boolean field. Corpus PR 2713 (open), EnumFilterPageKinds.al, codeunit \"EFK Tests\", Landing_*: a value, a range, another filter and a clear on the primary key and on a Text field, from a row that stays in the filter, answer the same; its page has no record-read trigger and logs every OnNextRecord.",
    awaiting: Awaiting {
        issues: &[8230],
        cases: &[r#"corpus-pr2827:"WLE Tests""#, r#"corpus-pr2713:"EFK Tests""#],
        since: "2026-12-25",
    },
}
