PartnerLoginThroughMicrosoft => {
    id: "partner-login-through-microsoft",
    assumed: "In the test session (a client, not RequiredTestIsolation = Disabled), an app of another publisher than Microsoft that is a dependency app subscribes to \"System Initialization\".OnAfterLogin, and a test was refused because it read a SingleInstance codeunit of that same app that only the app's own subscribers changed during the login (al-testrun `partner_login::filled_by_its_own_app`); a read of one of Microsoft, of an app under test, or one a subscriber of another app changed too, stays refused. The test codeunit then runs a second time in a session of its own whose login runs through Microsoft's own code (al-testrun `runtime/second_login.rs`), so the setup asks (`Global Triggers` GetDatabaseTableTriggerSetup) of Microsoft's first login writes reach every app's subscribers before the dependency app's login subscriber runs. A SingleInstance codeunit that fills itself on its first read keeps what the ask filled. Only the refused tests take their result from the second run, and each of them carries this entry, whatever it read. When the second run does not open or refuses the test again, the first refusal stands. Known difference: before the login a new BC database asks for 16 tables, the runner for 11. Not asked here: 2000000073 (the first ask on BC), 472, 2000000175, 2000000184 and 2000000185. A holder that keeps the first table id or the number of asks, or that fills only for one of those five tables, has another value than on a new BC database.",
    tests: "No Microsoft test. Outside reports in al-runner issue 10624.",
    probe: "Corpus PR 2996 (aldevtools/BusinessCentral.AL.Language.Tests, open), \"ML T Fill Read\"/T03_HoldersAnAskFillsKeepTheAsk and T04_FourTypeHoldersAnAskFillsKeepTheAsk, measured on a local BC of the 28 series.",
    awaiting: Awaiting {
        issues: &[10624],
        cases: &[r#"corpus-pr2996:"ML T Fill Read""#],
        since: "2026-12-30",
    },
}
