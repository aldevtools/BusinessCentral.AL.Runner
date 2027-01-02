StartSessionTimeoutNotReached => {
    id: "startsession-timeout-not-reached",
    assumed: "Under Disabled test isolation, a session started with a Timeout that ends before that Timeout runs as one started without it. Served for the four overloads, `StartSession(.., Timeout)`, `(.., Timeout, Company)`, `(.., Timeout, Company, Record)` and `(.., Company, Record, Timeout)`, as a statement and with the value used, and for a Timeout given as a Duration, an Integer or a BigInteger. A Timeout of 0 or a negative one does not stop a session that ends by itself. A session whose company open fails does not start, as without a Timeout: the function answers false and the statement raises the error. A session whose codeunit ends with `Error` and a non-empty string literal as its only argument rolls back as in entry `failed-session-rolls-back`; with any other error main's refusal stays. Also refused: a session that still runs at its Timeout (BC stops it there while the caller runs on: measured, but a session that runs alongside the caller is not modelled), a session that waits with Sleep, whatever its Timeout, and a call with a Timeout in the codeunit of a started session.",
    tests: "No Microsoft test: al-runner issue 12843, and a public partner app that passes a session timeout to StartSession (3 tests). Measured on a local BC of the 28 series minor 5 only: the 29 tests of corpus PR 3254. A session that outlives its Timeout was measured on the newest major only, Y30StartSessionIsolDisabled.al Y30_StartSession_Timeout on branch al-runtime-rs-probe-y30-session.",
    probe: "Corpus PR 3254 (draft, open), tests/al-language/datatypes/session/startsession-timeout/StartSessionTimeoutTests.al. Corpus PR 3215 (open) has one more statement call with a Timeout.",
    awaiting: Awaiting {
        issues: &[12843],
        cases: &[
            r#"corpus-pr3254:"LT STO Tests""#,
            r#"corpus-pr3215:"LT SOE Tests"/StartSession_StatementInTry_WithTimeout_ReturnsWrappedError"#,
        ],
        since: "2026-10-31",
    },
}
