---
title: "Reading results"
weight: 40
---

A pass or a failure is meant to match real Business Central. When AL Runner cannot
be sure, it reports the test as **not run** and gives the reason. It never
guesses.

## Pass, fail, not run

**A pass** means the test ran to its end without an error.

**A failure** means the test ran and raised an error or failed an assertion, and
no earlier refused test can explain it. Without test data, Microsoft's tests fail
mostly on missing setup data, and the `Tests:` line says so.

**Not run** means AL Runner refused the test. The test neither passed nor failed.
There are three kinds:

1. A feature is missing.
2. A behavior is not measured on real Business Central yet.
3. The test failed, but the failure is not trusted. An earlier test in the same
   codeunit did not run to its end, and it could have changed what this test sees:
   a table it reads, the codeunit's shared state, or the sequence of random
   numbers. The reason says "this failure is not trusted" and keeps the original
   error. A test stopped by the time limit counts as such an earlier test.

**A test codeunit's `OnRun` trigger** has no row of its own. AL Runner reports it
as Microsoft's Test Runner app does (runner codeunit 130450, used by
BcContainerHelper and AL-Go), on every BC version. When `OnRun` raises an error,
the codeunit is skipped: none of its tests has a row, and the run does not fail
because of it.

## All outcome labels

| Label | Meaning | Counts for the exit code as |
|---|---|---|
| passed | The test ran to its end without an error. | a pass |
| flagged | A pass that relies on an unprobed assumption (see below). | a pass |
| stubbed | With `--tdd`: the test ran a stub for a procedure that does not exist yet. It also passed or failed. | its own pass or failure |
| failed | The test raised an error or failed an assertion. | 1 |
| not run | AL Runner refused the test and gives the reason. | 7 (8 when the .NET helper could not be used) |
| not trusted | A failure that an earlier refused test could explain. It is reported as not run. | 7 |
| timeout | The time limit stopped the test. It is reported as not run, with `Test exceeded <N>s timeout.` | 7 |
| skipped by the test runner | The test runner codeunit's `OnBeforeTestRun` answered false for the test, so neither the test nor `OnAfterTestRun` ran. AL Runner lists it so no test vanishes. Reason: `skipped by the test runner: its OnBeforeTestRun answered false`. In `--output-json` it has `status: "skipped"` and `skipped: true` and counts in `skipped`; in JUnit it is `<skipped message="..."/>`. | nothing |
| skipped | With `--affected`: the change cannot affect the test, so it did not run and keeps its stored outcome. | 1 when it failed last time, else nothing |
| not selected | With `test-microsoft`: the test does not reach your extension, so it did not run. | nothing |
| `disabled_by_microsoft` | A mark, not an outcome: Microsoft's list of disabled tests names the test. It still runs. `--parity` skips it. | its own outcome |

In `--output-json`, a timed-out test has a `clock` field: `cpu` when its CPU time
passed the limit, `virtual` when the time its `Sleep` calls asked for did. `Sleep`
does not wait, so a `virtual` stop takes less real time than the limit.

## Flagged passes

Some behavior is built before a test in the corpus measures it on real Business
Central. This happens only when Microsoft's own tests need that behavior. Each
such behavior is registered as an unprobed assumption. A pass that ran through one
is a **flagged pass**, counted apart:

- The `Tests:` line reads `N passed (M flagged: rely on unprobed assumptions)`.
- `--verbose` marks each such test `(flagged)`.
- `--explain TEST` lists the assumptions and the probe that would settle each.
- `--junit` lists the assumption ids in an `assumptions` property.
- `--output-json` rows and `serve` `test` lines list the same ids in `assumptions`,
  beside `flagged`.
- `--top-assumptions [N]` ranks the assumptions a run went through.
- `al-runner --list-assumptions` describes all of them, with the counts of the last run.

### Order hints: fresh state per test codeunit by default

Business Central runs all test codeunits of a run in one session, one after the
other. The globals of a `SingleInstance` codeunit, and the numbers a test took from
a `NumberSequence`, carry from one test codeunit to the next.

