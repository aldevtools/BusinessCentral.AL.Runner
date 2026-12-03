SetupAskFailedStaysAsked => {
    id: "setup-ask-failed-stays-asked",
    assumed: "In the test session with a company open, with no subscriber of Global Triggers GetGlobalTableTriggerMask, OnDatabaseInsert, OnDatabaseModify, OnDatabaseDelete or OnDatabaseRename in the program, when an AL error with code Dialog (the code of an Error statement), raised while the subscribers of Global Triggers GetDatabaseTableTriggerSetup run, fails the setup ask of the first Insert of a row of a permanent table of a partner app (publisher known and not Microsoft, a dependency app or an app of the corpus run), the Insert a Record statement Insert() of AL code with RunTrigger false, not through a RecordRef, inside an asserterror of the same procedure, the Insert raises that error, and a later Insert of the same form asks no setup and raises nothing from the ask (al-vm `setup_ask_cells.rs` `insert_setup`). Not covered, asked again as before: a Modify, Delete or Rename after the failed ask, any other reader of the table's setup, another error (a runtime error, an error of GetGlobalTableTriggerMask), another trap (a TryFunction, Codeunit.Run), Insert(true), RecordRef.Insert, an install session, no company open, a table of an app published by Microsoft or of no known publisher.",
    tests: "No Microsoft test. Outside report (al-runner issue 9977): a partner suite whose setup-ask subscriber can fail.",
    probe: r#"Open corpus PR 1869 (aldevtools/BusinessCentral.AL.Language.Tests), tests/al-language-login-f/LoginF.al:84 (the ask subscriber of app F raises 'ML F ask failed for ML F Boom' for its own table), read by tests/al-language-login-session/LoginSession.al:1610-1633 (FailingAskAtFirstWrite: the first Insert raises the subscriber's text with code Dialog, :1628-1629; one ask; the second Insert raises nothing and asks nothing, :1631-1632; one row). Measured on a local BC of each of the three corpus majors, the same values on all three."#,
    awaiting: Awaiting {
        issues: &[9977],
        cases: &[r#"corpus-pr1869:"ML T Boom"/FailingAskAtFirstWrite"#],
        since: "2026-12-03",
    },
}
