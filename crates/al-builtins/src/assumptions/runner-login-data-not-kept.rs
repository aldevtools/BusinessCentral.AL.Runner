RunnerLoginDataNotKept => {
    id: "runner-login-data-not-kept",
    assumed: "In the session runner 130450 runs its codeunits in after the hub's held login, the login runs once. Where the runner can use neither that login's session state nor the data it ran on (a row with no bytes form, or that login left an image this codeunit cannot take: the data is kept only when there is no image), a later codeunit runs the login again on the current data and drops its writes. The tests of that codeunit that touch a table the login wrote or read one of its SingleInstance codeunits carry the mark: what such a login sets on data an earlier codeunit changed can differ from what the session's one login set.",
    tests: "No Microsoft test.",
    probe: "Corpus PR 2801 (open, branch joined-full-run-3), HeldStateMoreTests.al, measures that a second codeunit of that session reads the state the one login left, also after an earlier codeunit changed it (HLSM_RunAnchor_Second, HLSM_RunAfterSet_Second). Still to measure: a login whose state follows from rows an earlier codeunit changed.",
    awaiting: Awaiting {
        issues: &[11837],
        cases: &[r#"corpus-pr2801:"HLSM Run Anchor"/HLSM_RunAnchor_Second"#, r#"corpus-pr2801:"HLSM Run After Set"/HLSM_RunAfterSet_Second"#],
        since: "2026-12-25",
    },
}
