StartedSessionCompanyOpen => {
    id: "started-session-company-open",
    assumed: "A session that StartSession starts under Disabled test isolation opens its company before its codeunit runs: the OnCompanyOpen subscribers of Company Triggers in one transaction, then OnAfterLogin of \"System Initialization\" and the OnCompanyOpenCompleted subscribers, each starting with no write transaction, a dependency app's subscribers before those of the apps that depend on it. An error of an OnCompanyOpen subscriber makes StartSession return false, and the starting session's last error stays as it was. An error of an OnAfterLogin or OnCompanyOpenCompleted subscriber ends that subscriber only, and what the subscriber before it wrote stays. A guarded static XmlPort.Import that a subscriber calls directly in a TryFunction whose result is used, with no pending write or lock, returns true when it succeeds and stores no row; one that stores a row or fails is refused. Raised to the subscribers of the apps under test and of the partner dependency apps. As before, as if no subscriber had run: Microsoft's own subscribers, a session with a subscriber the runner refuses, an error of an OnCompanyOpen subscriber when the return value of StartSession is not used, and a session in which a subscriber started by a subscriber's session starts another.",
    tests: "None known: Microsoft's tests that start a session have no company-open subscriber of a test app.",
    probe: "Open corpus PR 2501, tests/al-language/events/company-open-state/CosCompanyOpenTests.al, codeunit \"LT COS Tests\", measured on the 28 series, minor 5. Still to measure: Microsoft's own subscribers, the sessions of page background tasks and of the job queue, and StartSession as a statement after an OnCompanyOpen error.",
    awaiting: Awaiting {
        issues: &[11570],
        cases: &[r#"corpus-pr2501:"LT COS Tests""#],
        since: "2026-12-26",
    },
}
