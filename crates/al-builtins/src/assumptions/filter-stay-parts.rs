FilterStayParts => {
    id: "filter-stay-parts",
    assumed: "TestPage.Filter.SetFilter that leaves a Worksheet on the row it shows, whether the text sets a filter or none, runs no trigger of a part (al-vm pages/first_last_stays.rs, sheet_stay_measured). Served on a Worksheet with InsertAllowed = false over a temporary table that the test opened with OpenEdit or OpenView and whose row it did not change, where neither the page nor an extension of it declares OnAfterGetRecord, OnAfterGetCurrRecord, OnFindRecord or OnNextRecord and no code subscribes to the events of the first two, every part is a CardPart or ListPart linked by a field that the test did not move, and one of them runs code. Not measured: a test that changes the row of the FactBox's table before the text, and an empty text that takes off an earlier filter. Every other page keeps the earlier answer: its parts read their rows again. That includes a page that does not set InsertAllowed, where the measurement says the same as here (corpus PR 2919, InsertAllowedNotSet_*) but the runner has other differences.",
    tests: "No Microsoft test run on BC for this shape here. The cells of corpus PR 2669 and 2870 ran on the 27, 28 and 29 series, those of corpus PR 2822 on a local BC of the 28 series, minor 5.",
    probe: "Corpus PR 2870 (open), tests/al-language/testpage/filters/ExtendedWorksheetCodeFilterTests.al: hosts PartOpen and All, steps set2 and set3. Corpus PR 2822 (open), tests/al-language/testpage/filters/ExtendedWorksheetFilterTests.al: host PartExt, the step that filters on the row shown. Corpus PR 2669 (merged, not in the pin yet), tests/al-language/testpage/filters/WorksheetFactBoxAfterFilterTests.al: the cells S1 with a text that starts with '=', step set.",
    awaiting: Awaiting {
        issues: &[8230, 11901],
        cases: &[r#"corpus-pr2870:"XA HXG Tests""#, r#"corpus-pr2822:"XA HXF Tests""#, r#"corpus-pr2669:"WGP Tests""#],
        since: "2026-12-26",
    },
}
