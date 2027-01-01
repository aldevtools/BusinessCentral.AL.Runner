// `Assumption::DisabledLoginApplicationAreas`, one entry per file (the module doc of `assumptions.rs`).
DisabledLoginApplicationAreas => {
    id: "disabled-login-application-areas",
    assumed: "In a test codeunit with RequiredTestIsolation = Disabled on BC's TestRunnerHub, in a session with a client, ApplicationArea() answers in OnRun and at the start of every test the list the login set: what Base Application's SetupApplicationArea makes of the Application Area Setup rows at the login. The list stays as the login made it, also after the rows are deleted and committed, in the later tests and in the later such codeunits of the run. A value OnRun sets, also the empty text, reaches the first test only. A test that set a value, set the empty text or failed after setting one does not change the next test, and a codeunit does not change the next codeunit. A test page opened while such a value is in force shows a field, action or part whose area is All or an area of the list. It does not show one whose area is outside the list, nor one that states no area on a page that states none, or that a page extension adds without an area; a control without an area on a page with one has the area of the page. As before: a company-open subscriber reads the empty text (BC gives the list there); the areas are empty at the start of each test when the login leaves no list, in a session without a client, and for every other isolation and runner.",
    tests: "None known.",
    probe: "Open corpus PR 2924, tests/al-language/session/started-session-host-values/StartedSessionHostValuesTests.al, codeunit \"LT SHV Tests\": the awaited cases read ApplicationArea() in a test before and after it starts a session. Measured on a standalone app on the 28 series, minor 5, and not in a corpus pull request yet: OnRun and the first test, the test after one that set #Suite, set the empty text, or failed after setting #Basic, OnRun that sets #Basic or the empty text, the codeunit after one that set #Suite and deleted the setup rows, and the controls of a card, a list, a card part and a page extension under the list and under the empty text, and of a card under #Basic and under the same list set by the test (Visible and Value; on the card also SetValue and Invoke). Still to measure: a company-open subscriber that sets the areas, and the 27 series.",
    awaiting: Awaiting {
        issues: &[12841],
        cases: &[
            r#"corpus-pr2924:"LT SHV Tests"/StartedSession_BASE_TEST"#,
            r#"corpus-pr2924:"LT SHV Tests"/StartedSession_BASE_AFTER"#,
            r#"corpus-pr2924:"LT SHV Tests"/StartedSession_PERS_TEST"#,
            r#"corpus-pr2924:"LT SHV Tests"/StartedSession_PERS_AFTER"#,
            r#"corpus-pr2924:"LT SHV Tests"/StartedSession_COMP_TEST"#,
            r#"corpus-pr2924:"LT SHV Tests"/StartedSession_REC_TEST"#,
            r#"corpus-pr2924:"LT SHV Tests"/StartedSession_SETOPEN_AFTER"#,
            r#"corpus-pr2924:"LT SHV Tests"/StartedSession_OTHERCOMP_TEST"#,
        ],
        since: "2027-01-01",
    },
}
