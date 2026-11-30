PartnerLoginAzureAdSubscribers => {
    id: "partner-login-azure-ad-subscribers",
    assumed: "In the test session (a client, Codeunit isolation, the login not raised through Microsoft's code), codeunit 9034 \"Azure AD User Subscribers\" of a dependency app published by Microsoft that one \"System Initialization\".OnAfterLogin subscriber of a partner dependency app changed, and no other login subscriber changed, keeps what that subscriber left, for every later read (al-testrun `login_memo.rs` `microsoft_cache_measured`, called by `partner_login.rs` `kept`). Covered: exactly its global Initialized changed, outside any Global Triggers raise (the watch of `raise_watch.rs`, as for `partner-login-microsoft-cache`), so IsAzure, IsAdmin and CountryCode are not changed. Every read of one of its globals marks this entry. Not covered, every read refused: another set of changed globals (IsAzure, IsAdmin or CountryCode changed too), Initialized changed inside a raise or both inside and outside one, a codeunit 9034 a second login subscriber changed.",
    tests: "No Microsoft test. Outside report (al-runner issue 9699): 368 tests of a partner suite whose login subscriber logs telemetry through Guided Experience.",
    probe: "Corpus PR 1738 (aldevtools/BusinessCentral.AL.Language.Tests, open), tests/al-language/events/platform-triggers/AzLoginTelemetryTests.al with the login subscriber of tests/al-language-xapp-a/AzXaLoginTelemetry.al, which logs feature telemetry at login: feature telemetry logged again in test 1 and test 2 of codeunit A and in codeunit B runs to its end with no last error. Measured on a local BC of each of the three supported majors. The next corpus pin bump that holds the PR pins it and deletes this entry.",
    awaiting: Awaiting {
        issues: &[9699],
        cases: &[r#"corpus-pr1738:"LT AZ Login Telemetry A""#, r#"corpus-pr1738:"LT AZ Login Telemetry B""#],
        since: "2026-11-30",
    },
}