By default AL Runner does not follow that order (ADR-070, the isolated mode; owner
decision of 2026-11-09). The header line `Order mode: isolated` (`orderMode` in
JSON and in each JUnit test suite) says so; with `--strict-order` or `--stability`
it reads `bc`. Every test codeunit starts with fresh SingleInstance state
and with the NumberSequence values the install code left. The codeunits run in
parallel and nothing runs again. A test should not depend on state or numbers
another test codeunit left. Within one test codeunit, Business Central's order is
always kept. Codeunits with `RequiredTestIsolation = Disabled` still hand their
database rows to the later codeunits.

Two reports say where the result may differ from Business Central's:

- **Order hint.** A failed test that read a SingleInstance global an earlier test
  codeunit would have set to another value gets a hint. It names the SingleInstance
  codeunit, its app and publisher, the global, the test codeunit that sets it, and
  the option `--strict-order`. It is printed under the failure, written to the
  JUnit property `orderHint` and to `orderHint` on the test's `--output-json` row
  (in `serve`: the summary's `orderHints`). A passing test gets no hint. A failed
  test that took NumberSequence numbers from a sequence an earlier test codeunit of
  its session also took from gets the hint too ("this test took numbers from
  sequence S after test codeunit X took some on BC").
- **Passing tests that read carried state.** A passing test that read such a
  global (or comes after a test of its codeunit that read it) gets the JUnit
  property `singleInstanceCarried`, and the run prints one line: "N passing tests
  read SingleInstance state that an earlier codeunit would have left differently
  on BC. --strict-order runs BC's order." On Business Central the test may fail.

  ```
  FAIL   50972 Order Cli Reader.ReadsTheFlag: flag is empty
            order hint: this test read global Flag of SingleInstance codeunit 50961 "Order Cli State" (app Order by Me), which test codeunit 50971 "Order Cli Setter" sets before this test on BC; each test codeunit starts with fresh SingleInstance state here; --strict-order runs the test codeunits in BC's order
  ```

Under `--strict-order --isolation test` every `NumberSequence` call of a test
codeunit after one whose tests can take numbers is refused, and its test is
reported as not run: what Business Central leaves of the numbers under
TestIsolation = Function is not measured yet.

With `--test-suites` each suite is a session of its own: the hints and the summary
line then look only at the earlier codeunits of the same suite. It changes nothing
else in the default mode.

`--strict-order` (in `serve`: the `runTests` field `strictOrder`) runs the test
codeunits in Business Central's order: the state and the numbers carry (see
"Business Central's order" below). A `--stability` run's base variant runs in
Business Central's order; the `fresh` value of `isolation.singleInstance` runs the
default isolated order.

### Business Central's order (`--strict-order`)

Business Central runs all test codeunits of a run in one session. The globals of a
`SingleInstance` codeunit that one test codeunit left are still there when the
next test codeunit starts, and so are the rows a codeunit with
`RequiredTestIsolation = Disabled` committed and the numbers its tests took.

With `--strict-order` (ADR-070) AL Runner runs each Business Central session as
one walk: its test codeunits run one after the other on one thread, in Business
Central's order, and the state carries from one codeunit to the next. The
codeunits the TestRunnerHub runs come first, then those runner 130450 runs; the
SingleInstance state starts fresh at that switch, as these are two sessions on
Business Central. Different sessions run in parallel with each other. Nothing runs
twice, so the reported result is the one in Business Central's order.

Where AL Runner cannot follow that order:

- **A codeunit stops the session.** A test refused while it ran, a test the time
  limit stopped, a codeunit none of whose tests ran, or a panic: Business Central
  ran that work to its end, and what it left is not known here. Every later
  codeunit of the session runs; its passes are flagged passes and its failures
  flagged failures, with the assumption `ran-after-refused-step` (ADR-083). Each
  names the step in one line, `ran after refused <what> (<reason>); the missing
  state may cause this`: the last line of a failure's message, and for a pass or a failure the
  JUnit property `ran_after_refused` and the JSON field `ranAfterRefused`.
- **A runner 130450 codeunit next to the TestRunnerHub's writers.** Whether
  Business Central runs the codeunits of runner 130450 before or after those of
  the TestRunnerHub is not measured. A runner 130450 codeunit is not run, with
  that reason, when it read a table that a TestRunnerHub codeunit wrote, and that
  codeunit comes after it in its suite. For a runner 130450 codeunit with handler
  functions, every TestRunnerHub codeunit of the session counts. Isolated storage
  or a number sequence that a `RequiredTestIsolation = Disabled` codeunit changed
  still refuses every runner 130450 codeunit that reads it.

The cost: a session uses one core, so a run that is one session runs on one thread.

`AL_TEST_THREADS=1` runs one test codeunit at a time, but each one still starts with
fresh SingleInstance state. It does not reproduce Business Central's order; only
`--strict-order` does.

#### One session per test suite (`--test-suites`)

Everything above assumes Microsoft's default: all test codeunits of a run in one
session. Some pipelines run one test-tool run per Business Central test suite
instead (ALOps does: one `ALOpsAppTest` step per suite, each in its own client
session). There, SingleInstance state never reaches another suite.

Tell AL Runner where the suites are with `--test-suites FILE` (in `serve`: the
`runTests` field `testSuites`). The file format and how to make it from your test
suites are in the [CLI reference](cli-reference.md#test-suites-file). Then:

1. Each suite is a session of its own. A codeunit is order dependent only on a
   codeunit listed before it in its own suite. The order is the file's order.
2. By default everything still runs in parallel and the order hints name only a
   codeunit of the test's own suite. With `--strict-order` each suite is one walk
   in the file's order, and the suites run in parallel.
3. A codeunit in no suite runs as a session of its own. It is never linked to
   another codeunit.
4. A codeunit listed in several suites has one result. With `--strict-order` it
   runs in the walk of each suite, and the first suite in the file gives its result.
5. `--stability` lists as order dependent only tests that depend on a codeunit of
   their own suite.

Without `--test-suites` the whole run is one session, as before.

How to fix such a test:

1. Make the test set up what it reads. Call the setup procedure in the test, or
   in the codeunit's own `Initialize()`, and do not rely on an earlier codeunit having
   done it.
2. Clear the state. Add a procedure to the `SingleInstance` codeunit that clears its
   globals, and call it in `Initialize()` (or at the end of each test).

## Errors whose text is not pinned

Some errors are known to happen, but the corpus does not pin the exact text
Business Central gives. By default, a test that ends on such an error is **not run**,
with the reason `The test result of an error whose text is not pinned`. A made-up
text would otherwise stand in its result.

Set `ALRUNNER_REPORT_UNPINNED_ERRORS=1` to report such a test as **failed** instead
(opt-in, issue 6487). The test did run and fail; only the wording is not known.

- Its failure message starts with `[error text not pinned]`, in the console,
  `--junit` and `--output-json`.
- The `Tests:` line ends with `(ALRUNNER_REPORT_UNPINNED_ERRORS=1: N failed with an error
  text that is not pinned, reported instead of not run; not a conformance result)`.
- `--junit` has a `report_unpinned_errors` property with value `1` on every `testsuite`.
- `--output-json` has `reportUnpinnedErrors: true` and `unpinnedErrorFailures: N`.
- Any other value, or no variable, keeps the default.

A run with the variable set is not a conformance result. Use it in CI when a failure
is more useful to you than a refusal.

## Finding out why

```bash
al-runner test ./MyApp ./MyApp.Test --top-refusals          # most common not-run reasons
al-runner test ./MyApp ./MyApp.Test --top-failures          # most common failure messages
al-runner test ./MyApp ./MyApp.Test --refusal-detail TEXT   # reasons that contain TEXT
al-runner test ./MyApp ./MyApp.Test --explain TestName      # one test in detail
al-runner test ./MyApp ./MyApp.Test --timings               # where the time went
```

`--explain` runs one test (its name, or a part of it that only one test has) and
prints its outcome. For a failure or a refusal it also prints the routines and
source lines the test left from:

```
BC 27.5.46862.56249: test Wrong in codeunit 50100 (Demo Calc Tests)
runtime: FAIL
error: Expected 80 but got 90
code: Dialog
AL call stack (GetLastErrorCallStack form):
  "Demo Calc Tests"(CodeUnit 50100).Wrong line 5 - Demo.Test by Me version 1.0.0.0
raised in (innermost first):
  codeunit 50100 "Demo Calc Tests".Wrong
    at Demo.Test: src/CalcTests.Codeunit.al:20:13
```

### A test that fails on an unhandled page

AL code often catches an error and then shows it on a page, such as the Error
Message page. In a test without a handler for it, the failure names the page and
not the error. For a failure on any UI call that no handler took, the runner
also prints the errors from that test:

```
FAIL    50202 Page Tests.CaughtThenPage: Unhandled UI: ModalPage 50200
          caught before the failure: its ID is already assigned ("Posting"(CodeUnit 50201).Fail line 2 - ...)
          "Page Tests"(CodeUnit 50202).CaughtThenPage line 6 - ...
```

It shows the last three errors that AL code caught, newest first, and the first
three errors collected with `ErrorBehavior::Collect`, and says how many more
there were. Errors that AL code only logged through the Error Message
Management codeunit, without raising them, are not shown.

The test's result and `GetLastErrorText` do not change. `--output-json` has the
lines in `errorsBeforeFailure`, and `--junit` has one `errorBeforeFailure`
property per line.

## Time per AL routine

`--timings` stops at the test codeunit. To see which AL routines a slow run spends
its time in, write a profile and open it in VS Code:

```bash
al-runner test ./MyApp ./MyApp.Test --codeunit 50100 --profile out/
```

[Profiling AL code](profiling.md) explains the files, the two modes, and how far the
runner's times carry over to BC. The old `AL_PROFILE=FILE` variable still works for this
release and is deprecated.

## Report files

- `--junit FILE`: JUnit XML. A test that did not run is `<skipped>` with its reason.
  The AL call stack is the text of each `<failure>`. Every `testsuite` has a `seed` property: the run seed.
- `--output-json [FILE]`: one JSON document in the shape of AL Runner version 2:
  `tests[]` with `name`, `status` (`pass`, `fail`, `error`), `durationMs`, `sleptMs`
  (the time the test's `Sleep` calls asked for, summed; `Sleep` returns at once, so
  `durationMs` does not hold it; absent when the test did not sleep), `message`
  and `stackTrace`, plus `passed`, `failed`, `errors`, `skipped`, `total`, `notRun`,
  `exitCode`, `wallSeconds`, `notRunSeconds` (the time the tests that ended not run took), and the run seed as `seed` and `seedSource` (`option`, `env` or `fresh`). A test that did not run is `error` with the message
  `NotRun: out-of-scope: <reason>`. A not-run row names where the refusal was raised: `raisedIn`, a list of
  `{who, at}` (the AL routine, and `at` = app, file relative to the app, line, column), the routines the refusal left from,
  innermost first (the stack `--explain` prints), or `refusedIn`, one `{who, at}`, for a refusal decided before the run.
  The key is absent (not `null`) on a row refused before any routine ran (a whole codeunit, install code, handler
  resolution, company open, the time limit, a test left out by an option); the `message` names the site for install code.
  A test the time limit stopped is `error` with
  `Test exceeded <N>s timeout.` and a `clock` field (`cpu` or `virtual`). Without FILE, the document is the only thing on
  stdout and the report goes to stderr.
- `--coverage`, `--coverage-out FILE`, `--coverage-json FILE`: see [Editor and tool integration](editor-tools.md).

## Exit codes

| Code | Meaning |
|---|---|
| 0 | Every selected test passed. |
| 1 | A test failed. |
| 2 | Bad invocation, or the run could not start. |
| 3 | The apps do not compile (an AL compiler error such as AL0118). No test ran. |
| 6 | The selection matched no test. |
| 7 | Some tests were not run (a refusal). |
| 8 | Some tests were not run because the .NET helper could not be used. |

When several apply, the order is 2, 6, 1, 8, 7. `--allow-not-run` makes 7 and 8
return 0. Use it while the runtime is an alpha, so refused tests do not fail a job.

## Known risks

[How results are checked](how-it-works.md) explains how results are compared with real
Business Central, and lists the known risks.

## Reporting a wrong result

A test that passes or fails here and behaves differently on real Business Central
is the most useful report. [Reporting a problem](feedback.md) says what to include.
