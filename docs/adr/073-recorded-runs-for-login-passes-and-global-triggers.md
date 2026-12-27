# ADR-073: Run the login, the try-write baseline and the Global Triggers setup once, and replay the result

- Status: Accepted (owner, 2026-11-11): the shared mechanism and Phases 1, 2 and 4. Phase 2 only with the check
  written into it. Phase 3 is not built; the testlibraries pass gets a term in the budget. A temporary budget limit
  that only goes down. The decisions are listed at the end.
- Date: 2026-11-11
- Amends: ADR-001 (what the sessions of one engine share), ADR-013 decision 5 and ADR-069 decisions 1 and 6 (what a
  test session starts from), ADR-063 as-built point 8 (the try-write suite stops being a pass).
- Source: the measurement `perf-1111` (2026-11-11, BC 29 full run, `perf stat -e instructions:u`) and the code-only
  fixes of the pull request "Full-run budget: four code-only performance fixes" (PR 7754).

## Context

The full corpus run with Microsoft's apps is over its instruction budget (`perf_budget.rs`) since 2026-11-06.

| | Instructions |
|---|---|
| main before the code-only fixes | 371.3 G |
| after the code-only fixes (PR 7754, corpus pin `f2d5ea3`) | 333.2 G |
| limit at that corpus size (82.8 G + 4 230 000 per KiB x 46 770 KiB) | 280.6 G |
| still over | 52.6 G |

No code-only fix is left that the measurement found. What remains repeats the same work with the same inputs:

| Cause (measured at main `46819ce1d`) | Cost | Repeats per |
|---|---|---|
| The login raised in AL before the first test (`login.rs`, `install::test_session_company_open`) | 16.4 G | test session |
| The testlibraries pass (129 cases) | 27.6 G | run |
| The try-write pass (suite `trywrite-allowed`, 33 cases) | 19.7 G | run |
| Global Triggers: the setup asked (9.1 G) and the database events raised (5.2 G) | 14.3 G | session and table |
| Platform listings built once per pass program | 10.6 G | pass |
| The login decision's own reach walk (`login::decide`) | about 10 G | test codeunit; not covered here |

Wall time of the two extra passes at main (`--timings`; a rough guide only, tests run on several threads):
testlibraries 0.32 s load, 1.02 s compile, 1.39 s install baseline, 0.96 s tests; try-write 0.35 s, 0.86 s, 1.06 s,
0.62 s. On 2026-10-31 the install baseline was 5.1 G of the 20.1 G the testlibraries pass cost then (ADR-063, as
built).

Each fix needs state to cross a line that an accepted ADR draws, so it needs this ADR (hard rule 5):

- A test session starts from the install baseline and nothing else (ADR-013 decision 5, ADR-069 decision 1).
- A later pass reuses the compile and no runtime state (ADR-063 decision 3).
- Sessions of one engine share only immutable data (ADR-001). One exception exists: `install::LoginMemo` records the
  login code that sets WorkDate once per engine and replays it.

What the code already has, and this ADR builds on:

- `LoginMemo` (`al-testrun/src/install.rs`): one real run under the impact trace, a key (baseline origin, test data,
  company, WorkDate), a check that the run can be replayed (`replayable`), and a replay that sets the WorkDate, the
  changed globals and the assumption marks.
- `SharedBaseline` (ADR-069): rows frozen once and shared by all threads; a session's writes never reach them.
- Table stamps (`Session::table_stamp`): equal stamps mean the same rows, from one counter for the whole process.
- The impact trace (`al_vm::impact::Touches`): the events raised, the tables read and written, the pages, reports and
  enums used, whether .NET ran, and the routines entered.
- The static reach facts (`al-testrun/src/runtime/written.rs`, `ReachFacts`): the session state and the codeunit
  globals a set of routines can read and write.
- `SharedListings` (`al-vm/src/platform/mod.rs`): engines of one program share their platform listings.

Two facts I checked for this ADR, because the estimates depend on them:

- Base Application answers the database trigger setup from one subscriber (codeunit 49), which asks the CRM
  integration, the API webhooks, an integration event and the change log. The change log codeunit is SingleInstance
  and keeps the two setup records it read in record globals. So the first ask of a session writes codeunit globals of
  type Record. A replay that can only restore Date globals, as `LoginMemo` does, would never apply here.
- A pass has one program, one engine and one install baseline for all its suites. The OnPrem suite apps are already
  compiled and installed in the main pass, next to the main app.

## Decision

### The rule every phase follows

AL code that the VM runs is a function of what it reads. If one real run is kept with everything it read (its
inputs) and everything it left (its result), then a later session whose inputs are all equal would leave the same
result by running the same code. Giving that session the kept result has the same observable outcome (ADR-009):
the same values, errors, database state, and the same triggers and subscribers as seen through what they left.

Terms, used the same way in every phase:

- **Recorded run**: one real run of a piece of AL code, kept with its inputs and its result.
- **Replay**: a later session takes the result of a recorded run and does not run the code.
- **Session image**: the state of a session outside the database rows, as plain data that can go to another thread.

A replay is exact only when the inputs and the result are complete. The decisions below make that a property of the
code structure, not of a reviewer's attention.

1. **One owner.** A new module in `al-vm` owns recording, the session image and replay. `LoginMemo` moves onto it in
   Phase 1 and its special code is deleted. No phase gets its own copy of the rule.
2. **Every `Session` field is classified once.** The function that makes a session image destructures `Session`
   without `..` (the pattern of `RunInputs::of` and `manifest_digest`). A new field does not compile until it has a
   class:
   - *imaged*: written into the image and restored from it (WorkDate, language, counters, isolated storage, number
     sequences, the `Random` position, the clock position, the last error, the Global Triggers setups already asked,
     the SQL counter state, the SingleInstance codeunits and their globals);
   - *must be untouched*: a run that changed it is not recorded (open pages, UI handlers, bound manual subscribers,
     temporary tables held outside globals, files, .NET objects, background tasks, HTTP state, a pending platform
     table write);
   - *not state*: caches that can be rebuilt and tooling data.
