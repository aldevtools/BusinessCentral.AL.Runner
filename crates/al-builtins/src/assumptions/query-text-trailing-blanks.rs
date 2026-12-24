QueryTextTrailingBlanks => {
    id: "query-text-trailing-blanks",
    assumed: "A query groups, totals and sorts Text without regard to trailing spaces (U+0020 only; tab, non-breaking space, leading and inner spaces and case count) (al-vm queries.rs `query_text_order`). A group returns the values of its row with the lowest primary key, and rows that tie on every OrderBy column once the spaces are ignored follow the primary key: BC returned that in every run, and no test asserts it, since the plan can decide. A run-time filter that is one wildcard pattern without `@` on a Text column of a one-data-item query counts them (`wildcard_counts_blanks`; al-builtins filter.rs `matches_counting_trailing_blanks`). Where a filter with a wildcard is on a group column and one group holds values that differ by trailing spaces, filtering and grouping stay as before this entry (`wildcard_group_blanks`): not measured. Flagged: each comparison of two texts whose order, and each wildcard filter whose answer, changes with this rule.",
    tests: "No Microsoft test. Corpus PR 2741 measured on a container of the 28 series, minor 5; the repro of al-runner issue 11650 (the 29 series, minor 0).",
    probe: "Corpus PR 2741, tests/al-language/queries/trailing-space/QtsTrailingSpace.Codeunit.al (corpus-pr2741:\"QTS Query Trailing Space\"): grouping with one and several trailing spaces, totals, two group columns, a joined column, SetRange and wildcard filters, column filters on totals, TopNumberOfRows and OrderBy ties decided by the next column.",
    awaiting: Awaiting {
        issues: &[11650],
        cases: &[r#"corpus-pr2741:"QTS Query Trailing Space""#],
        since: "2026-12-24",
    },
}
