InstallUserLoginCountNoCompany => {
    id: "install-user-login-count-no-company",
    assumed: "In a session with no company chosen (per-database install code), Count of a User Login (9008) record that names no company fails with `You must choose a company before you can access the \"User Login\" table.`",
    tests: "No Microsoft test. Measured in corpus PR 2510 (merged on corpus master, not yet in the pin).",
    probe: "Corpus PR 2510, tests/al-language-install-session/UlOtherCompanyTests.al:185 (RecordRef Count in a TryFunction, per-database install code)",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2510:"LT ULO Other Company Tests""#],
        since: "2026-12-24",
    },
}
