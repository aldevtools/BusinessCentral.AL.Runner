ApplicationIdentifierSandboxFin => {
    id: "application-identifier-sandbox-fin",
    assumed: "`Session.ApplicationIdentifier()` is 'FIN' on a sandbox server, so System Application's `IsOnPrem` is No there (al-builtins native/registry.rs). Flagged: a call on the default sandbox environment that no measured server answers. With `--environment onprem` the answer is 'NAV', unflagged.",
    tests: "The corpus CI's BC 27.5, 28.5 and 29.0 servers and a Windows BC nightly gave 'FIN' (corpus tests/facts-changes.tsv); no Microsoft test run here.",
    probe: "Corpus PR 2655 (merged on corpus master, not yet in the pin): codeunit 61293 `PV Environment Testability`, default_is_onprem, saas_true_is_onprem, saas_false_is_onprem and sandbox_is_onprem all No; session-system/TestEnvironmentUserTenantContracts.al:235 ApplicationIdentifier 'FIN', :152 IsOnPrem false.",
    awaiting: Awaiting {
        issues: &[12168],
        cases: &[r#"corpus-pr2655:"PV Environment Testability""#],
        since: "2026-12-26",
    },
    awaited_cover_gates: true,
}
