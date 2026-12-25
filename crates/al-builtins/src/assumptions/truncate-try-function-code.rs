TruncateTryFunctionCode => {
    id: "truncate-try-function-code",
    assumed: "The error of a Truncate in a TryFunction whose result is used (\"Truncate is not supported in try functions.\") has the code DB:Ok, which GetLastErrorCode answers: through a Record variable or a RecordRef, directly in the function or in a procedure it calls. Marked where GetLastErrorCode reads it; a test that reads only its text stays clean.",
    tests: "al-runner issue 11182.",
    probe: "Corpus pull request 2487 (merged to the corpus master in its batch, pull request 2510): tests/al-language/permissions/testpermissions/InherentLowerCaseTruncate.al:180-190 (a Record variable, directly in the function).",
    awaiting: Awaiting {
        issues: &[11182],
        cases: &[r#"corpus-pr2487:"LT IX Truncate"/TryFunctionCode"#],
        since: "2026-12-25",
    },
}
