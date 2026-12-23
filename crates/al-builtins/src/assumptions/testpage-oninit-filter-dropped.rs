TestpageOninitFilterDropped => {
    id: "testpage-oninit-filter-dropped",
    assumed: "On a List or Card page without parts, over a stored table in primary key order, opened by the test with OpenEdit or OpenView: when the record had no filter before OnInit and OnInit left exactly one, a single value in filter group 0 (SetRange) on a Code field outside the primary key, the filter is gone when OnOpenPage starts. What OnOpenPage writes then counts.",
    tests: "No Microsoft test: al-runner issues 11270 and 6924.",
    probe: "Corpus PR 2568, folder tests/al-language/testpage/currpage-update-header-field: SqfCells.al (72 cells) and SqgCells.al (20 cells).",
    awaiting: Awaiting {
        issues: &[11270, 6924],
        cases: &[r#"corpus-pr2568:"LT SQF Init Filter Tests""#, r#"corpus-pr2568:"LT SQG Init Filter Tests""#],
        since: "2026-12-23",
    },
}
