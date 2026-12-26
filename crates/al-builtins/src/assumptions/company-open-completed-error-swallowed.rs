CompanyOpenCompletedErrorSwallowed => {
    id: "company-open-completed-error-swallowed",
    assumed: "In the company the test session opens, or a session StartSession starts under Disabled test isolation, an error of an OnCompanyOpenCompleted subscriber of Company Triggers in an app under test or a partner dependency app ends that subscriber only, as an isolated event's: its writes since its last Commit are undone, what was committed before it stays, the error is the session's last error, the next subscriber runs and the session goes on, to its first test or to the codeunit it was started with. An error of an OnCompanyOpen subscriber ends the company open of the test session: the test codeunit is not run, as before; so does an error of Microsoft's own OnCompanyOpenCompleted subscriber. What it does in a started session is part of `started-session-company-open`.",
    tests: "None: no Microsoft test is known whose company-open subscriber raises an error.",
    probe: "Corpus PR 2655, tests/al-language/events/company-open-state/CosCompanyOpenTests.al, codeunit \"LT COS Tests\": CompanyOpenCompleted_SubscriberError (the started session's codeunit runs, and the row a subscriber before it inserted is there) and CompanyOpen_SubscriberError (the session does not start), measured in sessions that StartSession starts, alike on the 28 and 29 series. Still to measure: the same error in the client session of a test run, and the last error its first test reads.",
    awaiting: Awaiting {
        issues: &[11570],
        cases: &[r#"corpus-pr2655:"LT COS Tests"/CompanyOpenCompleted_SubscriberError"#, r#"corpus-pr2655:"LT COS Tests"/CompanyOpen_SubscriberError"#],
        since: "2026-12-26",
    },
}