3. **Codeunit globals have a closed image.** A global is imaged when it holds a plain value (the values
   `value_codec` already writes), a list or dictionary of plain values that nothing else shares, or a record
   variable that is not temporary (its fields, filters, key and position, by an exhaustive destructuring of the
   record state). Anything else (a temporary record, an interface, a codeunit or page variable, a shared collection)
   means the run is not recorded. A global that still holds its initial value is left out.
4. **Inputs come from the run, not from a prediction.** The impact trace gives the tables, events and routines of
   the run. It is extended by: the platform listings read, the engine settings consulted, clock reads and `Random`
   draws. The session state and globals the run read are the static facts of the routines it entered (as
   `LoginMemo` does today), which can only name too much.
5. **A run that is not understood is not recorded.** A run that used a page, a report, a file, HTTP, a .NET member
   that does not answer from its arguments alone, a routine with unknown reach, or that ended in an error or a
   refusal, runs in every session as today. The engine counts why (`--timings`, `work.json`).
6. **A session that notes the code it runs never takes a replay** (coverage, the impact trace, value capture, the
   debugger; `Session::notes_code_run`). Those features must see the code run.
7. **Nothing is kept across processes** by this ADR. The existing file of login records stays as it is.
8. **Each phase has an off switch**, an environment variable read in the front end (ADR-006), for the differential
   checks and for diagnosis.

### Phase 1: the login runs once per engine (cause: 16.4 G)

Today each test session raises the login in AL before its first test: Microsoft's `OnCompanyOpenCompleted`
subscribers (`Login::Raise`), or the two login events to the apps' own subscribers (`Login::Own`).

Decision: the first session with a given key runs the login for real, under the trace. The recorded run covers both
steps a session does when it opens the company: the WorkDate step (`install::login_work_date`) and the company-open
step. If the run can be recorded, its result is kept per engine as a **login start**: the rows as a frozen state on
the install baseline (ADR-069 decision 6 already allows frozen states on the same base) and the session image. A later
session with the same key starts from the login start. At most 8 login starts are kept per engine, as `LoginMemo`
keeps 8 runs.

What a test can observe of the login, and where the replay gets it from:

| A test can observe | Source in a replay |
|---|---|
| Rows the login wrote, with SystemId, row version, SystemCreatedAt and SystemModifiedAt | The frozen rows. The key holds the counters and the clock position the run started from, so the real run would write the same values |
| AutoIncrement values, number sequences, isolated storage | Session image |
| SingleInstance state Microsoft's login code and the apps' subscribers left | Session image (decision 3) |
| WorkDate, language, `Random` position, clock position, last error text and call stack | Session image |
| Whether a later first write to a table asks the Global Triggers setup again | Session image (the setups already asked) |
| `SqlStatementsExecuted` and `SqlRowsRead` | Session image |
| That the subscribers ran once, in order (`corpus:"LGN Login Checklist Tests"/LoginChecklist_FirstTest_WhatTheSessionSaw`, `:159-163`) | Only through what they left: rows and globals, both restored |
| A flagged pass (assumption marks of the login) | Replayed marks, as `LoginMemo` does |
| The tables the apps' subscribers wrote (the watch of `CompanyOpenWrites`) | Kept with the login start |

The key: the baseline origin with no table changed since; the test data; the company; WorkDate; the login decision
(`Raise` or `Own`, the events, the subscribers in order, the watch reason); the client kind; the clock position; the
`Random` state; the host values of a stability variant; no SingleInstance codeunit exists yet; no manual subscriber
is bound.

What makes a session run the login itself: any part of the key differs. That covers a carry chain member that starts
from carried rows, `--strict-order` (single instances move in), Disabled isolation with carried state, and a
session that notes code. A stale replay cannot happen: baseline origins and table stamps are never reused within a
process, and the key is compared on every use.

Not changed: `login::decide` still chooses per test codeunit. Its reach walk (about 10 G) stays.

