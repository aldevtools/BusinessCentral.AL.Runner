# ADR-070: Order modes: isolated by default, BC's order sequential on request

- Status: Accepted (owner, 2026-11-10)
- Date: 2026-11-10
- Supersedes: ADR-066 amendments 2, 3, 4, 5, 6, 7, 8, 11 and 12 (the order machinery). ADR-066 goes back to its subject:
  running the test runner codeunit's own AL. Amendments 9 and 10 (memory) stay in force until the memory ADR of
  migration step 5 replaces them.
- Amends: ADR-058 amendment 1, decision 3 (how the `isolation.singleInstance` sides are made).
- Source: design review `fable-review/adr066.md` (2026-11-09), accepted by the owner with its eight recommendations on
  2026-11-10.

## Context

BC runs all test codeunits of a run in one session, in order. al-runner runs each test codeunit on its own session, in
parallel. ADR-066 amendments 2 to 11 tried to give BC's in-order result anyway, by speculation: run-ahead helper
threads, a replay lane, fingerprints, guessed start states. Amendment 12 then made the fast isolated run the default and
kept all of that code behind `--strict-order`.

What this cost, from the amendments' own measurements:

- About 7,200 lines of runtime code and 3,100 lines of suite tests, 12 amendments in 5 days, 5 tuning constants, 3
  assumptions, 2 flags.
- Slow runs: a partner suite 2.8 times slower, Tests-SCM 245 s to 357 s, NP Retail 1354 s of 1684 s in re-runs that changed
  0 of 5494 outcomes, 12 threads slower than 1 thread on Tests-ERM-Sales.
- A benefit that showed up only in probes: on Tests-ERM-Purchase, Tests-SCM and NP Retail the machinery changed 0
  outcomes. Only the 7 corpus cases in `metrics/strict-order-codeunits.txt` need it.

And `--strict-order` is not exact. Six gaps are known (numbers-only members with fresh state, the guard-then-refill rule,
an append counted as independent, lane sessions blind to other chains, chain members blind to codeunits outside the chain,
fresh state per member with `--test-suites`). A flag that claims BC's order and is approximate conflicts with hard rule 6.

## Decision

Two modes. No speculation in either.

### The modes

1. **Default: isolated.** As amendment 12 as merged. Each test codeunit starts from the install baseline with fresh
   SingleInstance state and baseline sequence values. All run in parallel. Methods of one codeunit share state in BC's
   order. Disabled isolation and OnRun writers still carry database rows and storage, walked serially (decision 2). The
   run states its mode in the header, in JUnit and in JSON (`orderMode: isolated`).
