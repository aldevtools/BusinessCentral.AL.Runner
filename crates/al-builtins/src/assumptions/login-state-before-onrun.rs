LoginStateBeforeOnRun => {
    id: "login-state-before-onrun",
    assumed: "Between the login of a test session and the OnRun of a test codeunit BC sets two kinds of session state back. In the session runner 130450 runs its codeunits in after the hub's held login, it starts each codeunit with the language the session began with, not the one the login set; the WorkDate stays the login's. On BC's TestRunnerHub, in the session whose one login is held, OnRun of a codeunit under Disabled or Codeunit isolation reads no last error although the login left one; under runner 130450 OnRun of the first codeunit reads the login's last error. Marked only when the login had changed what is set back. Measured on Business Central 28.5; every later version takes that value and is marked the same way.",
    tests: "No Microsoft test. Local Business Central of the 28 series, minor 5: a standalone app with the login and the tests of the probe.",
    probe: "Corpus PR 2801 (open, branch joined-full-run-3), the app pair tests/al-language-held-state-login and tests/al-language-held-state, HeldStateMoreTests.al: the language under runner 130450 in OnRun and in both tests of a codeunit (HLSM_RunAnchor_First, HLSM_RunAnchor_Second), the same after an earlier codeunit set another language (HLSM_RunAfterSet_First, HLSM_RunAfterSet_Second); the last error in OnRun on the TestRunnerHub (HLSM_HubAnchor_First, HLSM_AreaNext_First, HLSM_HubAfterSet_First, and under Codeunit isolation HLSM_HubAfterSetCodeunit_First).",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2801:"HLSM Run Anchor"/HLSM_RunAnchor_First"#, r#"corpus-pr2801:"HLSM Run Anchor"/HLSM_RunAnchor_Second"#, r#"corpus-pr2801:"HLSM Run After Set"/HLSM_RunAfterSet_First"#, r#"corpus-pr2801:"HLSM Run After Set"/HLSM_RunAfterSet_Second"#, r#"corpus-pr2801:"HLSM Hub Anchor"/HLSM_HubAnchor_First"#, r#"corpus-pr2801:"HLSM Area Next"/HLSM_AreaNext_First"#, r#"corpus-pr2801:"HLSM Hub After Set"/HLSM_HubAfterSet_First"#, r#"corpus-pr2801:"HLSM Hub After Set CU"/HLSM_HubAfterSetCodeunit_First"#],
        since: "2026-12-25",
    },
}
