RunnerFunctionAutoRollbackRow => {
    id: "runner-function-auto-rollback-row",
    assumed: "Where runner-function-range-commit or an entry beside it serves a number sequence, it is served too, on Business Central 27, 28 and 29 only (al-version `runner_function_forms_measured`; every other version keeps the refusal), under al-runner's own test runner with TestIsolation = Function (--isolation test), when a test before the one that drew ran under TransactionModel::AutoRollback and did nothing but write rows, and an AL Commit() ran after it and before the first draw (al-vm `storage_checkpoint/runner_rollback.rs` `Log::end_test`). Refused at the later call: a draw without such a Commit(); such a test that also made a NumberSequence or IsolatedStorage call, committed, ran a codeunit or a report, or trapped an error; one between the draws and a read; and the drawing test itself under AutoRollback.",
    tests: "No Microsoft test runs under a runner codeunit with TestIsolation = Function on the corpus. al-runner issue 10628: later tests of a codeunit read a number sequence, and a test before the draws wrote a row under AutoRollback, under --isolation test.",
    probe: "Corpus PR 3105 (merged, not in the pin; run 52822958243: its three jobs \"BC WebService\", which run these cells, read them alike on every supported major), under runner codeunit 61300 (TestIsolation = Function). C: a sequence of the company, F: CompanySpecific false. tests/al-language-isolation-probe/src/SqReportStepsFunction.al, codeunit \"LT SQRP M1 F\": a test under AutoRollback inserts a row, the next one does a Commit() and a Next, and two later tests read.",
    awaiting: Awaiting {
        issues: &[10628],
        cases: &[r#"corpus-pr3105:"LT SQRP M1 F""#],
        since: "2026-12-30",
    },
}
