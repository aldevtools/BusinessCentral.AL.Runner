ExternalSqlDefaultNotRegistered => {
    id: "external-sql-default-not-registered",
    assumed: "`SetDefaultTableConnection(TableConnectionType::ExternalSQL, Name)` of a name that is not registered raises nothing, and `GetDefaultTableConnection(TableConnectionType::ExternalSQL)` gives that name in the rest of the session. `HasTableConnection` and `UnregisterTableConnection` of the name that is the default refuse, and so do a Scoped argument and an empty name.",
    tests: "No Microsoft test. Local Business Central of the 28 series, minor 5: a standalone app with the login and the tests of the probe.",
    probe: "Corpus PR 2801 (open, branch joined-full-run-3), the app pair tests/al-language-held-state-login and tests/al-language-held-state: the login sets the default (HeldStateLogin.al:112) and reads it (`login connection`, HeldStateTests.al HLS_Anchor_Login), and the tests of every later codeunit read it (`default ExternalSQL connection`, HLS_Anchor_First, HLS_Anchor_Second and the readers after them, on the TestRunnerHub and under runner 130450).",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2801:"HLS Anchor"/HLS_Anchor_First"#, r#"corpus-pr2801:"HLS Anchor"/HLS_Anchor_Login"#, r#"corpus-pr2801:"HLS Anchor"/HLS_Anchor_Second"#],
        since: "2026-12-25",
    },
}
