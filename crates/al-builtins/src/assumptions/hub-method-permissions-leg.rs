HubMethodPermissionsLeg => {
    id: "hub-method-permissions-leg",
    assumed: "The corpus CI script (al-testrun `RunOptions::hub_by_ci_script`, Business Central 28 and later) runs a test codeunit without handlers and with TestPermissions = Disabled under runner 130450, not on the TestRunnerHub, when one of its test methods has a `TestPermissions` attribute, whatever value the attribute names (al-testrun runtime/hub_leg.rs `takes_hub`). The whole codeunit moves: every test of it runs under Codeunit isolation, after the hub codeunits. Flagged: every test of a codeunit that only this rule moves (runtime/hub_leg.rs `Leg::of`); a codeunit that also names a test runner codeunit in a test method is moved by that pinned rule and is not flagged. Not covered, main's behavior: al-runner's `--isolation required` route reads no attribute.",
    tests: "No Microsoft test. Standalone probe on local Business Central 27.5 and 28.5, and the corpus CI of the probe's pull request.",
    probe: "corpus PR 3251 (tests/al-language/datatypes/record/modify/StaleNoneBodyAttributeTests.al): codeunit \"LT SWNA Disabled Tests\" (TestPermissions = Disabled) has methods with TestPermissions::Restrictive and NonRestrictive (:58-:102), which move it off the hub, and a later codeunit has methods with TestPermissions::Disabled (:223-:265).",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr3251:"LT SWNA Disabled Tests""#],
        since: "2027-01-01",
    },
}
