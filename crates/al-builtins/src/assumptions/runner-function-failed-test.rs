RunnerFunctionFailedTest => {
    id: "runner-function-failed-test",
    assumed: "Where runner-function-range-commit or an entry beside it serves a number sequence, it is served too, on Business Central 28 only (al-version `runner_function_forms_measured`; 27, 29 and every other version keep the refusal), under al-runner's own test runner with TestIsolation = Function (--isolation test), when the test that drew, or a test of the codeunit before it, failed with an error its body raised: no number is undone (al-vm `storage_checkpoint/runner_rollback.rs` `Stretch::failed_steps`). The failed test has only NumberSequence.Next and Range that took their numbers, AL Commit() statements, rows and reads. A failed test between the draws and a read that changed nothing keeps them too, read or not (`Log::failed_unread`). Refused at the later call: a failed test with a Codeunit.Run, a trapped error, a report or another step; one whose draw failed; one under another TransactionModel than AutoCommit; one whose failure is not trusted, or that was itself refused; and one between the draws and a read that wrote a row, drew or committed.",
    tests: "No Microsoft test runs under a runner codeunit with TestIsolation = Function on the corpus. al-runner issue 10628: later tests of a codeunit read a number sequence after a test that failed, under --isolation test.",
    probe: "Planned, no corpus pull request yet: tests/al-language-isolation-probe/src/SqFailedTestFunction.al, under runner codeunit 61300 (TestIsolation = Function): the test that draws fails, a test before it fails, and a test between the draws and a read fails. A local Business Central 28.4 (W1, on Linux) reads the same under two runner codeunits with TestIsolation = Function and = Codeunit.",
    awaiting: Awaiting {
        issues: &[10628],
        cases: &["no-open-probe:SqFailedTestFunction"],
        since: "2026-12-30",
    },
}
