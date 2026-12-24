InstallLogsInBeforeTests => {
    id: "install-logs-in-before-tests",
    assumed: "Install code logs in before the session that runs the tests (ADR-045 amendment 2026-12-24), so what it stamps on its rows is older than that session's login. A read, outside install code, of SystemCreatedAt or SystemModifiedAt of a row install code wrote, and a read of the Session, Active Session or Server Instance table while the login is not where the session was made (in install code, or after install code that ran longer than the lead).",
    tests: "No Microsoft test. Corpus PR 2395 (merged, not in the pinned corpus): the test session's Active Session login is after the last row install code wrote.",
    probe: "Corpus PR 2395, tests/al-language-install-session/IsInstallSessionTests.al InstallSession_LogSequence_EventsAndInstallCode, with the helper codeunit \"LT Session Identity\". The corpus bump that pins it deletes this entry.",
    awaiting: Awaiting {
        issues: &[11009],
        cases: &[r#"corpus-pr2395:codeunit:"LT Session Identity""#],
        since: "2026-12-24",
    },
}
