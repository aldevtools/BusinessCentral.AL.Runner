# ADR-083: Tests after a refused step run and are reported flagged, not hidden

- Status: Proposed (direction agreed by the project owner on 2026-12-01; needs acceptance)
- Date: 2026-12-01
- Would supersede: ADR-064 (on acceptance)

## Context

Tests share state with steps that run before them: the install code of the apps under test, the test codeunit's
`OnRun`, its `Initialize` (a procedure every test calls; its "is initialized" global stays set), and the earlier tests of
the same codeunit (globals, single-instance codeunits, session state, and the database under `TestIsolation = Codeunit`).
When one of those steps is refused, the state a later test starts from is not BC's.

What main does today with such a later test depends on where the refusal was and on how the test ended:

| Refused step | Later test passes | Later test fails |
|---|---|---|
| Earlier test of the codeunit (refused before or while it ran) | clean pass, never checked | "not run" ("this failure is not trusted") when `ReachFacts::changes_read_by` finds an overlap or the refused reach is unknown (`al-testrun/src/runtime/run.rs:1225-1345`, `written.rs:212-263`) |
| Earlier test that failed (trusted) | clean pass | "not run" only through `Random` draws or a manual binding it left (`run.rs:1290-1300`) |
| `OnRun` of the test codeunit | every test "not run" (`run.rs:720-790`) | same |
| Install code of an app under test (`al_vm::SkippedInstall`) | "not run" when the test touches a table the install code touches, statically (`run.rs:422-440`) or through the store watch (`run.rs:1252-1262`, `blocked.rs:64-118`) | same |
| Install code that runs after a refused install (`install.rs:2046-2070`) | refused when it touches those tables | same |
| Stopped codeunit in a `--strict-order` session | flagged `strict-after-refused` when its reach can read what the stopped one wrote (`strict_taint.rs`, `strict_walk.rs`) | same |

Three problems follow.

1. **False-pass hole.** A pass after a refused test is never checked. It counts as a clean pass even when the refused
   test would have changed what it reads. ADR-064 deferred this.
2. **Hidden results.** A failure after a refused step becomes "not run". The reporter sees no failure and no reason
   to look at it. The overlap check hardly decides: in the measured runs below, 1 237 of 1 282 untrusted failures are
   untrusted because a part of the refused reach is unknown, not because of an overlap.
3. **Code cost.** The trust check is about 600 lines across `run.rs`, `written.rs`, `strict_taint.rs` and
   `blocked.rs`, with a 150 ms reach walk per test it judges.

`--strict-order` already has the shape this ADR wants: the registry entry `strict-after-refused`
(`al-builtins/src/assumptions/strict-after-refused.rs`) marks a test that ran after a stopped codeunit, with the probe
text "None: this marks a gap in what the runtime ran, not a behavior of BC". Its passes are flagged passes.

### How flagged passes are counted today

- A test is flagged when its list of assumption ids is not empty (`al-testrun/src/flagged.rs`). The list travels as the
  JUnit property `assumptions` (`junit.rs:139-146`), the JSON row field `flagged: true` plus the ids
  (`alrunner-cli/src/output.rs:399-408`), and in the pass-rate report as `flagged_passes` (`al-test-cli/src/report.rs:54`).
- Flagged passes are counted **inside** the headline pass number: `Tests: N passed (M flagged: rely on unprobed
  assumptions)` (`alrunner-cli/src/output.rs:175-196`), and `33147/38603 pass (flagged: 7119 ...)` in the corpus
  report (`al-test-cli/src/output.rs:175`, test `markdown_counts_flagged_passes_inside_the_passed_number`).
- In the ratchet (ADR-065) a flagged pass is a pass: an unlisted case may pass flagged, a listed case that passes
  flagged is a stale line.
- In a bump (ADR-081, `al-test-cli/src/pass_loss.rs`) a lost flagged pass blocks unless one of its assumptions has a
  BLOCK verdict in the bump's awaiting run.

### Measured (read-only, no new run)

Counted with a script over the JUnit files below, in the order the file lists the tests of each codeunit. "After a
refused test" means: an earlier test of the same codeunit in the same file is "not run".

