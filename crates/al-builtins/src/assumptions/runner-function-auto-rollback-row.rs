RunnerFunctionAutoRollbackRow => {
    id: "runner-function-auto-rollback-row",
    assumed: "Where runner-function-range-commit or an entry beside it serves a number sequence, it is served too, on Business Central 28 only (al-version `runner_function_forms_measured`; 27, 29 and every other version keep the refusal), under al-runner's own test runner with TestIsolation = Function (--isolation test), when a test before the one that drew ran under TransactionModel::AutoRollback and did nothing but write rows (al-vm `storage_checkpoint/runner_rollback.rs` `Log::end_test`). Refused at the later call: such a test that also made a NumberSequence or IsolatedStorage call, committed, ran a codeunit or a report, or trapped an error; one between the draws and a read; and the drawing test itself under AutoRollback.",
    tests: "No Microsoft test runs under a runner codeunit with TestIsolation = Function on the corpus. al-runner issue 10628: later tests of a codeunit read a number sequence, and a test before the draws wrote a row under AutoRollback, under --isolation test.",
    probe: "Planned, no corpus pull request yet: tests/al-language-isolation-probe/src/SqFailedTestFunction.al, under runner codeunit 61300 (TestIsolation = Function): a test under AutoRollback inserts a row, the next one draws. A local Business Central 28.4 (W1, on Linux) reads the same under two runner codeunits with TestIsolation = Function and = Codeunit.",
    awaiting: Awaiting {
        issues: &[10628],
        cases: &["no-open-probe:SqFailedTestFunction"],
        since: "2026-12-30",
    },
}
