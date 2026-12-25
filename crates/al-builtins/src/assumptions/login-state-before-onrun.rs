LoginStateBeforeOnRun => {
    id: "login-state-before-onrun",
    assumed: "Between the login of a test session and the OnRun of a test codeunit BC sets two kinds of session state back. Runner 130450 starts each codeunit with the language the session began with, not the one the login set; the WorkDate stays the login's. On BC's TestRunnerHub, in the session whose one login is held, OnRun reads no last error although the login left one; under runner 130450 OnRun of the first codeunit reads the login's last error. Marked only when the login had changed what is set back. Measured on Business Central 28.5; every other version, Business Central 27 included, takes that value and is marked the same way.",
    tests: "No Microsoft test. Local Business Central of the 28 series, minor 5: a standalone app with the login and the tests of the probe.",
    probe: "The app pair tests/al-language-held-state-login and tests/al-language-held-state of the corpus, HeldStateMoreTests.al: the language under runner 130450 in OnRun and in both tests of a codeunit (HLSM_RunAnchor_First, HLSM_RunAnchor_Second), the same after an earlier codeunit set another language (HLSM_RunAfterSet_First, HLSM_RunAfterSet_Second); the last error in OnRun on the TestRunnerHub (HLSM_HubAnchor_First, HLSM_AreaNext_First, HLSM_HubAfterSet_First). The corpus pull request that holds the two apps is not open yet.",
    awaiting: Awaiting {
        issues: &[],
        cases: &["no-open-probe:LoginStateBeforeOnRun"],
        since: "2026-12-25",
    },
}
