SetupAskInsertInsideAsk => {
    id: "setup-ask-insert-inside-ask",
    assumed: "In the test session with a company open, with no subscriber of Global Triggers GetGlobalTableTriggerMask, OnDatabaseInsert, OnDatabaseModify, OnDatabaseDelete or OnDatabaseRename in the program, a Record statement Insert() of AL code with RunTrigger false, not through a RecordRef, of a row of a permanent table of a partner app (publisher known and not Microsoft, a dependency app or an app of the corpus run) that runs while the subscribers of Global Triggers GetDatabaseTableTriggerSetup answer for another table, the table's setup not asked yet in the session, asks no setup for the table and raises no database event (al-vm `setup_ask_cells.rs` `insert_setup`). The table then counts as asked with no event on, so a later write of it asks nothing, as on main. Not covered, asked as before: Insert(true), RecordRef.Insert, a Modify, Delete or Rename inside the ask, a temporary record (never asked), an install session, no company open, a table of an app published by Microsoft or of no known publisher.",
    tests: "No Microsoft test. Outside report (al-runner issue 9977): a partner suite whose setup-ask subscribers write a log table inside the ask.",
    probe: r#"Open corpus PR 1869 (aldevtools/BusinessCentral.AL.Language.Tests), tests/al-language-login-a/LoginA.al:393 (codeunit "ML A AskH Pre" inserts a row of "ML A Ask Row" inside the ask of another table; the phases In :473 and Post :553 the same), read by tests/al-language-login-session/LoginSession.al:412 (T08_AskPhasesOfA: "ask row table asked" No) and :446 (T09_AskOnlyAndSession: "F asked ask row table" No), the same in the three other read codeunits (:795, :829, :1178, :1212, :1561, :1595). Measured on a local BC of each of the three corpus majors, the same values on all three."#,
    awaiting: Awaiting {
        issues: &[9977],
        cases: &[r#"corpus-pr1869:"ML T Hub Function"/T08_AskPhasesOfA"#, r#"corpus-pr1869:"ML T Hub Function"/T09_AskOnlyAndSession"#],
        since: "2026-12-03",
    },
}
