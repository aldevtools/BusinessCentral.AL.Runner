RunnerFunctionReportSteps => {
    id: "runner-function-report-steps",
    assumed: "Where runner-function-report-run serves a number sequence, it is served too, on Business Central 28 only (al-version `runner_function_forms_measured`; 27, 29 and every other version keep the refusal), under al-runner's own test runner with TestIsolation = Function (--isolation test), when the report has an AL Commit(), a Codeunit.Run (that ended well, or a guarded one that failed), an error trapped by asserterror, or another report in its own code: no number is undone, also none that the report, the run or the inner report took (al-vm `storage_checkpoint/runner_rollback.rs` `Log::note_inside_report`). The test itself starts the report by Report.Run of its number, or by Report.SaveAs of its number without parameters as Xml; an inner report is started in the same way. A Commit() may also stand in the codeunit or the inner report that the report runs. Refused at the later call: the same steps in a report started by Report.RunModal, saved as Pdf or started inside a Codeunit.Run, and a run, a trapped error or a report inside the codeunit or the inner report.",
    tests: "No Microsoft test runs under a runner codeunit with TestIsolation = Function on the corpus. al-runner issue 10628: later tests of a codeunit read a number sequence after a report that commits or runs a codeunit, under --isolation test.",
    probe: "Planned, no corpus pull request yet: tests/al-language-isolation-probe/src/SqFailedTestFunction.al, under runner codeunit 61300 (TestIsolation = Function): a report with a Commit(), with a run, with each kind of trapped error and with an inner report, and one saved as Xml whose data item runs a codeunit. A local Business Central 28.4 (W1, on Linux) reads the same under two runner codeunits with TestIsolation = Function and = Codeunit.",
    awaiting: Awaiting {
        issues: &[10628],
        cases: &["no-open-probe:SqFailedTestFunction"],
        since: "2026-12-30",
    },
}
