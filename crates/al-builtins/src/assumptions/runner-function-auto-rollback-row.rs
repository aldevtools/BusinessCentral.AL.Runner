RunnerFunctionAutoRollbackRow => {
    id: "runner-function-auto-rollback-row",
    assumed: "Where runner-function-range-commit or an entry beside it serves a number sequence, it is served too, under al-runner's own test runner with TestIsolation = Function (--isolation test), when a test before the draws, or between them and the read, ran under TransactionModel::AutoRollback and did nothing but read and write rows, or not even that (al-vm `storage_checkpoint/runner_rollback.rs` `Stretch::only_reads_and_rows`). Refused at the later call: such a test that also changed a number sequence or an isolated storage key, committed, ran a codeunit or a report, trapped an error or failed; and the drawing test itself under AutoRollback.",
    tests: "No Microsoft test runs under a runner codeunit with TestIsolation = Function on the corpus. al-runner issue 10628: later tests of a codeunit read a number sequence, and a test before the draws wrote a row under AutoRollback, under --isolation test.",
    probe: "Corpus PR 3105 (merged, not in the pin; run 52822958243: its three jobs \"BC WebService\", which run these cells, read them alike on every supported major) and corpus PR 3133 (merged, not in the pin; run 52899999937, its three jobs \"BC WebService\", alike too), under runner codeunit 61300 (TestIsolation = Function). C: a sequence of the company, F: CompanySpecific false. tests/al-language-isolation-probe/src/SqReportStepsFunction.al, codeunit \"LT SQRP M1 F\": a test under AutoRollback inserts a row, the next one does a Commit() and a Next, and two later tests read. SqReportLevelsFunction.al, codeunits \"LT SQRL M2 C\" (the draw without a Commit()), \"M3 F\" (after two such tests) and \"M5 F\" (such a test, which also reads the sequence, between the draws and the reads).",
    awaiting: Awaiting {
        issues: &[10628],
        cases: &[r#"corpus-pr3105:"LT SQRP M1 F""#, r#"corpus-pr3133:"LT SQRL M2 C""#, r#"corpus-pr3133:"LT SQRL M3 F""#, r#"corpus-pr3133:"LT SQRL M5 F""#],
        since: "2026-12-30",
    },
}
