StartedSessionHostValues => {
    id: "started-session-host-values",
    assumed: "In a session that StartSession starts from a session with a client, under Disabled test isolation, in its OnRun and in its OnCompanyOpen, OnAfterLogin and OnCompanyOpenCompleted subscribers: GuiAllowed answers false, CurrentClientType answers Background, ApplicationArea answers an empty text although the starting session has set one, and WorkDate and GlobalLanguage answer what the starting session holds at the start, with the platform's error texts and Format(true) in that language. A WorkDate or GlobalLanguage the started session sets holds in its later steps and ends with it: the starting session keeps its own.",
    tests: "None known: Microsoft's tests that start a session do not read these values in it.",
    probe: "Open corpus PR 2924, tests/al-language/session/started-session-host-values/StartedSessionHostValuesTests.al, codeunit \"LT SHV Tests\", measured on the 28 series, minor 5. Still to measure: SessionSettings.RequestSessionUpdate in the starting session, a starting session without a client, and the values of a session that a started session starts, which the runner answers as from a session with a client.",
    awaiting: Awaiting {
        issues: &[11570],
        cases: &[r#"corpus-pr2924:"LT SHV Tests""#],
        since: "2026-12-26",
    },
}
