SetupAskFailedStaysAsked => {
    id: "setup-ask-failed-stays-asked",
    assumed: "In the test session with a company open, when a subscriber of Global Triggers GetDatabaseTableTriggerSetup raises an AL error in the setup ask of the first Insert of a row of a permanent table of a partner app (publisher known and not Microsoft, a dependency app or an app of the corpus run), the Insert raises that error, and the table counts as asked with no database event on: a later write of the table asks no setup and raises nothing from the ask (al-vm `globaltriggers.rs` `insert_setup`). Not covered, asked again at the next write as before: the ask of a Modify, Delete or Rename, an install session, no company open, a table of an app published by Microsoft or of no known publisher, a refusal (not an AL error) in the ask.",
    tests: "No Microsoft test. Outside report (al-runner issue 9977): a partner suite whose setup-ask subscriber can fail.",
    probe: r#"Open corpus PR 1869 (aldevtools/BusinessCentral.AL.Language.Tests), tests/al-language-login-f/LoginF.al:84 (the ask subscriber of app F raises 'ML F ask failed for ML F Boom' for its own table), read by tests/al-language-login-session/LoginSession.al:1610-1633 (FailingAskAtFirstWrite: the first Insert raises the subscriber's text with code Dialog, :1628-1629; one ask; the second Insert raises nothing and asks nothing, :1631-1632; one row). Measured on a local BC of each of the three corpus majors, the same values on all three."#,
    awaiting: Awaiting {
        issues: &[9977],
        cases: &[r#"corpus-pr1869:"ML T Boom"/FailingAskAtFirstWrite"#],
        since: "2026-12-03",
    },
}
