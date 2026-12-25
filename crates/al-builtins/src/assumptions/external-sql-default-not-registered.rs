ExternalSqlDefaultNotRegistered => {
    id: "external-sql-default-not-registered",
    assumed: "`SetDefaultTableConnection(TableConnectionType::ExternalSQL, Name)` of a name that is not registered raises nothing, and `GetDefaultTableConnection(TableConnectionType::ExternalSQL)` gives that name in the rest of the session. `HasTableConnection` and `UnregisterTableConnection` of the name that is the default refuse, and so do a Scoped argument and an empty name.",
    tests: "No Microsoft test. Local Business Central of the 28 series, minor 5: a standalone app with the login and the tests of the probe.",
    probe: "The app pair tests/al-language-held-state-login and tests/al-language-held-state of the corpus: the login sets the default (HeldStateLogin.al:112) and reads it (`login connection`, HeldStateTests.al HLS_Anchor_Login), and the tests of every later codeunit read it (`default ExternalSQL connection`, HLS_Anchor_First, HLS_Anchor_Second and the readers after them, on the TestRunnerHub and under runner 130450). The corpus pull request that holds the two apps is not open yet.",
    awaiting: Awaiting {
        issues: &[],
        cases: &["no-open-probe:ExternalSqlDefaultNotRegistered"],
        since: "2026-12-25",
    },
}