2. **`--strict-order`: one plain sequential run per BC session.** A BC session is what `single_lane.rs` `streams`
   defines: the suite and hub leg, or each line of `--test-suites`. Its codeunits run one after the other on one thread,
   in BC's order. SingleInstance state, database rows, sequence values and isolated storage move from codeunit to
   codeunit. Different BC sessions run in parallel with each other; that is the only parallelism, as on BC. The result is
   exact by construction (P7, `corpus:"CU P7 B Reader"/P7B_ReadsWhatThePreviousTestCodeunitLeft`). It needs no flag on passes. A session stops being exactly BC's when
   a test is refused while it ran, a time limit stops a test, no test of a codeunit ran, or a codeunit panics (the last two
   added by the owner, 2026-11-10; a test refused before it started is a static refusal and does not stop the session). A
   later codeunit of that session is then marked as a flagged pass ("state is not BC's") only when its static reach can
   read what the stopped codeunit's reach could have changed (`ReachFacts::changes_read_by`, the analysis a failure after a
   refused test already uses; owner, 2026-11-10: "narrow the flag by reach"). Tables count only for a stopped codeunit whose
   database changes stay (Disabled isolation or an OnRun carry); under Codeunit isolation the rollback undoes them, as on BC.
   A stopped codeunit whose reach is not fully known may have changed anything, so every later codeunit is flagged. A
   flagged codeunit may have written wrong values itself, so its reach counts as changed for the codeunits after it too.
   After review (2026-11-10): the single instances move on past a test refused while it ran or stopped by the time limit,
   as what ran before the stop ran on BC too (only the stopped codeunit's reach differs, and that is what is checked); a
   later codeunit whose own reach is not fully known is flagged; a panic (of a codeunit or of one of its tests), a codeunit
   refused as a whole after its session started, or a codeunit that is not run drops the single instances, so every later
   codeunit of the session is flagged.
   Measured with the narrowing (2026-11-10): the flag count did not fall, 1,481 of 1,483 passes on Tests-ERM-Purchase and
   23,333 of 26,012 on the whole corpus (23,220 of 25,758 before). Every one of the 23 stopped codeunits of Tests-ERM-Purchase
   reaches a routine the runtime refuses (a `RunOnClient` variable, a page that is not in the program), so its reach is
   unknown and flags every later codeunit. A test refused while it ran has this by construction.
   Documented: `--strict-order` runs each BC session
   on one thread. The run states its mode (`orderMode: bc`).

### The eight decisions

1. **How `--strict-order` runs.** Sequential, one thread per BC session, as above. Reached through a first PR that
   deletes run-ahead (migration step 1), not by building it first.
2. **OnRun-write carry in the default mode.** Rows and storage a test codeunit's OnRun trigger writes under runner 130450
   still reach later codeunits, as for Disabled isolation. They are database state that survives on BC across sessions,
   and few codeunits have a writing OnRun. The members of this chain walk serially, with no run-ahead. Re-check if a
   real suite shows a long serial chain from it.
3. **Numbers hint.** The static "number order" list of amendment 12 is dropped: on Microsoft's suites it names nearly
   every codeunit and carries no signal. In its place, a failed test gets a run-time hint when it took a number from a
   sequence that an earlier codeunit of its BC session also took from in this run (`numbers_taken.rs` already records
   what each codeunit took). Same shape as the SingleInstance hint, and it appears only when it can matter.
4. **Passing tests that read carried state.** A default run prints one summary line when the count is above 0 (without
   `--timings`): "N passing tests read SingleInstance state that an earlier codeunit would have left differently on BC.
   `--strict-order` runs BC's order." Each such test gets a JUnit property. This makes the green-here, red-on-BC case
   visible without a flag on each result. `--stability` still lists them.
5. **`metrics/strict-order-codeunits.txt` stays honest.** Keep the list. Add a nightly job that runs the whole corpus
   with `--strict-order`: every case must pass there, and a case that passes in both modes may not be on the list. The
   corpus is the oracle for BC, and BC is strict order, so the full strict run must stay green somewhere. Exception
   (orchestrator call, 2026-11-23, for the owner to confirm): the strict run, on the latest major only, keeps the
   default not-passing lists, failures included. It adds `metrics/<major>/strict-order-not-run.txt` for cases the
   default run passes and the strict run does not run yet. A case only on that list that fails still fails the job. A
   line on it that passes is stale. `--list-changes` refuses a line added against a base revision that has the file. A
   new file (a seed) needs a paragraph whose first comment line starts with `not run:` and whose comments name
   `issue <number>`; without it `--list-changes` exits 3. `AL_STRICT_ORDER_ALL` is `1` or unset; any other value is an
   error. Second rule, checked in every ratcheted corpus run (pull request, push and nightly): a codeunit on
   `metrics/strict-order-codeunits.txt` fails the run when every oracle case of it was recorded `Pass` in the default
   order and in BC's order; a case with no recorded outcome leaves the codeunit undecided. Writer exception
   (orchestrator call, 2026-11-28, for the owner to confirm): a line `<writer> writes-for <reader>` holds the writer
   codeunit on the list while the reader is listed and not reported itself. Reverse direction (orchestrator call,
   2026-11-28, for the owner to confirm): a default-list case that passes in BC's order and whose codeunit is not on
   the list is a note on the nightly's stderr, not a failure, until the corpus confirms the order that case expects
   (issue 8943).
6. **Memory.** Amendments 9 and 10 stay as they are until ADR-069 is built. Then re-measure and reduce to: a budget, a
   learned cost per codeunit, admission before a codeunit starts, and a hard stop with exit code 2. The hard limit
   (`--max-memory`) and exit code 2 stay in every case. This goes into its own ADR (step 5), not here.
7. **Stability dimension `isolation.singleInstance`.** Two plain runs: `fresh` is the default isolated run, `carried` is
   the sequential strict run. Diff them and attach the reason. The reason text names the globals read, says "took numbers
   after codeunit X" when numbers may be the cause, and says "cause not known" when neither applies. The "run the
   suspect again from its exact start" mechanism (`single_fresh.rs` `rerun_fresh`) goes.
8. **Where this is written.** This ADR, not amendment 13 on ADR-066.

### Rule for future changes

A design decision about order or threads needs one run at a time on a quiet machine, or instruction counts, not wall
times from a loaded machine. No new mechanism for BC's order unless a real suite shows a changed outcome, not only a
probe.

## Migration

Small PRs, each red/green. Outcomes do not change in steps 1 to 3 except where this ADR names a gap it closes.

1. **Delete run-ahead.** `chain_runs.rs`, the helper half of `chain_walk.rs` (the walk is always serial), `al-vm`
   `baseline/delta.rs`, `MISSES`, `RESTARTS`, `TRIES`, `WINDOW_PER_HELPER`, amendment 10 decision 4 (helper usability),
   amendment 11 (numbers-only run-ahead), `RunOptions::chain_wait_for_runs_ahead`, and the suite tests of run-ahead.
   Outcomes must not change in either mode (`--baseline-diff` on BC 27, 28 and 29, and the corpus strict files).
2. **Sequential strict run behind an internal option.** The walk follows `streams` order, every codeunit is a member,
   BC sessions run in parallel. Compare with the lane-based strict path on the corpus strict files, the stress suite
   and NP Retail. Differences are expected only at the six gaps.
3. **Switch `--strict-order` to it.** (Done, 2026-11-23: a runner 130450 codeunit whose place against the hub leg's
   writers is not pinned is refused when it read a table of a hub writer placed after it in its suite (any hub writer
   when it has handlers), as `handlers_unpinned` refused it before. `al-data`
   `row_changes.rs` stays: ADR-079's install footprint reads `committed_row_changes_from`; its replay is deleted.) Delete lane re-runs (`Found::lane_for`, `Found::sessions`, `run_chains`),
   `lane_starts.rs`, `baseline/row_delta.rs`, `al-data` `row_changes.rs`, `--max-replay` and `maxReplay`,
   `replay_every_dependent`, and the assumptions `single-instance-order`, `single-instance-refill`,
   `single-instance-rerun-skipped`. Removing `--max-replay` and changing what `--strict-order` runs is a seam change;
   this ADR is the decision.
4. **Reports.** The run-time numbers hint (decision 3), the summary line and JUnit property (decision 4), `orderMode`
   in the header, JUnit and JSON, the flagged pass after a refused or time-stopped test of a strict session, two plain
   runs for stability (decision 7), the nightly full-corpus `--strict-order` job (decision 5), and manual and `--help`
   text (`--test-suites` only changes hints in the default mode). (Done, 2026-11-23. The nightly run fails on a case on
   no list that does not pass there; `metrics/<major>/strict-order-not-run.txt` lists the cases it does not run yet
   and only shrinks. Decision 5's second rule, a codeunit on `metrics/strict-order-codeunits.txt` whose cases pass in
   both modes, fails the run since 2026-11-28; the seed rule and the reverse note are in decision 5.)
5. **Memory ADR** after the ADR-069 re-measure (decision 6).

## Consequences

- `--strict-order` becomes exact and its code becomes the simplest in this area. About 4,100 lines of runtime code (about
  4,600 with the memory cut), about 1,700 lines of tests, 3 assumptions, 2 flags and 5 tuning constants go away over the
  steps (estimates from the review).
- Under `--strict-order` a BC session uses one core. Where run-ahead worked best it gained about 25 % (Tests-ERM-Purchase
  100 s with 12 threads, 135 s with 1). That is given up, in the opt-in mode only. The measurements in the review say the
  sequential run is as fast or faster on Microsoft's suites (Tests-ERM-Sales 152 s on one thread against 238 s on 12).
- The stability run gets slower: its carried variant runs in BC's order. Variants may run in parallel while memory allows.
- Hard rule 6 for the default mode: the default deviates from BC on purpose (owner, 2026-11-09). A test that passes on BC
  only because another codeunit ran first can fail here, and the hint says so. A test that fails on BC in full order can pass
  here, and the summary line of decision 4 says so.
- Correctness of the strict mode rests on the serial walk alone. The corpus strict files and the P7 cases pin it.

## Amendment 1 (2026-12-31): the order probes run first

- Status: Accepted (accepted by the supervisor, 2026-12-31)
- Amends: decision 5 (how a corpus run runs the codeunits of `metrics/strict-order-codeunits.txt`).
- Scope: the corpus test run (`RunOptions::strict_after`, set by `al-test-cli` only). The default order and
  `--strict-order` of `al-runner` do not change.

Problem: an order probe under Disabled isolation fails in the default order, as it should: the state it reads never came.
What a failed Disabled codeunit leaves is not known, so the default run took everything its code can reach as not known.
Behind corpus codeunit 85634 ("LGH Read Disabled") that refused about 1,190 later tests that have nothing to do with it.

Decision:

1. A corpus run runs the listed codeunits in BC's order first, then all codeunits in the default order, over one compile.
   The first run also holds these unlisted codeunits of the selection that run before a listed one: those under Disabled
   isolation; those whose OnRun keeps rows, isolated storage or numbers (the carry chain); those whose OnRun or tests
   reach code that writes a global of a SingleInstance codeunit that a later listed codeunit under Disabled isolation
   reads, both without the code of the database events (see the limit); and, before such a listed codeunit, those whose
   OnRun or tests reach code that writes table 402, 403 or 404, the setup of the change log. Held means that the codeunit
   runs in this first run too, at its place before the listed one, as on BC. A listed case still takes the outcome of the
   run in BC's order. An unlisted case never does: its outcome is the one of the default run.
2. The run in BC's order records the tables a listed codeunit changed. It records them only for a codeunit under Disabled
   isolation whose tests all passed there, that ran after no refused step, and that changed no isolated storage and uses
   no number sequence. When a codeunit before it was refused or did not end, or part of the code it reaches is not known,
   it is not recorded.
3. When a recorded codeunit fails in the default order, and all its tests ran to an end, the default run takes as not known
   the recorded tables and the tables the codeunit changed in the default run itself, not everything its code can reach.
4. The rows of those tables stay not known: a later codeunit that reads one is refused, as before. A codeunit with no
   record keeps the old answer.
   The record holds tables only: what the codeunit can reach of isolated storage and number sequences stays not known.

Limit: the run in BC's order does not hold every unlisted codeunit that can leave something. Not held: a codeunit whose
only such write is in code its static reach does not know, and one that only changes the work date, the language, the
bound subscribers or other session state. BC runs all of them. A listed codeunit can so pass in BC's order without
one, and the record then misses a table it changes only after that codeunit. On the TestRunnerHub leg the run in
BC's order also hands no number a test took on to the next codeunit, held or not. A writer a listed codeunit needs in
order to pass gets a `writes-for` line. Why the limit: holding every codeunit of unknown reach held 6,628 codeunits of the
corpus, and the first run was then nearly the whole corpus on one thread.

Limit, database events: the code that subscribes to the database events (`Global Triggers`) runs at every write of a row, in
every codeunit. What only that code reads or writes does not count, for a listed and for an unlisted codeunit:

- An unlisted codeunit that writes a global only through such code is not held. Example: the counter in corpus
  codeunit 85628 ("LGH Counters") that the listed codeunits 85632 to 85636 read. Only subscribers of these events write it.
- An unlisted codeunit that writes a global which a listed codeunit reads only through such code is not held either.
- So a listed codeunit can run in BC's order with another value in such a global than on BC. When that value decides whether
  it changes a table, directly or through a subscriber, the record misses the table. The default run then gives later
  readers of that table a result, where it would have refused them. Measured with a scratch codeunit 85612 that turns the
  change log on: when it is held, codeunit 85633 also changes table 405 (Change Log Entry), and when it is not, 85633 does not.
  Decision 1 therefore holds the writers of the change log setup. The change log keeps what it read of that setup in a
  SingleInstance codeunit, so a writer counts also when the isolation rolls its rows back.

Two cases of this limit stay open, accepted by the supervisor on 2027-01-01 (issue 12927 has an idea to close them):

- Indirect changes of tables 402, 403 and 404: by a rename of related rows, by a company copy or delete, or by a write
  whose table the static reach does not know. Such a codeunit is not held.
- Other setup tables that the subscribers of the database events read to decide whether they write. Their writers are not
  held.

Why: with such code counted for the unlisted codeunits, the run in BC's order held 2,835 more codeunits of the corpus on
BC 29, all of them only for the counter in codeunit 85628. Some of them are refused at a step, and no codeunit after that has
a record, so 85634 had none. With such code counted for the listed codeunits it held 497 more, and 85634 had none either.

## Conformance

- `metrics/strict-order-codeunits.txt` cases pass with `--strict-order` (each pass runs them first, amendment 1).
- `crates/al-testrun/tests/suite/strict_probes_first.rs` (amendment 1).
- `crates/al-testrun/tests/suite/order_default.rs` (default order, hint, no re-run) and the serial-walk tests of the
  carry chain.
- Step 2 adds a differential test of the sequential strict run against the lane-based path. The nightly job of decision 5
  runs the whole corpus with `--strict-order`.
