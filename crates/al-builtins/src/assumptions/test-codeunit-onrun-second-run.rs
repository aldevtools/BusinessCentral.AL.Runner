TestCodeunitOnrunSecondRun => {
    id: "test-codeunit-onrun-second-run",
    assumed: "Runner 130450 runs OnRun of a test codeunit twice: when it lists the tests, in a session of its own, and in the test run. The test methods find what the second run did: it starts from the rows, number sequences and isolated storage the first left, with or without a Commit statement, and with new single instances (al-testrun runtime/onrun.rs `serve`).",
    tests: "Business Central 28.5 and 29.0, a standalone app on runner 130450.",
    probe: "corpus PR 2941 (open), OnRunIsoRerunCarry.al, codeunits 90964 to 90969.",
    awaiting: Awaiting {
        issues: &[12196],
        cases: &[r#"corpus-pr2941:"LT IRR Run Writer A""#, r#"corpus-pr2941:"LT IRR Run Writer B""#, r#"corpus-pr2941:"LT IRR Run Writer C""#],
        since: "2026-12-27",
    },
}
