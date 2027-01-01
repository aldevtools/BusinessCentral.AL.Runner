TruncateTryFunctionCode => {
    id: "truncate-try-function-code",
    assumed: "The error of a Truncate in a TryFunction whose result is used (\"Truncate is not supported in try functions.\") has the code DB:Ok, which GetLastErrorCode answers: through a Record variable or a RecordRef, directly in the function or in a procedure it calls. Marked where GetLastErrorCode reads it; a test that reads only its text stays clean.",
    tests: "al-runner issue 11182.",
    probe: "Corpus pull request 2779 (open): tests/al-language/error-handling/tryfunction/TestRecordTruncateTry.Codeunit.al, Truncate_InsideATryFunction_HasTheErrorCodeDbOk (a Record variable, a procedure the function calls, a RecordRef). Corpus pull request 2487 (merged in pull request 2510): tests/al-language/permissions/testpermissions/InherentLowerCaseTruncate.al:180-190 (the Record variable). The same answers on a local BC of the 28 series, minor 5 (2026-12-25).",
    awaiting: Awaiting {
        issues: &[11182],
        cases: &[
            r#"corpus-pr2779:"Test Record Truncate Try"/Truncate_InsideATryFunction_HasTheErrorCodeDbOk"#,
            r#"corpus-pr2487:"LT IX Truncate"/TryFunctionCode"#,
        ],
        since: "2026-12-25",
    },
}
