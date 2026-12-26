DisabledTestIsolatedKeyNextCodeunit => {
    id: "disabled-test-isolated-key-next-codeunit",
    assumed: "After a test codeunit that declares RequiredTestIsolation = Disabled (not a test runner codeunit's TestIsolation = Disabled), whose tests all passed, none after a refused step, and whose session rolled no transaction back, the next test codeunits find a Module scope isolated storage key as it was set, when the key was absent as the codeunit started and its one change in the codeunit was one IsolatedStorage.Set of a Text value in a test method body, with or without a Commit statement (al-vm `Session::isolated_keys_only_set`; al-testrun runtime/numbers_taken.rs `disabled_unpinned`). Flagged: every test whose run makes an IsolatedStorage call that names such a key in a session that starts from what that codeunit or a later one left (al-vm `Baseline::isolated_from_disabled`, `Session::check_isolated_from_disabled`). A later codeunit that did not run to a known result ends the following of the key when what it runs can change isolated storage, or is not fully known (al-testrun runtime/carry_after.rs `follow`, runtime/not_run_link.rs `changeable_storage`). Not covered, main's refusal of the later readers: SetEncrypted, a SecretText value, Delete, a second Set, a key that existed before, the Company and user scopes, a Set in OnRun, a failed or refused test, a rollback, a runner's TestIsolation = Disabled.",
    tests: "No Microsoft test.",
    probe: "corpus PR 2364 (open): tests/al-language/testing/requiredtestisolation/CarryClock.al, codeunit \"CCK Hub Dis B\" B1_Read finds the key \"CCK Hub Dis A\" set, with no Commit. corpus PR 2492 (open): tests/al-language/codeunits/run-onrun/SeqDisabledNextCodeunit.al, \"SQDN X Contains\" X_KeyIsThere finds the key \"SQDN X Sets\" set and committed.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2364:"CCK Hub Dis B""#, r#"corpus-pr2492:"SQDN X Contains""#],
        since: "2026-12-26",
    },
}