Expected saving: 12 to 14 G (the measurement's estimate). It depends on how often the login leaves only state the
image can hold; step 1 of the phase measures that before anything is built.

Follow-up, not decided here: once Microsoft's login is paid once per engine, every session could take the `Raise`
start. That is closer to BC (it always runs the whole login) and would remove the decision walk. It changes
outcomes, so it needs its own check against the oracle.

### Phase 2: the try-write suite runs in the main pass on a second engine (cause: 19.7 G)

The try-write suite is a pass of its own only because its CI job sets `DisableWriteInsideTryFunctions=false`. Its
app depends on the main corpus app, like the OnPrem suite apps.

Decision (owner, 2026-11-11: yes, but only with the check of point 5):

1. The try-write app is compiled and installed in the main pass, as the OnPrem suite apps are. A suite with
   `server_settings` no longer makes a pass when its apps are otherwise those of another pass.
2. Its suite runs on a second engine made from the same program, with the setting on. Engines of one program
   already share their platform listings, so the listings of this suite cost nothing more.
3. `Engine::write_in_try_allowed` becomes private. The one accessor notes on the session that the setting was
   consulted.
4. The baseline run captures the data before each app under test (a pointer copy; SingleInstance state starts
   again there, ADR-046 amendment 1, A4 item 2). The second engine's baseline starts from the capture before the
   first install step that consulted the setting and runs the remaining steps under its own setting. If no step
   consulted it, both engines share one frozen baseline.
5. **A check that no main result can change.** One function in `al-testrun` says whether an app may share a pass
   with suites that do not have it on BC. It fails when the try-write app:
   - has an event subscriber to an event published outside the app (a platform codeunit, one of Microsoft's apps,
     the main corpus app, an event of another app's table or page);
   - extends or implements an object of another app (a table, page, report, enum or permission set extension, an
     interface implementation; the `relower_set` rule of ADR-063);
   - has an object or routine in the static reach of a test codeunit of another suite of the pass;
   - has install code that, in the trace of the baseline run, wrote a table of another app, a number sequence or
     isolated storage.

   A test in `al-test-cli` runs the function on the pinned corpus and fails with the object and the rule it broke.
   The corpus run calls the same function and fails the same way, so a corpus bump that adds such a subscriber
   shows in the bump. There is no allow list. A failure is fixed by giving the suite its own pass again, never by
   an exception.

What a test can observe, and why it is the same: a try-write test sees install rows, and code behavior under the
setting. Every install step before the first one that consulted the setting did not read it, so it would have run
the same with the setting on. The steps from there on really run with the setting on. The tests run on an engine
with the setting on.

What changes in the test environment: the main app's tests now have the try-write app in their program, and the
try-write tests have the OnPrem suite apps in theirs. On BC neither job has the other's app. The main pass already
does this with the main app and the OnPrem suite apps. With the check of point 5 a main test cannot run code of
the try-write app, and reads no row its install code changed in a table it can name.

What the check cannot rule out, so the outcome differential covers it for today's cases only:

- a test that reads an object listing (AllObj, Field, the installed apps) and counts rows of every app;
- a test that opens a table or runs a codeunit by an id it computes at run time;
- the SystemId and row version counters that the app's install rows moved;
- the other direction: a try-write test that an OnPrem suite app's subscriber or extension reaches. The measuring
  step runs the same function for the OnPrem suite apps against the try-write suite. If it fails there, the owner
  gets the result before Phase 2 is built;
- the try-write app and the OnPrem suite apps do not depend on each other, so the install-order rules of ADR-046
  amendments 6 and 7 apply to one more pair of apps.

What sends the suite back to a pass of its own: the off switch, a failure of the check of point 5, or a difference
in the differential check.

Expected saving: 13 to 15 G of 19.7 G (the measurement estimated 15 G). What stays is the second engine, the
try-write app's own install code and its 33 cases.

### Phase 3: not built. The testlibraries pass gets a term in the budget (cause: 27.6 G)

Owner, 2026-11-11: do not build this phase. The cost of the pass is modeled in the budget (see "The budget").

The testlibraries pass has other dependency apps (Tests-TestLibraries, Data Archive, 178 subscribers), so it keeps
its own program, engine, install baseline and environment, as ADR-063 decided. ADR-063 decision 3 stays as it is.

What was proposed, for the record: the pass would start its install baseline from a checkpoint of the main pass's
baseline run, taken after the last install root both passes share, when everything that run consulted up to there
was the same in the later program (the routines entered, the tables, the subscribers of each event raised, every
read of a platform listing, the settings and host values).

Why it is not built:

- The saving was uncertain. The measurement estimated 10 to 15 G. The baseline was 5.1 G of this pass on
  2026-10-31, and the shared start is only part of the baseline.
- It needed the largest piece of new code: a check across two programs, and a session image of the install
  session in the middle of the dependency apps.
- Passes exist only in the corpus job. A user's `al-runner test` has one pass, so no user run would get faster.

### Phase 4: the Global Triggers setup answer is replayed (cause: 9.1 G of 14.3 G)

Today the first write to a table in a session raises `GetGlobalTableTriggerMask` and
`GetDatabaseTableTriggerSetup` to the subscribers (`Session::global_setup`). The database events themselves (5.2 G)
have effects by design (change log entries) and are not part of this phase.

Decision, to be built only if its measuring step passes the gate below:

1. A recorded run is one ask. Its result is the answer (`GlobalSetup`), the image of the globals it changed and its
   assumption marks. It is recorded only if it wrote no row, raised no event outside the routines it entered, did
   not read the clock, drew no `Random` number and raised no error.
2. Its key: the table, the company, the session values the run read (execution context, client kind), the image of
   the globals the run could read, and the stamp of every table the run read.
3. Before an ask runs, `al-vm` looks for a recorded run of the same table whose globals image and table stamps
   equal the session's now, and whose events have the same subscribers bound now. If one matches, the session
   takes the answer and the changed globals. If none matches, the ask runs and is recorded.
4. The boundary between `al-vm` and `al-testrun`: `al-testrun` puts, once per engine and before the first session,
   the static facts of the routines the Global Triggers subscribers can reach on the engine, as plain data.
   `al-vm` does the recording and the replay with them. `al-vm` does not call back into `al-testrun` and does not
   depend on `al-sema`. A routine the facts do not cover means the ask is not recorded.

What a test can observe of an ask: the answer (which database events follow), the rows the subscribers wrote (none,
or the run is not recorded), the globals they changed (restored), and that a later write to the same table does
not ask again (unchanged: the session still keeps its own setup per table). A test that changes the Change Log
Setup, binds a subscriber or changes a global the subscribers read gets another key and a real run.

Expected saving: 8 to 9 G (the pull request's estimate). Without decision 3 (record globals) it is close to 0 on
Microsoft's apps.

### Platform listings across passes (10.6 G)

No separate mechanism. The try-write suite shares the main program's listings through Phase 2. The testlibraries
pass has other objects, so nearly every listing differs; sharing them would need a rule per listing kind for a small
saving. With Phase 3 not built, nothing needs a program identity across compiles.

### Order, measuring steps and the gate

Phases 1 and 4 each start with a measuring step: a run that records, counts how many replays would apply and why
the others would not, and still runs everything. The phase is built when that step shows a saving of at least 5 G
on BC 29. The repeat noise of the measurement is under 0.5 % (about 1.7 G); a seam change should pay at least three
times that. Phase 2 starts with the check of its point 5, in both directions.

1. The budget changes (see "The budget"): the temporary limit first, then the term for the testlibraries pass.
2. The shared module (decisions 1 to 8), with `LoginMemo` moved onto it. No saving; the WorkDate replay must still
   apply as often as before.
3. Phase 1, the login.
4. Phase 2, the try-write suite. It needs none of the image code, so it can be built in parallel with steps 2
   and 3.
5. Phase 4, the Global Triggers setup. Last: it sits in the path of every first write, and its key is the widest.

### Savings against the limit

| After | Run (BC 29) | Limit |
|---|---|---|
| PR 7754 | 333.2 G | 280.6 G from the formula; 333.2 G temporary |
| Phase 1 (12 to 14 G) | 319 to 321 G | |
| Phase 2 (13 to 15 G) | 304 to 308 G | |
| Phase 4 (8 to 9 G) | 295 to 300 G | 280.6 G plus the term for the testlibraries pass |

The term is not measured yet. One data point: on 2026-10-31 that pass cost 20.1 G with 41 tests that took 0.05 s
(ADR-063, as built). If the pass with no test still costs about that, the term is about 21 G, the limit about
302 G at today's corpus size, and the run ends 2 to 7 G under it. If Phase 4 does not pass its gate, the run stays
at 304 to 308 G, which is over that limit. The estimates of Phases 1 and 2 must also hold.

### The budget

Facts:

- The formula is a fixed part (82.8 G, the empty-corpus run of 2026-10-19 plus 5 %) plus 4.23 M per KiB of corpus
  source. It was set before any extra pass existed. It has no term for a pass.
- The two extra passes cost 47.3 G; the run is 52.6 G over the limit. A pass costs its compile growth, its
  engine, its install baseline and its listings whatever the number of cases.
- The empty-corpus run costs 68.6 G today. So the fixed part already has 10.8 G more room than "today plus 5 %".
- Without the fixed part the run costs about 5.66 M per KiB today, against 4.23 M in the formula. So a growing
  corpus uses up room unless the cost per test falls.
- The test has failed since 2026-11-06. The step that broke it was unplanned (36 to 40 G), and while it failed
  two more unplanned regressions came in (about 14 G and 29 G). All three were found only by this measurement.
- The instruction limit fails a run only where an instruction counter exists (a local run). CI has none and only
  warns.

Decided by the owner, 2026-11-11:

1. **A term per extra pass.** The limit becomes the fixed part, plus the part per KiB, plus one term per extra
   pass. The term of a pass is the cost of that pass with no test, plus 5 %. It is measured the way the fixed part
   is: the BC 29 full run with the cases of the pass deselected, minus the same run without the pass. Each pass
   has its own named constant in `perf_budget.rs`. A pass without a constant gets 0, so a new pass needs the
   owner. The term is measured again when Microsoft's build pin moves or the apps of the pass change. It goes up
   only with the owner's OK.
   - The testlibraries pass gets a term.
   - The try-write pass gets none: Phase 2 removes the pass. Until then its cost is under the temporary limit.
2. **A temporary limit that only goes down.** While the run is over the formula limit, the budget test passes
   when the run is at or under the temporary limit. It starts at today's value, 333.2 G. Each pull request that
   lowers the run lowers it to the new measured value in the same pull request. It is never raised. When the run
   is under the formula limit, the temporary limit and its code are deleted.

How the temporary limit is stored, my reading of the decision, to confirm in the pull request that adds it: as the
amount the run may be over the formula limit, 52.6 G today (333.2 G minus 280.6 G). The formula limit grows with
the corpus source, so a corpus bump does not need the temporary limit raised. When the term for the testlibraries
pass is added, the amount is lowered by that term in the same pull request, so the sum stays where it was.

What follows from it: the limit has no room at the start. New corpus source gets 4.23 M per KiB from the formula
and costs about 5.66 M per KiB today on average. Until Phase 1 or Phase 2 lands, a corpus bump can put a local run
of the test over the temporary limit. The answer then is to land the phase, not to raise the limit.

Options the owner did not take: keep the formula as it is (then the testlibraries pass would need Phase 3, and the
run would end at the limit with no margin); measure both parts of the formula again (it would accept today's cost
per test, including the causes Phases 1 and 4 remove).

### Options not chosen

- **Ask the Global Triggers setup for every table when the session starts, or start sessions with warm
  SingleInstance state.** BC does neither; a test that changes the setup before its first write would see the
  difference.
- **Replay the Global Triggers answer when the subscribers have no side effects** (static reach only). The answer
  also depends on rows, on reads through `RecordRef` and on globals (PR 7754).
- **One program for all passes, with the runtime hiding the extra apps.** Rejected in ADR-063; the reasons hold.
- **Keep the try-write suite's own program and reuse the main baseline across the two programs.** It keeps both
  environments exactly as today, but needs the check across two programs that Phase 3 would have needed, for a
  suite of 33 cases.
- **Start the testlibraries pass from a checkpoint of the main pass's install baseline** (Phase 3). Not built;
  the reasons are in that section.
- **Keep recorded runs on disk.** Possible later. It needs a key over the program and the runtime build.
- **Bit sets for the reach walks, settled routines.** Measured in PR 7754: no gain.

## Consequences

Seams this ADR changes:

- **What a test session starts from** (ADR-013 decision 5, ADR-069 decisions 1 and 6): the install baseline, or a
  login start on top of it.
- **What sessions of one engine share** (ADR-001): recorded runs, kept on the engine behind a lock. The program
  and the engine's own data stay immutable.
- **`al-vm` and `al-testrun`**: recording, session image and replay live in `al-vm`. `al-testrun` owns the key of
  the login and the check of Phase 2, and hands static reach facts to `al-vm` as data (a new, defaulted engine
  field).
- **Passes** (ADR-063 as-built point 8): a suite that differs only in a server setting is a second engine of a
  pass. ADR-063 decision 3 is unchanged: a pass with other apps reuses no runtime state. `work.json` pass names
  and counts change, and it gets counters for recorded runs, replays and runs not recorded.
- **`Engine::write_in_try_allowed`** becomes private behind an accessor.
- **The full-run budget** (`perf_budget.rs`): a term per extra pass, and a temporary limit that only goes down.
  CLAUDE.md's line on the budgets changes with it.

Risks:

1. **An input is missing from a key.** A session then gets a result its own run would not have produced, and
   maybe no test of today shows it. Countered by decisions 2 to 5 and by the state check below, which compares the
   whole state and does not depend on a test reading it.
2. **A piece of state is missing from the image.** Same effect, same counter.
3. **The record variable image** (decision 3) is new code over a state with many parts (filters, keys, marks,
   table globals of ADR-021). An exhaustive destructuring and one unit test per part are required; any part not
   covered means "not recorded".
4. **Fewer replays apply than estimated**, because Microsoft's code leaves state the image cannot hold. The
   measuring steps show this before a phase is built.
5. **Phase 2 changes two test environments** (see there). The check of its point 5 rules out subscribers,
   extensions and reachable code. A later case could still depend on what the check cannot rule out.
6. **Phase 4 adds work to every first write** (a key lookup and a globals image). The VM budgets (`perf_vm.rs`)
   and the measuring step show whether it pays.
7. **Harder to read.** A session's start is no longer one fixed state. `--explain` and `--timings` must say which
   start a test codeunit took and why a run was not recorded.
8. **Memory.** A login start shares unchanged chunks with the baseline; at most 8 per engine.
9. **The budget has little room.** With the term for the testlibraries pass the run ends near the limit only if
   Phases 1, 2 and 4 save what is estimated (see "Savings against the limit").

## Conformance

- **Outcome check, per phase:** with the phase on and with its off switch, every case of every suite on BC 27, 28
  and 29 has the same outcome and message (JUnit files, `tools/compare_junit.py`, zero differences, no allow
  list). A new tool in the form of `tools/fresh_vs_grown.sh` and `tools/shared_vs_private.sh` runs it; CI runs it
  nightly. For Phases 1 and 4 also on Tests-ERM-Purchase, Tests-ERM-Sales, Tests-SCM and NP Retail, because they
  change user runs.
- **State check:** in a check mode, every replay also runs the code for real in a second session started from the
  same state. The two sessions must then be equal: the rows as bytes (`Baseline::to_bytes`) and the session image.
  A difference fails the run and names the first field that differs. This catches a missing input or a missing
  piece of state that no test reads today. For Phase 2 the same check compares the second engine's baseline with
  one run from the start under the setting.
- **The check of Phase 2, point 5:** the `al-test-cli` test on the pinned corpus, and the same function in the
  corpus run. Unit tests, red first, with one fixture app per rule (a subscriber to an outside event, an
  extension, an object in another suite's reach, install code that writes another app's table).
- **Existing checks stay at zero differences:** `tools/baseline_rule_check.sh run`, `tools/demand_vs_eager.sh
  run`, `tools/fresh_vs_grown.sh` and `tools/shared_vs_private.sh`.
- **`--baseline-diff` on BC 27, 28 and 29:** 0 regressions, 0 stale lines, 0 cases without an outcome.
- **Unit tests, red first:** a test per class of decision 2 and per image shape of decision 3; a miss test per key
  input (the rule of `run_inputs.rs`); a session that notes code never takes a replay; a run that touched a
  "must be untouched" field is not recorded.
- **A rule that stops applying is visible:** the counters for recorded runs, replays and runs not recorded are in
  `work.json`, under the work ratchet.
- **Budget:** each phase reports the BC 29 full run with the command of `perf_budget.rs` before and after, and
  lowers the temporary limit to the new value in the same pull request. `perf_budget.rs` gets unit tests for the
  formula with a pass term and for the temporary limit (a run over it fails; a pass without a constant gets 0).

## Owner decisions (2026-11-11)

1. The shared mechanism (decisions 1 to 8) and Phases 1 and 4, each with its measuring step and gate: accepted.
2. The try-write app compiled and installed in the main pass (Phase 2): yes, but only with a check that fails when
   the try-write app has event subscribers or objects the main tests can reach, so that no main result can change
   (Phase 2, point 5).
3. The testlibraries pass: a per-pass term in the budget, the cost of the pass with no tests plus 5 %. Phase 3 is
   not built.
4. A temporary budget limit at today's 333 G that may only go down, removed once the run is under the real budget:
   yes.

## Amendment (Accepted, 2026-11-24): Phase 1 as built, behind an opt-in switch

Status of this section: Accepted (maintainer, 2026-11-24; proposed 2026-11-23). It records how Phase 1 (the login runs once per engine) is built in al-runner issue
8211, where that differs from decision 1, and which conformance items wait until the replay is on by default.

What is built:

- **The session field table** (`al-vm` `session_fields.rs`) is decision 2: every `Session` field is in exactly one
  class (`plain`, `runner`, `counter`, `linked`, `fresh`, `refuse`, `rest`, `own`) of one table, with the predicate of
  each `refuse` and `rest` field next to it. The table generates the pattern that names every field without `..`, the
  check of a session at rest (`Session::at_rest_why`), the image's refuse check (`Session::image_refused_field`) and the
  install code's (`Session::install_refused_field`, read by `install_left`). The session state kept outside `Session`'s
  fields is listed in the same module, and al-test-cli `tests/outside_session_state.rs` keeps that list complete; the
  `static`s of al-testrun are listed in `login_start/outside.rs` under the same test.
- **The session image** (`al-vm` `login_image.rs`): `Session::login_image` freezes a session after the raised login
  into owned data any thread may keep (`LoginImage`: the `plain` fields by value, the nested states, the committed rows
  the login wrote apart from the store it started from, as their bytes (`login_image/rows.rs`, `LoginRows`), and the
  SingleInstance object graph as an arena), or names why not (`NotImaged`). A thaw rebuilds each table the login
  touched from the target's own rows and puts it with al-data `with_committed_tables`. `Session::thaw_login_image` makes a session hold it, or refuses before it changes anything
  (`NotThawed`), so its caller runs the login instead. The image's classes of values are those `Session::state_lines`
  renders exactly, which is wider than decision 3: a temporary record, a codeunit instance and a shared collection are
  imaged as nodes of the graph; the kinds without an exact form are refused, each with its reason.
- **The replay** (`al-testrun` `login_start.rs`): the first session of a login key runs the login and keeps a login
  start (the image, the open's writes, the assumption marks); a later session of the key that passes the gate thaws it
  in place of its login. The gate refuses a run that notes the code it runs, a stability perturbation or a set clock
  start, single instances moved in, the real clock (`ALRUNNER_REAL_CLOCK`) and a real files directory (`--files-dir`),
  and a session that is not a thaw target or whose store has another shape; each refusal is counted by reason. A start
  is kept only from a session that was a thaw target before its login. At most 8 starts and 64 MB per engine.
- **The key** (`al-testrun` `login_replay.rs` `Key`) holds the inputs of decision 4 as the code shows them: the
  committed rows and the backing, the session state lines (with every field the thaw writes or keeps from its target,
  `Session::field_lines`), company, user, run seed, test codeunit, the entry's resource texts (changed by the amendment
  of 2026-11-25), the client, the session flags, the license, the skipped installs, the isolation and the hub, and the
  process settings a serve request sets.
  *Built (2026-11-24, after acceptance):* the key also holds the engine's emit version (by its reader) and
  `refused_reads`, one digest of the engine's `unseeded` and `demo_tables`, which a kept engine resets per request and
  the login reads. Every Scratch and "Set by a run" engine field is listed under a test in `login_start/outside.rs`.
  The key also holds the run clock (`Key::clock`), so a login start kept on one UTC day is never replayed into a run of
  another day; pull request 8472 (the run clock begins once per run, issue 8457) added it, because the replay (pull
  request 8665) landed first.
- **The check** (`ALRUNNER_LOGIN_REPLAY_CHECK=1`) is the state check of the Conformance section: no session takes a
  start; each new key's session is frozen, thawn into a twin and compared (the round trip), and each later session of a
  key is compared with a thaw of the key's start (replay vs run). Its report names where two states differ, never a
  value.

Where it differs from decision 1: the pool of starts and the replay decision live in al-testrun (`login_start.rs`),
next to the runner's other per-engine state, and the image and its field table in al-vm. `LoginMemo` (al-testrun
`install.rs`) stays: it records the WorkDate step, which a session that replays its login does not run; it is not
moved onto the image.

The replay is opt-in: it runs only under `ALRUNNER_LOGIN_REPLAY=1`, read by the front ends (decision 8). With it off,
every session runs its own login as before.

What waits until the replay is on by default:

- the outcome check of the Conformance section over every suite on BC 27, 28 and 29 and the partner suites, with the
  replay on and off;
- the budget measurement of Phase 1 and the lowering of the temporary limit;
- the counters of recorded runs, replays and runs not recorded in `work.json`, under the work ratchet (today they are in
  the check's report and in serve's `timings.loginReplays` and `timings.loginStarts`).

### Amendment (Accepted, 2026-11-25): the login key holds the resource texts the login read

Status of this section: Accepted (owner, 2026-11-25), on [al-runner issue 8211](https://github.com/aldevtools/BusinessCentral.AL.Runner/issues/8211).

The login key holds only the resource texts the login read, each as its SHA-256 digest, as install-once holds them
(`Session::resource_reads`; `NavApp.ListResources` counts as reading every file of its app), in place of every resource
text of the run. The reads are the session's up to the end of its login, those of install code included when it ran in
the session. The first session of a base key records them with its start. A later session takes that start only when
its texts of those names are the same. A login that read none matches any texts. al-vm `TextsRead` (`resource_reads.rs`)
owns "the texts of what was read are still the same" for both install-once and the login start, and al-testrun
`login_replay::StartKey` is the base key with the texts its login read; the check finds a session's first state by the
same rule and keeps comparing across test codeunits. The test codeunit stays in the key (al-runner issue 8211).

### Amendment (Accepted, 2026-11-26): the limits of the login-start pool are settings of the run

Status of this section: Accepted (owner, 2026-11-26), on [al-runner issue 8211](https://github.com/aldevtools/BusinessCentral.AL.Runner/issues/8211); changed 2026-11-27 (al-runner issues 9173, 9174).

The pool's two limits become settings, with the defaults of the 2026-11-24 amendment: `ALRUNNER_LOGIN_REPLAY_MAX_IMAGES`
(starts kept, default 8) and `ALRUNNER_LOGIN_REPLAY_MAX_MB` (MiB of all kept starts, default 64), read by the front ends
next to `ALRUNNER_LOGIN_REPLAY` and carried in the run options. A value outside the whole numbers from 1 to
18446744073709551615 (`ALRUNNER_LOGIN_REPLAY_MAX_IMAGES`) or from 1 to 17592186044415 (`ALRUNNER_LOGIN_REPLAY_MAX_MB`)
stops the run with an error naming the variable, also when the replay is off. `al-runner serve` reads both once when it
starts and exits there with that error; its requests use the values read then, since the environment does not change
while it runs (al-runner issue 9174). The 16 MB limit per start and the 64 refused keys stay fixed. A start larger than
the smaller of 16 MB and the MB setting is not kept (`too large`). The run sets the caps on every engine it uses, kept
ones included, and starts beyond the caps go at once, least recently used first. Kept starts are resident memory, and
they hold at most the smaller of the MB setting and the count at 16 MB a start (al-runner issue 9173). When a memory
limit is set (`--max-memory`, or serve's `maxMemory` per request) and a run keeps starts, the run stops before it starts
when that most is not below the limit, with an error that names the limit and the setting that binds; a refused serve
request leaves the kept engine and its starts as they were. The memory pool counts the room that most still leaves the
kept starts before it admits a test thread, so a raised setting lowers the test threads of both serve and a one-shot
run. In a one-shot run it only makes a hard stop less likely: the reserve is part of the admission check, never of the
hard stop. No start is dropped for memory, so the hit rate never depends on timing.
Measured on a real suite (al-runner issue 8211): 61% of entries replayed at 8 starts, 87% at 32 and 99% at 128, with 0
differences in the check and identical answers.

### Amendment (Accepted, 2026-12-19): a login start serves other test codeunits; a set clock start no longer gates

Status of this section: accepted by supervisor, 2026-12-19, on [al-runner issue 8211](https://github.com/aldevtools/BusinessCentral.AL.Runner/issues/8211).
It changes two earlier texts: the 2026-11-25 sentence "The test codeunit stays in the key" and, with it, the maintainer's
public condition on issue 8211 ("until a repeat across test codeunits is measured on a real app"); and the gate list of
2026-11-24 ("a stability perturbation or a set clock start").

What is built:

- **The key holds the test codeunit only when the login read it.** `Session::test_object` is private to al-vm
  (`test_object.rs`, `TestObject`). Every read by runtime code goes through `Session::test_object()`, which notes the read; the
  open resets the note when the session enters its codeunit (`Session::enter_test_object`). `StartKey::codeunit` holds the
  recording session's codeunit when the note is set, else `None`: `StartKey::fits` serves a start with `None` to a session
  of any test codeunit and a start with `Some(c)` to codeunit `c` only. `Key` has no `test_codeunit` field any more
  (`Key::test_codeunit` is a `NotCompared` detail the lookup reads).
- **The read sources, each through the noting accessor:** the AutoFormat writer check (`auto_format_writer.rs`), the check
  for a subscriber to an event the runtime does not raise (`dispatch.rs` `unraised_subscriber_where`, asked by the page
  caption class, the UI caption translation and the report placeholder and report save checks), the permission probe
  (`permissions/permission_probed/runner_sets_insert.rs`) and the partner login's "what a test can see" check (al-testrun
  `partner_login.rs` `seen_by_test`). AL code has no built-in that names the test codeunit; code that asks for "the current
  test codeunit", the sessions' test context or the codeunit id through an event reaches one of these sources or none. A
  read nobody classified cannot exist: the field is private, so a new reader has no way to the value except the noting
  accessor, and a read that is a read-without-list is a read.
- **The reads that are not noted, each because its caller holds the answer by content:** the login key (`login::decide`'s
  answer is the key field `login_raise`, read before the login runs; the codeunit itself for the start's lookup), the
  state check of a session at rest (`install_left/reads.rs`), the park and restore of a background session
  (`bgsession.rs`) and the note of a method's TestPermissions (al-testrun `runner_reset.rs` and `al_runner.rs` keep the
  codeunit itself next to the value; the reader `test_method_state` compares it through the noted accessor). The al-vm test `unnoted_reads_are_listed` and the al-testrun test
  `unnoted_reads_of_the_test_codeunit_are_listed` fail on a new file that calls them.
- **`login::decide`'s answer is a key field** (`Key::login_raise`: `Some(fallback)` when the login is raised): two codeunits
  with another answer never share a key. (Proposal 1 of issue 8211 used only this answer and missed the readers above;
  the noted reads cover them.)
- **The gate no longer refuses a set clock start.** `Key::clock` holds the session's clock by content, and a set clock start
  is a `FixedClock` like the run clock. A stability perturbation is still refused. The corpus starts each codeunit's clock at
  the oracle's JUnit timestamp, so a start serves the sessions with the same start second; the others run their login.
- **The check** drops its tally "across test codeunits": a key holds no codeunit, so "replay vs run" covers the
  cross-codeunit replays. It counts each later session of a key that should have a start and has none ("no kept start":
  the caps dropped it, or the key's first session was kept from recording one). A session that is no thaw target
  (`Session::thaw_target_why`) runs its login under the replay too: it is counted as refused by the gate, not there (nightly
  of 2026-12-24, BC 27: 209 sessions, "target: unmeasured"). Passes run in parallel, so the check
  holds a lock from noting a new key until its start is kept. A key whose session is not imaged is never replayed, so
  its sessions are not counted there. A first state is kept once per key and its rows, cells and state lines are shared with the other
  keys' (`login_replay/difference.rs` `Interned`): the check's memory stays at that of a run without it (see Evidence).
  The check's twin starts with `Baseline::codeunit_left` too (`PortableBase`): without it, the check named
  `field.codeunit_left` as a difference of a testlibraries-pass session that starts from what a codeunit left; the replay
  was never wrong there (the thaw keeps its target's own flag, and the key holds it), the check's twin was.
- **The replay stays opt-in** (`ALRUNNER_LOGIN_REPLAY=1`). The corpus CI sets it for the normal run with
  `ALRUNNER_LOGIN_REPLAY_MAX_IMAGES=4000` and `ALRUNNER_LOGIN_REPLAY_MAX_MB=4096`; its eager, fresh and cached comparison
  runs leave it off, so those comparisons are also an on/off check of every outcome. The nightly set runs
  `ALRUNNER_LOGIN_REPLAY_CHECK=1` per version with the same two caps (`tools/login_replay_check.sh`) and fails on any
  difference and on any session with no kept start. It prints the sessions refused by the gate with their reasons, and
  fails when they are more than 10 percent of refused + checked, or when a pass with something to compare checked none.
- A session whose state holds a value with no comparable form ("not comparable": a codeunit global such as an open stream)
  has a real login in the check; its state is never imaged (`login_image/freeze.rs`: the image refuses what `state_lines`
  names opaque), so a start of it does not exist and is never replayed.

Evidence:

Measured on the release binaries of the code commits `9fde0e8ac7` (CPU, outcomes) and `f13f81784d` (check); later commits
change tests and documents only. Every run: cores 0-3, 24 GB memory limit, the corpus of this branch, `--require-dotnet`.

- **Condition 1, the check (0 differences).** `tools/login_replay_check.sh` on one `ALRUNNER_LOGIN_REPLAY_CHECK=1` run per
  version: BC 27: replay vs run 900 checked, 0 differ, round trips 0 differ, real logins differing in content 0; BC 28:
  967 checked, 0 differ, round trips 0, real logins 0, 93 not comparable (never imaged); BC 29: 935 checked, 0 differ,
  round trips 0, real logins 0, 92 not comparable. Two defects were found and fixed on the way, both in the check's twin and
  not in the replay: a twin that did not start with `Baseline::codeunit_left`, and a twin that took it from `data_now`,
  which also holds "runs inside its test codeunit" (it differed in every round trip of the main passes).
- **Condition 2, outcomes switch off against on.** Every junit file of the run (main pass, testlibraries, onprem,
  onprem-dotnet, install-session, login-session, implied-app, trywrite-allowed; isolation passes on BC 28), per test, all
  attributes but the time: BC 27 0 of 50,034 main-pass tests differ, BC 28 0 of 50,314, BC 29 0 of 50,489, and 0 in every
  smaller pass. Two earlier pairs per version (code before the two commits above) also differ in none (BC 29 50,489,
  BC 28 50,314 and the BC 27 pair).
- **Rerun on the merged head** (`d6dc7741df` merged, 2026-12-20, code of `09cd624db3`): check mode BC 27 804 checked, 0 differ, round trips 0, real logins 0; BC 28 890, 0, 0, 0 (93 not comparable); BC 29 920, 0, 0, 0 (92 not comparable). Switch off against on, all junit files: 0 differ of 50,034 (BC 27), 50,314 (BC 28), 50,489 (BC 29) main-pass tests and in every smaller pass. Check peaks 9,608 / 8,825 / 9,822 MB.
- **Condition 3, indirect reads.** The sources are named above (the noted readers; four unnoted callers, each with its reason). An unclassified read counts as a read: the object index is a private field of `TestObject` (`test_object.rs`), its only noting reader is `TestObject::get`, which sets the note before it returns the value, and the one way around it, `by_content`, is listed by the tests `unnoted_reads_are_listed` (al-vm) and `unnoted_reads_of_the_test_codeunit_are_listed` (al-testrun), which fail on any new file that calls it.
- **Condition 4, the nightly check and its memory.** The check run's peak is 9,456 MB (BC 27), 8,719 MB (BC 28) and
  9,823 MB (BC 29). The CI form of the normal run (`--all-versions`, one process, 16 GB limit, 4000 starts, 4096 MB): peak
  10,022 MB with the switch off and 12,060 MB on. The peaks of the check runs above are with the default 8 starts and
  64 MB, which left later sessions uncompared without counting them.
- **The check as CI runs it now** (4000 starts, 4096 MiB; BC 29, 2026-12-22): 3920 checked, 0 differ, 0 with no kept
  start, 92 not comparable, round trips 0 differ, peak 12,168 MiB (CI runner: 16 GB). Before the lock, the same caps
  left 741 sessions with no kept start. BC 27 and BC 28 were not measured in this form.
- **CPU.** The load of the machine made user seconds a poor measure (two runs of one binary differ by 40 %), so the count
  is user instructions (`perf stat -e instructions:u`), which no load changes; the two runs of a pair ran at the same time.
  Off against on: BC 27 5.013e12 -> 4.134e12 (-17.5 %), BC 28 6.154e12 -> 4.500e12 (-26.9 %), BC 29 5.451e12 -> 3.381e12
  (-38.0 %); CPU seconds of the pair (task clock) 1135 -> 954, 1009 -> 771, 979 -> 691. Starts: BC 27 1798 replayed against
  3547 kept, BC 28 2855 against 2108, BC 29 3458 against 1680.
  Before `9fde0e8ac7` the switch cost user time on BC 27 (807 and 765 s off, 950 and 916 s on, the code of the earlier
  measurement). A profile of that run (instructions) put 6.1 % of the whole run into `size::frozen_bytes`, `node_bytes` and
  `RecordNode::heap_bytes`: `State::bytes` summed `LoginImage::kept_bytes` of every kept start, each a walk over all its
  nodes, on every session and in every pass of `evict_for`, so the cost grew with the square of the starts kept (3547 on
  BC 27). The image's own build was 0.1 % of the run. `kept_bytes` is now measured once per image.
- **Why the key keeps its clock parts.** The start of most keys differs from the nearest earlier one only in the clock
  (`last_stamp`, the clock offset: 3205 of 3546 new keys on BC 27). Dropping those from the key needs a proof that the login
  does not read the clock. A probe that noted every read of the session clock (`now_millis`, so every stamp) between the
  codeunit's entry and the end of the login found a read in every one of 3719 first logins of a BC 27 run. The parts stay in
  the key.

### Amendment (Accepted, 2026-12-23): the corpus gives the codeunits of one day one clock start

Status of this section: Accepted (2026-12-23), on [al-runner issue 11268](https://github.com/aldevtools/BusinessCentral.AL.Runner/issues/11268).
It changes one sentence of the 2026-12-19 amendment: "The corpus starts each codeunit's clock at the oracle's JUnit
timestamp, so a start serves the sessions with the same start second". The corpus now starts it at the run clock's time of
day of the oracle's day (ADR-045, amendment 2026-12-23), so a start serves the sessions of that day. `Key::clock` and
`last_stamp` stay in the key: the login reads the clock, so a start is never moved to another clock.
