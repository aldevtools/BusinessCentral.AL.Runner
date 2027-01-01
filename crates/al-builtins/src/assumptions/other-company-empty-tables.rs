OtherCompanyEmptyTables => {
    id: "other-company-empty-tables",
    assumed: "In a run without test data that is known to use the W1 apps and declares \"My Company\" next to the company of the test, a normal per-company table (not removed, not moved) of System Application, Business Foundation, Base Application, System Application Test Library or Test Runner that a sweep of that database looked at and found without rows holds no row in \"My Company\" before AL code writes one there, whoever reads it: a record switched to that company, install code that runs there or a session started there. The 27 series, minor 5, the 28 series, minor 5, and the 29 series, minor 0, each have their own sweep. A version without a sweep of its own takes that of the nearest measured version at or below it, or of the oldest when it is older than all, and also carries `version-inherits-nearest-measured`; a corpus bump sweeps the versions it pins. A session started in \"My Company\" adds no row to a swept table. After AL code deleted \"My Company\" and inserted it again, every swept table is empty there, also those with rows before. Without this mark: the seven tables corpus tests pin as empty there. Still refused: a run of another country or of a country that is not known (Base Application from a folder of packages); the tables the sweep of the version found with rows (77, 471, 472, 1222 to 1225, 1227, 1237, 1505, 1990, 3712, 3900, 3901, 3903, 3905 and 9701 on all three; 61, 308, 309, 130452 and 130454 also on the 28 and 29 series; 244, 245 and 99000765 also on the 29 series); a table the sweep of the version did not look at; every table of another dependency app and of the platform; and a run without a version.",
    tests: "None known: no Microsoft test reads the tables of another company of the database.",
    probe: "Open corpus PR 3181, tests/al-language/datatypes/record/changecompany/OtherCompanyPlatformTables.al, codeunit \"LT OC Company Table Tests\": the tables with rows in \"My Company\" per version, and Change Log Setup, Field Monitoring Setup and the other setups one by one. A standalone app measured the same on the 27 series, minor 5 (1,375 tables looked at, 17 with rows), the 28 series, minor 5 (1,392, 22) and the 29 series, minor 0 (1,404, 25). Open corpus PR 3187, OtherCompanySessionSweep.al in the same folder: a session started in \"My Company\" changes no row count (codeunit \"LT OC Session Sweep Tests\"), and a company deleted and inserted again holds no row in a swept table (codeunit \"LT OC Remade Company Tests\", on a company of its own).",
    awaiting: Awaiting {
        issues: &[12177],
        cases: &[
            r#"corpus-pr3181:"LT OC Company Table Tests""#,
            r#"corpus-pr3187:"LT OC Session Sweep Tests""#,
            r#"corpus-pr3187:"LT OC Remade Company Tests""#,
        ],
        since: "2026-12-31",
    },
}
