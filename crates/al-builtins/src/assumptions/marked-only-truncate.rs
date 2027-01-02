MarkedOnlyTruncate => {
    id: "marked-only-truncate",
    assumed: "Truncate on a database table with MarkedOnly on, with any argument or none, its result used or not, and with or without the OnDatabaseDelete event, deletes the marked rows of the view only, without triggers: a filter narrows the rows further and no marked row in it leaves them all. RecordRef.Truncate does the same with marks set on the RecordRef or taken over by GetTable (al-vm delete_all.rs `truncate_rows`). Flagged: a Truncate that leaves at least one row of the view because it is not marked.",
    tests: "No Microsoft test run on BC for this shape here. A local server of the 28 series: one row marked, none, all, marked with a filter, a mark outside the filter, marks with MarkedOnly off, and the RecordRef routes.",
    probe: "Corpus PR 3011, tests/al-language/record/MarksCalcSumsSetTable.al (codeunit 94761), tests/al-language/record/MarksTruncate.al (codeunits 94764 to 94766) and tests/al-language/record/TruncateMarksCounter.al (RecordRef and GetTable).",
    awaiting: Awaiting {
        issues: &[12343],
        cases: &[r#"corpus-pr3011:"LT Marks CalcSums""#, r#"corpus-pr3011:"LT Marks Trunc Result""#],
        since: "2026-12-28",
    },
}
