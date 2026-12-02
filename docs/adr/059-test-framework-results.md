# ADR-058: Results of BC 29 test framework features: skipped tests and data-driven test cases

- Status: Accepted (owner, 2026-10-30)
- Date: 2026-10-30

## Context

BC 29 (runtime 18.0) adds two test framework features that change the shape of a test result.

1. **Test handlers.** A test codeunit names handlers in its `TestHandlers` property (values of the system enum
   `TestHandler`, 2000000023, each implementing `ITestHandler`). `TestHandlerContext.Skip(Reason)` called in
   `OnBeforeTestProcedureRun` (or `OnBeforeTestCaseRun`) keeps the test body from running, and the test is
   reported as skipped (corpus `the file header of corpus:"LT BI TF Tests"`, `:56`, `:125`).
   Our runner has three outcomes: Pass, Fail, NotRun. NotRun means "the runner refused or could not run it". JUnit
   writes NotRun as `<skipped>`, and the corpus ratchet and every count treat it as a gap of the runner.
   A test skipped by a handler is not a gap: real BC skips it too.
2. **Data-driven tests.** A procedure with `[TestDataSource(Codeunit, DataSet)]` and no `[Test]` runs once per
   case that the data source's `ITestDataSource.ListTestCases` returns (Microsoft's docs; corpus
   `corpus:"LT BI TF DS Tests"/BiTf_Ds_Rows`, not asserted: on the Linux corpus CI every such codeunit ended its session).
   Our result is one row per test procedure (`CaseId` = codeunit id and procedure name). One procedure now has
   many results, and the name of each result row (procedure name, case name, both, index) is not known.

Until this is decided, the runner refuses both: a codeunit with `TestHandlers`, or any extension of
`DefaultTestHandler`, has all its tests reported as not run, and a data-driven test is one not-run row under
its procedure name (`al-testrun` `runtime/run.rs`, `test_handlers_refusal`, `data_driven_tests`).

## Decision (proposed)

1. Add a fourth outcome, `Skipped(reason)`, for a test that BC itself skips (today only `TestHandlerContext.Skip`).
   It is written to JUnit as `<skipped message="...">` like NotRun, but it counts as matching BC: the ratchet and the
   pass rate count it apart from refusals, and `--top-refusals`, `--explain` and the not-run counts leave it out.
2. A data-driven test gives one result per test case. The `CaseId` gets an optional case part. The JUnit
   `name` and the console line use the shape Microsoft's test runner writes for a case. That shape is not
   known yet; it must come from a probe on a Windows container (see the probe list in the hand-off note)
   before this part is built. Until then, data-driven tests stay refused.
3. Both changes touch the result model shared by `al-test-cli` and `al-runner` (`al-testrun` `Outcome`,
   `CaseId`, JUnit and JSON writers, the `--affected` store, the ratchet). They are built behind this ADR only.

### Note, 2026-12-01: the first use of `Skipped` (al-runner issue 6924)

`Outcome::Skipped` is built, for a shape decision 1 does not name: a test the test runner codeunit of the run skips,
because its `OnBeforeTestRun` answered false (corpus:"LT RP Reader"/P1_FalseFromOnBeforeTestRun: neither the body nor
`OnAfterTestRun` runs). Such a test had no row before. It is the only shape that gives `Skipped` today
(`al-testrun` `runtime/accounted.rs`); its row keeps the assumption marks the skip decision ran through.
`TestHandlerContext.Skip` still gives NotRun (`runtime/test_handlers.rs`). In al-runner, `Skipped` is counted apart
(`skipped` in the JSON document and the summary line) and does not change the exit code. al-test-cli does not follow
decision 1 yet: its pass-rate report, the not-passing list and the rename map count `Skipped` as not run.

## Consequences

- Test codeunits that use `TestHandlers` or `[TestDataSource]` can be supported without being counted as runner
  gaps (skips) and without losing per-case results.
- Every consumer of `Outcome` must handle the new variant (exhaustive matches make the compiler list them).
- The JUnit row names of data-driven cases depend on a probe; picking a shape before it would be a guess.

## Conformance

- `crates/al-test-cli/tests/suite/test_framework_refusals.rs`: the refusals that hold until this ADR is accepted.
- `crates/al-test-cli/tests/suite/data_driven_tests.rs`: decision 2 as built (2026-10-30). The row shape is
  `Procedure[identifier]`, pinned by the file header of `corpus:"LT BI DD Calls"` (corpus
  PR 861: the BC 29 reference run in it) and the result names of the corpus CI on BC 29. No `CaseId` field was
  added: the case name is the test name of the row, so every consumer of the result model works unchanged.

## Note (2026-10-31): unpinned error texts, opt-in (al-runner issue 6487)

Additive; the status is unchanged. By default a test that ends on an error whose text is not pinned stays **not run**
(`The test result of an error whose text is not pinned`). With `ALRUNNER_REPORT_UNPINNED_ERRORS=1`, `al-runner` reports
it as **failed**, its message starting with `[error text not pinned]` (`al_builtins::native::UNPINNED_FAILURE_MARK`). No
new `Outcome` variant: it is `Outcome::Fail`. The summary line, every JUnit `testsuite` (property
`report_unpinned_errors`) and the `--output-json` document (`reportUnpinnedErrors`, `unpinnedErrorFailures`) say the
switch is on, and it is part of the `--affected` options hash. Such a run is not a conformance result: `al-test-cli`
never sets it, so the corpus ratchet is unchanged. Tests: `crates/al-testrun/tests/suite/report_unpinned_errors.rs`,
`crates/alrunner-cli/src/unpinned.rs`.
