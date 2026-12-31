StopSessionOfTheHubSession => {
    id: "stop-session-of-the-hub-session",
    assumed: "In the session runner 130450 runs its codeunits in after the hub's held login, Session.StopSession of the hub session's id answers false.",
    tests: "No Microsoft test. Local Business Central of the 28 series, minor 5: a standalone app with the login and the tests of the probe.",
    probe: "Corpus PR 2801 (open, branch joined-full-run-3), HeldStateCellTests.al: StopSession of the hub session id in the first and in a later runner 130450 codeunit (HLSC_RunFirst_Stop, HLSC_RunReaderTwo_Stop).",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2801:"HLS Cell Run First"/HLSC_RunFirst_Stop"#, r#"corpus-pr2801:"HLS Cell Run Reader Two"/HLSC_RunReaderTwo_Stop"#],
        since: "2026-12-25",
    },
}