| Run | Tests | Untrusted failures ("not trusted") | of them, unknown reach | Passes after a refused test | of them, flagged today | Codeunits |
|---|---|---|---|---|---|---|
| Microsoft BC 29.1, main 6672927a2, 2026-12-01 (`msruns/main-6672927a2-29.1`) | 41 357 | 1 282 | 1 237 | 7 969 | 7 962 | 642 |
| Microsoft BC 29.1, edge 2bd87774f, 2026-11-12 | 41 357 | 328 | 327 | 2 570 | 2 559 | 80 |
| Corpus BC 29.0, 2026-12-01 (`scratch/catchup/corpus29.xml`) | 30 046 | 285 | 203 | 2 619 | 1 679 | 442 |
| Corpus BC 27.5, same day (`corpus27.xml`) | 29 756 | 277 | 200 | 2 410 | 1 500 | 430 |
| NP Retail, 2026-11-04 (`msruns/np-1d4a99725`) | 5 494 | 3 | 3 | 276 | 24 | 14 |

Install refusals of an app under test:

- Microsoft runs: none. Microsoft's apps are dependencies; the install baseline reports "18 of 18 install roots ran to
  their end".
- Corpus run of 2026-12-01: 12 tests per version.
- Corpus bump 9764 (`handoffs/bump-9764-r2-data`): 252 tests on BC 27.5 ("INS AllObj Inst XA Install" 231, "LT G1S Main
  Install" 21) and 48 on BC 29.0. Of these, 15 per version were passes of the old pin, so 15 of the bump's 44 (27.5) and
  21 (29.0) blocking regressions are install refusals.
- `OnRun` refusals: not found in these files by their reason text; few.

Caveats:

- The 2026-12-01 Microsoft run is distorted: 21 820 tests are not run because the Feature Key rows are pinned for other
  platform builds. The untrusted count of ADR-064 (1 581, run of 2026-10-31) is from a cleaner run.
- Almost every Microsoft pass is flagged today (13 907 of 14 007), mostly by `test-codeunit-onrun-rows`. "Flagged today"
  therefore says little for Microsoft; for the corpus and NP it is meaningful.
- What the tests that move would show (pass or fail) is not measured. It needs one run with the change.

### Movements

Two lists, per run, from the last full run of each suite. The full lists, one test per line (codeunit, test, reason),
are in `~/.cache/al-runtime/orchestration/handoffs/adr-083-movements/<run>-upward.tsv` and `<run>-downward.tsv`. They
are data, not committed.

Method: a script reads each JUnit file. In each codeunit it takes the tests in the order the file lists them. That is
the run order: `run.rs` appends each result when its test ends. A "refused step" is a test that is "not run". A
refused `Initialize` shows up this way, because it is refused inside the first test that calls it. Install refusals
need no order: they are matched by their reason text.

**1. Upward: "not run" becomes a flagged failure or a flagged pass.** Counted: untrusted failures ("this failure is not
trusted"; "this timeout is not trusted" stays not run) and install refusals of a test. Whether each one will pass or
fail is not known until the change runs.

| Run | Upward | Untrusted failures | Install refusals |
|---|---|---|---|
| Microsoft BC 29.1, main 6672927a2, 2026-12-01 | 1 268 | 1 268 | 0 |
| Microsoft BC 29.1, edge 2bd87774f, 2026-11-12 | 325 | 325 | 0 |
| Corpus BC 27.5 (all suites, `scratch/catchup`, 2026-12-01) | 296 | 284 | 12 |
| Corpus BC 28.5 | 302 | 290 | 12 |
| Corpus BC 29.0 | 304 | 292 | 12 |
| Corpus bump 9764 (new pin, from `pl27.txt`, `pl29.txt`) | not split | not split | 252 (27.5), 48 (29.0) |
| NP Retail (`fix9126r3/np.xml`, 2026-11-28) | 3 | 3 | 0 |
| Gardens (`fix8970/r6-head-Gardens`, 2026-11-26) | 0 | 0 | 0 |
| Partner apps (`msruns/partner29-1d4a99725`, 2026-11-04) | 1 | 1 | 0 |

**2. Downward: a clean pass on main becomes a flagged pass.** Counted: passes with no assumption id that come after a
refused test of the same codeunit. This is exact for decision 3 as written for Codeunit and Disabled isolation. Under
Function isolation, the settled-global narrowing may keep some of them clean, so for those codeunits the count is an
upper bound. Install refusals add no downward rows: today a test that touches an install table is refused, not passed.
`OnRun` refusals add none either: today every test of the codeunit is refused.

| Run | Downward (clean to flagged) | Codeunits | Passes after a refused test already flagged today |
|---|---|---|---|
| Microsoft BC 29.1, main 6672927a2 | 7 | 2 | 7 962 |
| Microsoft BC 29.1, edge 2bd87774f | 11 | 1 | 2 559 |
| Corpus BC 27.5 (all suites) | 948 | 251 | 1 530 |
| Corpus BC 28.5 | 963 | 252 | 1 695 |
| Corpus BC 29.0 | 980 | 260 | 1 712 |
| NP Retail (2026-11-28) | 0 | 0 | 566 |
| Gardens (2026-11-26) | 0 | 0 | 0 |
| Partner apps (2026-11-04) | 3 | 1 | 11 |

The 7 Microsoft rows are codeunit 130481 (5 tests, after an outbound HTTP request refused in
`TestProcessBidirectionalSync_SuppressedUI_MixedDirections`) and codeunit 139098 (2 tests, after `TestDeployableReportSuccess`
was refused on an unseeded Power BI Default Selection). The corpus rows come mostly from codeunits whose earlier test is
refused for a value that is not pinned yet (a `Report.SaveAs` with `FormatRegion`, a Duration-to-Text conversion, a
`Media Resources` count): 66, 32 and 27 of the 980 on BC 29.0.

Under the lost-pass rule each downward row is a lost clean pass. The passes that are already flagged today stay
flagged; under decision 4 they also leave the headline number. Decision 8 grants a one-time exception for them.

## Decision

### 1. A test after a refused step runs

A test that comes after a refused step whose state it shares still runs. The shared-state steps are:

- install code of an app under test that did not run to its end (`al_vm::SkippedInstall`);
- the test codeunit's `OnRun`;
- an earlier test of the same codeunit that was refused before it started or while it ran (this covers a refused
  `Initialize`: it is refused inside the first test that calls it);
- a stopped codeunit earlier in a `--strict-order` session (today's `strict-after-refused`).

Its result:

- **Pass:** a flagged pass.
- **Failure:** reported as a failure. The message gets one more line:
  `ran after refused <what> (<reason>); the missing state may cause this`.
- **Refused itself:** "not run" with its own reason, as today.

Each result names every refused step it ran after (the step's name, cut at 120 characters as `what_of` does today).

A failed test that is not refused is not a refused step. A later test after it stays clean, as on main. The two
special cases of today (a failed test's `Random` draws, a manual binding it left) become flagged failures with the same
line instead of "not run".

### 2. An install refusal no longer refuses tests

Install code that does not run to its end no longer makes tests "not run". The tests that touch a table it touches
(the static check and the store watch of today, unchanged) run and carry the flag. A test that touches none of its
tables stays clean, as on main. Install code that runs after it also runs; the tables it writes join the watched set.

The test codeunit's `OnRun`: when it is refused, its tests run, each flagged with the `OnRun` refusal.

### 3. When a result is clean

A result is clean only when no refused step came earlier in the same shared state.

- **Earlier tests of the codeunit, `TestIsolation = Codeunit` or `Disabled`:** any refused earlier test flags every
  later test of the codeunit. No reach check.
- **`TestIsolation = Function`** (the hub's `RequiredTestIsolation = Function`, and `--isolation test`): the database is
  restored between tests, so it does not count. Globals and session state still do. A later test stays clean when every
  global of the test codeunit is a settled flag (`written.rs` `settled_flags`, one pass per codeunit) and the refused
  test's write side (the existing walk `unfinished_reach_facts`, write facts only) is fully known and writes no session
  state and no global of a single-instance codeunit. Otherwise it is flagged. Cost: one walk of about 150 ms per refused
  test, only under Function isolation. See open question 3.
- **Install code:** per table, as in decision 2.

### 4. The flag and how it is counted

The mark is the existing registry entry `strict-after-refused`, widened and renamed `ran-after-refused-step`. Its
probe text stays "None: this marks a gap in what the runtime ran, not a behavior of BC". No new per-test field: the id
goes into the test's assumption list, so the JUnit property `assumptions`, the JSON `flagged` field, the report's
`flagged_passes` and `--list-assumptions` carry it with no change.

Counting:

- A pass whose assumption list holds `ran-after-refused-step` is **not** counted in the headline pass number. One
  predicate in `al-testrun/src/flagged.rs` (`after_refused(&[Assumption]) -> bool`) decides it for every reader
  (alrunner summary and JSON, `al-test-cli` report and markdown, serve). The summary line shows them apart:
  `Tests: 41357 total, 6038 passed (… flagged), 7969 passed after a refused step, …`. The existing `flagged` count keeps
  its meaning (passes with any assumption id). One count is added to the summary JSON: `passedAfterRefusal`.
- Passes flagged only by other assumption ids stay inside the headline number, as today (open question 1).
- **Ratchet (ADR-065):** a pass after a refused step counts as a pass for an unlisted case (no regression, as for a
  flagged pass today). For a listed case it is **not** a stale line: the line stays until the case passes clean. So
  `--prune-not-passing` never removes a line on the strength of such a pass, and a later fix of the refused step that
  makes the case fail does not need to add a line back.
- **Bump (ADR-081):** the old pin's `flagged_passes` already list these tests with the id. A lost pass whose ids include
  `ran-after-refused-step` counts as "a flagged pass of an assumption the pin contradicts" when the refused step it named
  now runs to its end, or when the case was not a pass in the ratchet before (it was listed). Otherwise it blocks as
  every other lost flagged pass does. `pass_loss.rs` reads the step names from the reason line.
- At rollout: corpus cases that pass today after a refused test become flagged passes. They stay passes for the
  ratchet, so no list changes. The headline corpus pass number falls by the count in the table above (about 2 600 per
  version, 948 to 980 of them clean today: Movements, list 2).

### 5. One line per affected test for reporters

The same line in every output, so an outside reporter can paste it:

```
ran after refused <what> (<reason>); the missing state may cause this
```

- JUnit: for a failure, the last line of the `failure` message; for a pass, a test-case property
  `ran_after_refused` with the line (the `assumptions` property also lists `ran-after-refused-step`).
- `--output-json`: the row's `message` for a failure; a field `ranAfterRefused` (the line) for a pass.
- serve: the same row fields as `--output-json` (one writer, `alrunner-cli/src/output.rs` `json_row`).

### 6. What this deletes

Rough line counts on main eadb977af7; tests that pin the old outcome are rewritten, not kept.

| Code | Where | Lines |
|---|---|---|
| Trust check of a later failure or time-out (`judged`, `found`, the "not trusted" reason) | `al-testrun/src/runtime/run.rs:1225-1345` | about 120, replaced by about 15 |
| `Unfinished`, `Ended::Untrusted`, `work_out_facts`, `Rest`, `what_of`, `ended_of` (part), `type_left_unknown` | `run.rs:2143-2372` | about 170 of 230 |
| `ReachFacts::changes_read_by` | `written.rs:212-263` | 52 |
| `test_reach_facts` (the reads side of a later test) | `written.rs:397-406` and its read-only facts | 10 plus read facts |
| `remainder_reach_facts` (what a test refused mid-body left undone) | `written.rs:841-959` | about 119 |
| `--strict-order` reach narrowing: every later codeunit of the session is flagged | `runtime/strict_taint.rs` (whole file), part of `strict_walk.rs` | about 103 plus about 60 |
| Install refusal of a test: `skipped_install_hit` as a refusal, `Assumed::Refused`, `skipped_install_touching` refusal | `runtime/blocked.rs:64-118`, `run.rs:422-440`, `run.rs:762-764`, `run.rs:1252-1262` | about 60 net (the watch stays, its result becomes a mark) |
| Refusal of later install code | `install.rs:2046-2070` | about 25 |
| ADR-064 unit and suite tests of the "not trusted" outcome | `runtime/tests.rs` near 2782, `al_runner_tests.rs:593-653`, `written.rs:2590-2600`, `written/builtin_class.rs:652` | rewritten |

Total: about 650 lines removed, about 150 added. `settled_flags` and `unfinished_reach_facts` (write side) stay only for
decision 3's Function-isolation case; if open question 3 is answered "always flag", they go too (about 100 more lines).

`Session::transaction_type_unknown` after a refused test (`type_left_unknown`) goes: the later test runs with the type
it has and is flagged.

### 7. The false-pass hole is closed

Every pass after a refused shared-state step is flagged. It no longer counts in the headline number, and it does not
prune a not-passing line. A false pass can only be a flagged pass, never a clean one.

### 8. One-time exception to the lost-pass rule

Passes after a refused step are more correct as flagged passes than as clean ones (owner, 2026-12-01, in principle).
Accepting this ADR grants a one-time exception to the lost-pass rule. In the pull request that implements decisions 1
to 4, every downward row (Movements, list 2, rerun on that pull request's base) may change from a clean pass to a
flagged pass and does not count as a lost pass. That pull request lists the rows it moves. Any row outside that list
is a lost pass as usual.

Once that pull request lands, the exception ends. Any later change of a clean pass to a flagged pass, including by
`ran-after-refused-step`, is a lost pass under the usual rule.

## Not addressed: silent state divergence

An earlier step that is **not** refused but leaves wrong state (a runner bug, or state the runner does not model) can
change a later test without any mark. This ADR does not catch that, and no design closes it in general. It shrinks as
the runner and the corpus grow. What catches it today: corpus CI compares every corpus result, in order, with real BC;
Gardens CI and Microsoft's own real-BC results compare outside the corpus.

Optional later step, not part of this decision: an order check that runs `--stability` with the existing
`isolation.alone` dimension (ADR-058: each test as the only selected test of its codeunit, on a fresh session) and
compares each result with the in-order run. A difference means the test depends on order, through its own dependence
(BC does the same) or through state that differs here. Cost: one more full run per suite. Each test then runs its
`Initialize` alone, so a Microsoft run takes roughly two to three times as long as the in-order run (estimate, not
measured).

## Options considered

- **Keep ADR-064 and add the deferred check of passes.** Needs the 150 ms reads-side walk per later pass (about 8 000
  passes in the Microsoft run) and still hides failures. Rejected: more code, same hiding.
- **Flag every later test of the run after any refusal.** Simplest, but one refused corpus install would flag all 30 000
  corpus tests. Rejected for install code; decision 2 keeps the existing per-table watch.
- **Count these passes as "not passing" in the ratchet.** Would turn about 2 600 unlisted corpus cases per version into
  regressions at rollout. Rejected.

## Consequences

- Failures are shown. About 1 280 Microsoft tests and about 280 corpus tests per version move from "not run" to a
  flagged failure; the reporter sees the error and the refused step.
- The headline pass number falls by the passes after a refused step (about 7 970 Microsoft, about 2 600 corpus per
  version, about 280 NP). The pass rate measures what the runtime proved, not what it ran.
- Install-refused corpus tests (12 to 252 per version) run and report. The 15 install refusals per version among the
  blocking regressions of bump 9764 become flagged passes or flagged failures.
- Less code: no reads-side reach walk, no "not trusted" outcome, one mark for all after-refusal shapes.
- Risk: a flagged failure caused by missing state is a false failure. The report line says so.
- Risk: under decision 2 a test that touches no install table stays clean; if the install code's table list is
  incomplete, a test can read wrong rows unmarked. This is main's behavior today (it refuses on the same list).

## Open questions for the owner

1. Should **all** flagged passes leave the headline number (assumption-flagged too), or only `ran-after-refused-step`?
   Today almost every Microsoft pass is flagged by `test-codeunit-onrun-rows`, so "all" would show near zero passes for
   Microsoft until that entry is pinned.
2. Rename `strict-after-refused` to `ran-after-refused-step` (one bump sees the old id in the old pin's report), or keep
   the old id?
3. Function isolation: keep the settled-global narrowing of decision 3 (keeps about 100 lines and one walk per refused
   test), or flag always and delete it? The count of tests it keeps clean is not measured.
4. Two whole-run refusals are setup steps too: `engine.company_refusal` (`--company-data demotool`, `run.rs` near 603)
   and `dependency_platform_by_id` (`run.rs:537`). Bring them under decision 2 (run, flagged), or keep them refusing?

## Conformance

- Red first: a test after a refused test passes and is flagged `ran-after-refused-step` with the step's name; a failure
  after one is a failure with the report line; a pass after a failed (not refused) test is clean.
- Red first: install code that stops; a test that touches its table runs flagged; one that does not is clean.
- Red first: `OnRun` refused; its tests run flagged.
- Report tests: the headline count excludes these passes in alrunner text and JSON, in the `al-test-cli` markdown and
  in serve; the ratchet keeps a listed case listed when it passes only flagged this way; `pass_loss` lets such a lost
  pass through when its step now runs.
- Differential: a full BC 29 Microsoft run before and after differs only in tests after a refused step (not run to
  flagged failure, clean to flagged pass). Zero lost clean passes.
- Neighbor apps under `tests/neighbors/report-after-refusal/`: one test per row of the table in Context, plus Function
  isolation with and without a settled global.
