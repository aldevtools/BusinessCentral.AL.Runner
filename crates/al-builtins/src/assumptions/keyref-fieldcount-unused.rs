KeyrefFieldcountUnused => {
    id: "keyref-fieldcount-unused",
    assumed: "`KeyRef.FieldCount()` called as a plain statement, on a local KeyRef variable with an empty argument list, does not compile: AL0192 `The return value must be used for the method 'FieldCount'` at the call (al-sema `check/unused_return.rs`). `N := KR.FieldCount();` compiles. The call without parentheses, a KeyRef parameter or global, and every other method whose result is not used are not judged and compile as before. A compile refusal ends before any test runs, so it carries no flagged-pass mark.",
    tests: "No Microsoft test. Outside report al-runner issue 9585: its repro gives AL0192 at the statement on AL compilers 16.2.28.57946 (runtime 16.0), 17.0.34.45391 (17.0) and 18.0.43.1464 (18.0), each with the System.app of its own release; the assigned form compiles on all three.",
    probe: "Wanted: a must-not-compile case `<n>-keyref-fieldcount-unused.al` with `// @expect AL0192 | The return value must be used for the method 'FieldCount'` (listed for the probe writer; no corpus pull request yet). The awaited file name is the planned one; the probe's pull request sets its number here.",
    awaiting: Awaiting {
        issues: &[9585],
        files: &["tests/must-not-compile/cases/keyref-fieldcount-unused.al"],
        since: "2026-11-29",
    },
}
