OtherCompanyEmptyTables => {
    id: "other-company-empty-tables",
    assumed: "In a run without test data that declares \"My Company\" next to the company of the test, a normal per-company table (not removed, not moved) of System Application, Business Foundation, Base Application, System Application Test Library or Test Runner with an id in 1 to 49999, 100000 to 196855 or from 12586757 on holds no row in \"My Company\" before AL code writes one there, whoever reads it: a record switched to that company, install code that runs there or a session started there. Without this mark: the seven tables corpus tests pin as empty there. Still refused: the tables a sweep of that database found with rows there on the version of the run (77, 471, 472, 1222 to 1225, 1227, 1237, 1505, 1990, 3712, 3900, 3901, 3903, 3905 and 9701 on all three measured series; 61, 308, 309, 130452 and 130454 also on the 28 and 29 series; 244, 245 and 99000765 also on the 29 series), a table with another id, every table of another dependency app and of the platform, and a run without a version. A version nobody swept takes the list of the nearest measured one, flagged. A table the measured version does not have counts as the others of its app.",
    tests: "None known: no Microsoft test reads the tables of another company of the database.",
    probe: "Open corpus PR 3181, tests/al-language/datatypes/record/changecompany/OtherCompanyPlatformTables.al, codeunit \"LT OC Company Table Tests\": the tables with rows in \"My Company\" per version, read by id in 1 to 49999, 100000 to 196855 and from 12586757 on, and Change Log Setup, Field Monitoring Setup and the other setups one by one. A standalone app measured the same on the 27 series, minor 5 (1,375 tables looked at, 17 with rows), the 28 series, minor 5 (1,392, 22) and the 29 series, minor 0 (1,404, 25).",
    awaiting: Awaiting {
        issues: &[12177],
        cases: &[r#"corpus-pr3181:"LT OC Company Table Tests""#],
        since: "2026-12-31",
    },
}
