TestCodeunitOnrunSecondRun => {
    id: "test-codeunit-onrun-second-run",
    assumed: "Runner 130450 runs OnRun of a test codeunit twice: when it lists the tests, in a session of its own, and in the test run. The test methods find what the second run did: it starts from the rows, number sequences and isolated storage the first left, with or without a Commit statement, and with new single instances. The measured writers, codeunits 90964 to 90967, all declare RequiredTestIsolation = Disabled. al-runner runs OnRun a second time only for a codeunit that declares it and that an earlier codeunit's isolated storage change would otherwise stop: an earlier codeunit changed isolated storage or could change it, and OnRun or a test names a changed key, or calls Contains, Delete or SetEncrypted (al-testrun runtime/carry_after.rs `After::one_run`, runtime/onrun.rs `serve`). Flagged: every test whose result comes from that run; a test that passes with one run and with two is not flagged. Not covered, main's answer: an OnRun that raises or is refused in either run, another test runner, BcContainerHelper's route, a codeunit that does not declare RequiredTestIsolation = Disabled, a codeunit after a refused step, a codeunit that would get a single instance of an earlier one, and every other codeunit with an OnRun (al-runner runs it once).",
    tests: "No Microsoft test. Local Business Central, the 28 series, minor 5, and the 29 series, minor 0, a standalone app on runner 130450.",
    probe: "corpus PR 2941 (open), OnRunIsoRerunCarry.al, codeunits 90964 to 90969.",
    awaiting: Awaiting {
        issues: &[12196],
        cases: &[r#"corpus-pr2941:"LT IRR Run Writer A""#, r#"corpus-pr2941:"LT IRR Run Writer B""#, r#"corpus-pr2941:"LT IRR Run Writer C""#],
        since: "2026-12-27",
    },
}
