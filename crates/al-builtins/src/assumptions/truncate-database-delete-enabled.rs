TruncateDatabaseDeleteEnabled => {
    id: "truncate-database-delete-enabled",
    assumed: "On a table with the OnDatabaseDelete event enabled through GetDatabaseTableTriggerSetup, a Truncate with a filter or with its result used deletes the same rows as without the event, answers true and raises no database event, global event or OnDelete trigger. A FlowField filter there stays refused.",
    tests: "No Microsoft test run on BC for this shape here. A local server of the 28 series, standalone app: the same with the global table trigger mask 15 and all four database events on.",
    probe: "Corpus PR 3011, tests/al-language/record/MarksTruncate.al, codeunit 94765 (filter, used result), and tests/al-language/record/TruncateMarksCounter.al (true and false with a filter).",
    awaiting: Awaiting {
        issues: &[12343],
        cases: &[r#"corpus-pr3011:"LT Marks Trunc Global""#],
        since: "2026-12-28",
    },
}
