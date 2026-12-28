MarkedOnlyTruncate => {
    id: "marked-only-truncate",
    assumed: "Truncate() without an argument, its result not used, on a database table with MarkedOnly on and no OnDatabaseDelete event enabled deletes the marked rows of the view only, without triggers: a filter narrows the rows further and no marked row leaves them all (al-vm autoinc.rs `truncate`). Flagged: a Truncate that leaves at least one row of the view because it is not marked. With an argument, with a used result or with the database event enabled, Truncate keeps the earlier answer and deletes every row of the filters.",
    tests: "No Microsoft test run on BC for this shape here. A local server of the 28 series: one row marked, none marked, marked with a filter, and marks with MarkedOnly off.",
    probe: "Corpus PR 3011, tests/al-language/record/MarksCalcSumsSetTable.al, codeunit 94761: Truncate_NoMarkedOnly_WithMarks, Truncate_OneMarked_MarkedOnly, Truncate_NoneMarked_MarkedOnly, Truncate_MarkedOnly_AndFilter.",
    awaiting: Awaiting {
        issues: &[12343],
        cases: &[r#"corpus-pr3011:"LT Marks CalcSums""#],
        since: "2026-12-28",
    },
}
