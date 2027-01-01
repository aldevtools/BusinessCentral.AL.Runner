# ADR-087: One effect log for "what ran between two points"

- Status: Accepted
- Date: 2026-12-15 (accepted by the owner)

The owner accepted this ADR on 2026-12-15. It contains no code. The steps of section 6 build on it.

Words used here:

- **Effect**: something code did that later code or the test can see: a database write, a commit, a rollback, a
  trigger run, a subscriber run, a caught error (asserterror, TryFunction, guarded `Codeunit.Run`), a builtin call
  that reads or writes session or platform state.
- **Window**: the effects between two points of one session's run, in order.
- **Gate**: code that decides whether a measured answer is served, or main's answer (often a refusal) is kept.
- **Cell**: one measured case of a corpus probe.

## Context

### The problem, in counts

The study of 2026-12-15 (`design-vs-language-1215.md`, 165 runner pull requests with three or more review rounds,
760 blocking findings) found:

- **93 findings in 52 pull requests** criticize code that lists, one by one, the paths or kinds of code that may
  run between two points. 66 of the 93 came in round 2 or later. It is the largest structure fact in the study.
- The raw classification rows hold 96 such rows (control and double-classified rows included). Their outcomes:
  49 gate cut back without a measurement, 18 code fix, 10 measured and BC matched, 7 measured and BC differed,
  12 open, dropped or unknown. 61 of the 96 sit in code a previous fix round added. 57 repeat a finding at the same
  gate.
- Recurring finding 38 (`docs/agents/recurring-findings.md`) names the pattern: "Listing, one by one, the code that
  may run between two points. Each review round finds another kind." The study counts 22 direct citations.
- 82 findings criticize gates that read facts BC cannot see (call depth, counts, positions). Several of the lists
  below are built from such facts.
- The pull requests the study names for this pattern: number sequences after a failed test (9722, 12 rounds, closed
  after 50 h), install-user login marks (10360, merged and then reverted by commit `12cca7e618`), xRec chains
  (9525, 9702, 9328), stopped partner subscribers (9620), the FieldRef trace gate (10355), XMLport root bodies
  (10420), OnAfterInitialization (9925, 7 rounds, closed after 204 h), shared codeunit clear (9885), the citation
  converter (9454).
- Loops that ended when the list became one owner: one ordered write log (10433), one counter (9333),
  `stop_left.rs` (9703), a method count (9719), an allowlist at the dispatch point (10034).

My reading of the 53 rows of those 16 pull requests (estimate): about two thirds ask "what ran between two points".
The rest list something else: session state fields (9620, 9703), carriers of a marked value (10360, the subject of
the parallel ADR on value marks), tree positions (9885), tool input (9454). This ADR covers only the first group.

The study names `crates/al-vm/src/exec/reach.rs` as the top file. That file is not on main: it came with pull
request 10360 and left with its revert. Today's `crates/al-testrun/src/reach.rs` is a static report, not that file.

### Inventory: who answers "what ran since X" today

Read on main at `e326a85cd9`. Paths are under `crates/`. "Always on" means the cost is paid in every run.

**A. Counters on `Session` (always on)**

| What | Where | Read by |
|---|---|---|
| `calls_made`: calls of AL routines, also the call serial | `al-vm/src/lib.rs:1012`, bumped in `call_with_facts` (`lib.rs:2298`) | `records.rs`, `isdirty.rs`, `globaltriggers.rs`, `clear_shared_codeunit/walk.rs` |
| `caught_errors`: errors AL code caught | `al-vm/src/lib.rs:886`, `caught_errors.rs:31` | `pages/rows.rs`, `pages/document_handler_error.rs` |
| `commits` | `al-vm/src/lib.rs:1234`, bumped in `transactions.rs:958` | al-test-cli `isolation.rs`, al-testrun |
| `rollbacks` | `al-vm/src/lib.rs:1037`, bumped in `lib.rs:1786` | page code |
| `writes` (write clock) and the hidden row marks | `al-vm/src/lib.rs:1035`, `al-vm/src/row_writes.rs:26`, `al-data/src/memory/row_writes.rs` | page code, "row written since a mark" |
| `runner_steps`: runner steps running now | `al-vm/src/lib.rs:898`, `single_unmeasured.rs:105` | SingleInstance read gates |
| `sql`: statement and row counters | `al-vm/src/lib.rs:1014`, `sqlcount.rs` | `SessionInformation` builtins (AL-visible) |
| Store counters `change_counter`, `accesses`, `writes` | `al-data/src/memory.rs:944`, `:1047`, `:1052` | the logs of group B and C |

**B. Transaction logs**

| What | Where | Records |
|---|---|---|
| `OpenTx::writes` (`TxWrite`) with `TxState::commit_counter` | `al-vm/src/state.rs:129`, `:463`, `:44`; written by `records/stale.rs:25` and `records/write_notes.rs`; completeness check `records/stale.rs:459` (`writes_all_noted`) | Record writes of the open transaction, in order |
| `TxState::ended`, `rolled_back`, `rollback_unpinned`, `rollback_kind`, `last_commit`, `write_counts` | `al-vm/src/state.rs:46-62` | what ended the last transactions and how |
| `Notes::tx_log` (`TxPoint`, `TxPointKind`, `CommitBy`) | `al-vm/src/sequence_start.rs:92`, `:137`, `:145`, `:158`; written at `:555`, `:565`, `:579` | commits (by what), rollbacks, test body start and end |
| `Notes::rollback_by` (`RollbackBy`), `tx_changes` (`TxChange`) | `al-vm/src/sequence_start/tx_changes.rs:29`, `:47`, `:107` | what the next rollback is the rollback of |
| `SequenceTx` and `CommitSite` | `al-vm/src/sequence_tx.rs:56`, `sequence_tx/commit_site.rs:16`, `:83` | where a commit ran, as a string of frame letters `P`, `R`, `X` |
| Runner rollback `Log`, `Stretch`, `Call`, `Committed` | `al-vm/src/storage_checkpoint/runner_rollback.rs:60`, `:70`, `:85`, `:134`; entry `storage_checkpoint.rs:149`, `:160`, `:168` | NumberSequence and IsolatedStorage calls per key, each with three "commits before" counts |
| Hub sequence `Log` | `al-vm/src/hub_sequences.rs:22`, `storage_checkpoint/hub_rollback.rs:52` | the same question for another runner |
| `GuardedBody::step` | `al-vm/src/records/guarded_run_body.rs:22`, `:35`, `:98`, `:133` | Modify, then Commit, then error inside a guarded run; anything else is `Other` |

**C. Counts of what a test reached**

| What | Where | Records |
|---|---|---|
| `DataAccess`: 24 counters, and `RefLoads` with 4 more | `al-vm/src/sequence_start.rs:31`, `:124`; written by `al_table_call` (`:293`), `counted_ref_op` (`:358`), `note_other_access` (`:424`), `note_session_call` (`:433`), `note_page_call` (`:455`) from 13 call sites in `ctx.rs`, `sessionops.rs`, `records.rs` | calls by builtin kind; each counter was added for one probe cell |
| `Reached`, `Interval` | `al-vm/src/sequence_start/interval.rs:11`, `:143` | the classes the cells use, derived from two `DataAccess` values |
| `Notes::storage_calls`, `taken` | `al-vm/src/sequence_start.rs:92`, `:475`, `:507` | NumberSequence and IsolatedStorage calls since a start |
| Failed-test gate | `al-testrun/src/isolation/failed_test.rs:32`, `:95` | compares the values above around a test body |

**D. "Running now" stacks (what a call is inside of)**

| What | Where |
|---|---|
| `validate_events`, `validate_site`, `validate_sites`, `write_trigger_runs`, `plain_proc_xrec`, `ext_xrec_triggers`, `ext_before_watch`, `insert_delete_calls`, `write_calls`, `statement_table_triggers`, `run_callers` | `al-vm/src/lib.rs:1057-1095`, owners under `al-vm/src/records/` (`nested_validate.rs`, `running_call_xrec.rs`, `write_call_xrec.rs`, `insert_delete_xrec.rs`, `ext_trigger_xrec.rs`) |
| `events.subscriber_stack` | `al-vm/src/state.rs:741` |
| `record_calls` | `al-vm/src/lib.rs:1171`, `permission_bulk_no_match.rs:55` |
| `dirty_frames` | `al-vm/src/lib.rs:1018`, `isdirty.rs` |

**E. Watches and traces**

| What | Where |
|---|---|
| `RaiseWatch`: which `Global Triggers` raise changed a watched global | `al-vm/src/raise_watch.rs:77`, `state.rs:782` |
| Append watch of the store | `al-data/src/memory/append_watch.rs` |
| Impact trace (ADR-043): events raised, tables touched, routines entered, per test; off unless asked | `al-vm/src/impact.rs:25`, `:80` |
| `report.caller_writes`: procedures run on a report variable before its run | `al-vm/src/caller_writes.rs` |
| Consistent marks: `MarkerUses`, `OtherUses`, what variables did after a mark | `al-vm/src/consistent_marks.rs`, `records/guarded_run_body.rs:35` |

**F. State comparisons (before and after, no log)**

| What | Where |
|---|---|
| `StopLeft`, `BeforeCode`, `CodeLeft` | `al-vm/src/stop_left.rs:30`, `:57`, `:64` |
| `install_left` and the session field table | `al-vm/src/install_left.rs`, `session_fields.rs` |
| `single_track::Track` | `al-vm/src/single_track.rs:98` |

**G. Static lists of what code may do (before it runs)**

| What | Where |
|---|---|
| `Engine::lasting_effect` with `PLAIN_SYSTEM`, `PLAIN_RECORD` | `al-vm/src/effects.rs:25`, `:70`, `effects/open_risk.rs` |
| Builtin classes `NEUTRAL_*`, `OTHER_*` (9 lists) | `al-testrun/src/runtime/written/builtin_class.rs:70-456` |
| Static reach report | `al-testrun/src/reach.rs:129` |

Facts from the inventory:

1. Groups A to C hold at least 14 separate owners that record the same events: a call, a write, a commit, a
   rollback, a caught error. Thirteen of their files have 5 419 lines together (counted with `grep -c`).
2. `commit_transaction` (`al-vm/src/transactions.rs:958`) calls at least seven per-feature hooks in a fixed order, and its
   caller `commit_logged` (`sequence_start.rs:569`) two more. `rollback_transaction` (`lib.rs:1786`) calls at least five.
   A new feature that needs to know about commits adds one more.
3. The shared events already pass through few places. Every AL routine call (procedure, trigger, subscriber,
   handler, OnRun, TryFunction) goes through `Session::call_with_facts` (`lib.rs:2298`). `Store::commit` is called
   in one place (`transactions.rs:964`), `Store::rollback` in one (`lib.rs:1789`). The lists do not come from many
   dispatch points. They come from each feature keeping its own notes at them.
4. Several logs store derived numbers instead of order: `Call::commits_before`, `all_commits_before`,
   `world_commits_before`; the 24 `DataAccess` counters; the frame letters of `CommitSite`. Review then finds a
   case where two orders give the same numbers (9722 round 8: "the pair does not say where the Run frame sits";
   9525 round 3: "does not check that the Modify came before the Get").
5. One log already has the right form. `writes_all_noted` checks the write list against the store's own change
   counter. If any write is missing from the list, the gate knows and gives up. Pull request 10433 ended on it.

## Decision

One owner in `al-vm` records the effects of a session in order, at the dispatch points. Gates ask it for
a window and compare the window with the sequences their probes measured. Features stop keeping their own logs of
calls, writes, commits, rollbacks and caught errors.

### 1. The log

One module, `al-vm/src/effect_log.rs`, owns one field of `Session`. It holds:

- **Class counts, always on.** One `u64` per effect class. They replace `commits`, `rollbacks`, `caught_errors`
  and the like. Cost: one add where today's counter adds.
- **Entries, only while a window is open.** An append-only list of small `Copy` entries.
- **Open marks.** A mark is a position in the list. The list is cut back when the last mark closes.

An entry is one of:

| Entry | Recorded at | Holds |
|---|---|---|
| `Run` begin and end | `call_with_facts` (`lib.rs:2298`), from a role its caller passes | role, object, routine, how it ended (returned, error, refused) |
| `Write` | the al-vm write paths that call the store (`records/op_inner.rs`, `delete_all.rs`, `rename.rs`, page save, XMLport import) | table, company, kind, row key handle, store change counter before and after |
| `TxEnd` | `commit_transaction` (`transactions.rs:958`), `rollback_transaction` (`lib.rs:1786`) | commit or rollback, and by what (statement, guarded run, isolated subscriber, transaction world, asserterror, runner) |
| `Caught` | `catch_error` (`caught_errors.rs:31`) | what caught it (asserterror, TryFunction, guarded run, handler) |
| `Builtin` | the one builtin dispatch of the executor | `BuiltinId`, only for builtins the catalog classes as touching session, platform or table state |
| `Opaque` | wherever the runtime runs something it cannot name (a .NET call, a background session start, a host call) | a reason |

**Roles, not frames.** A `Run` entry is written only for a call that BC starts on its own: a trigger, a
subscriber, a handler, an OnRun, a TryFunction, a runner step. A plain procedure call writes no entry. Its effects
appear in the window with the role of the nearest enclosing `Run`. `window.matches` sees only that nearest role for
each entry, never the stack of open runs. This follows the owner rule of 2026-12-03: depth
and hop count are never shapes, and neither is the app of the code. A gate cannot read call depth from the log
because the log does not hold it.

The caller knows the role. The callers of `Session::call` are a closed set: `records::run_trigger`,
`run_ext_trigger`, `dispatch::raise`, `pages::page_trigger`, `transactions::codeunit_run`, the UI handler dispatch,
the TryFunction entry (`lib.rs:2636`), the executor's plain call. Today a gate that needs the role reads it back
from frame kinds (`CommitSite`, the `ObjKind::Page` test of pull request 9722).

### 2. How gates query it

The query surface is small on purpose:

- `mark()` gives a mark. `window(mark)` gives the entries since it.
- `window.is_empty()`.
- `window.matches(cells)`: the window, seen from the gate's subject, equals one of the listed sequences. It
  returns that cell, with its corpus citation or assumption id.
- Nothing else. No `contains`, no `count`, no `any`. Those are how a gate ends up ignoring a kind of code it never
  listed.

A gate's cells are one `const` table next to the gate: sequence, verdict, citation. A sequence element names an
entry class and role, and how the entry relates to the gate's subject (same row, same table, another table, same
key). A window that holds anything a sequence does not name is not equal to it. The gate then keeps main's answer.
So a new kind of code between the two points can only make a gate serve less, never serve an unmeasured case.

Two limits on equality, both explicit in the table:

- **Repeats.** A sequence may say "one or more of this entry" only when the cited cells measured one, two and many
  (owner rule "no count caps").
- **Entries that cannot matter.** One shared table lists entry classes a subject cannot observe, each with its pin
  (ADR-080). A gate cannot add its own. Example: a read-only builtin on another table.

An `Opaque` entry, an overflow of the entry cap, or a `Write` whose counters do not chain to the store's
`change_counter` makes the window unknown. An unknown window matches nothing.

### 3. Cost when nobody reads

- No open mark: each dispatch point pays one branch on one field, as the impact trace does today (`impact.rs`).
  The class counts replace counters that already exist.
- Open mark: one push of a `Copy` entry per effect. Plain calls push nothing. For writes this replaces today's
  `note_write`, which clones the primary key into a `Vec<Value>` per write (`records/write_notes.rs`).
- Memory: entries are capped per window. Over the cap the window becomes unknown. The cap is one constant. Step 1
  sets it above the largest window of every case today's gates serve in the corpus and in the partner suites,
  measured in the differential run. A test fails when a served case reaches the cap. The size of a window decides no
  verdict in those suites. When a window of another project reaches the cap and keeps today's answer, the runner says
  so in its output: one line that names the test and the cap. A Rust test covers that line.

### 4. What it deletes

In migration order. Each line goes only when its readers read the log.

- `Notes::tx_log`, `TxPoint`, `TxPointKind`, `CommitBy`, `commit_by`, `rollback_by` (`sequence_start.rs`,
  `tx_changes.rs`); `Committed` and the three `commits_before` counts of `Call` (`runner_rollback.rs`).
- `OpenTx::writes`, `TxWrite`, `commit_counter`, `writes_all_noted`, `last_commit`, `rolled_back`,
  `rollback_kind`, `rollback_unpinned` as stored state (`state.rs`, `records/stale.rs`, `write_notes.rs`).
- `Stretch`, `Log` of the runner rollback and the hub sequence `Log`; `storage_calls`.
- The 24 `DataAccess` counters and `RefLoads`. `Reached` and `Interval` stay as names of cells and read a window.
- `CommitSite`'s frame letters; `GuardedBody::step`.
- The `Session` fields `commits`, `rollbacks`, `caught_errors`, and the hooks of the commit and rollback paths that only feed
  these logs.

Not deleted:

- Group F (state comparisons). They answer "what is different now", which a log of effects cannot answer better.
- Group G (static lists). They answer before the code runs. One duplicate is worth its own issue: al-vm
  `PLAIN_SYSTEM` and al-testrun `NEUTRAL_SYSTEM` class the same builtins in two crates.
- `sql` counters (AL-visible, own model), row write marks (they live with the row), the impact trace (other
  purpose, off by default), `calls_made` as the call serial.
- Group D ("running now" stacks) in the first pass. The open `Run` entries are the same information, so a later
  step can replace them. That step is not in the size estimate.

### 5. Does it change a seam?

No ADR-defined seam changes. The `Store` and `SnapshotStore` traits (ADR-003, 004), `Ctx` (ADR-008, 011), `Value`
(ADR-010), the IR (ADR-011, 033) and the host traits of `al-host` stay as they are. The log lives in `al-vm`.
Writes are recorded in al-vm and checked against the store counter that exists, so `al-data` does not change.

Steps 1 to 3 below only add: a module, one `Session` field, public methods. By hard rule 5 that needs no ADR.

Steps 4 to 7 remove public items of `al-vm` that `al-testrun` and `al-test-cli` call: `Session::commits` (a public
field), `Session::data_access`, `note_tx_ends`, `note_body`, `DataAccess`, `TxPoint`, `TxPointKind`, `CommitBy`,
`begin_runner_log`. No ADR names the `Session` methods as a seam. They do cross a crate boundary, and
`docs/adr/README.md` says seams between crates change only through an ADR. The owner confirmed on 2026-12-15 that
this ADR covers the removal of these items in steps 4 to 7.

### 6. Migration

Each step is one pull request. Each keeps `cargo test` green and `--baseline-diff` empty on BC 27, 28 and 29, with
no change in the flagged ids.

1. **The log, no reader.** Module, entries, class counts, marks, recording at the dispatch points. Rust tests per
   dispatch point. A differential mode keeps a window open for a whole corpus run and checks at every test end
   that the entry counts equal today's counters (`commits`, `rollbacks`, `caught_errors`, the store's
   `change_counter`). This proves the dispatch points are complete before any gate depends on them. `perf_vm` and
   the corpus budget are read before and after. A Rust test checks that two windows which differ only in how deep
   plain calls nest hold equal entries.
2. **Transaction ends.** `tx_log` and its types read from the log. The old list stays one more pull request as a
   debug check that both give the same answer, then goes.
3. **Writes.** `stale_verdict`, `write_notes.rs` and the SaveAs trigger gate read `Write` entries.
4. **Runner rollback and hub logs.** Per-key call lists become window positions.
5. **`DataAccess`.** The cells of `interval.rs` and `failed_test.rs` become sequences.
6. **Commit sites and guarded run bodies.** Frame letters become roles.
7. **Counters and rule.** The three counter fields go. Recurring finding 38 and `docs/agents/brief.md` get one
   line: a gate that asks what ran reads the effect log. A test fails when the `counter` class of
   `session_fields.rs` gains a member.

Rule for every step from 2 on: the new gate must answer as the old gate does for every corpus test and every
best-ever id of the partner suites. Where the log shows the old gate served a window no cell measured, that is a
finding with its own issue and probe. It is not fixed by a silent refusal in the migration pull request (owner
rule "no interim refusal").

Steps 2 to 6 touch different owner files and can run in parallel after step 1.

### 7. Performance against the budgets

Budgets from `docs/architecture.md`, "Budgets":

- Interpreter `call` benchmark: cap 2 525 instructions per iteration, today 2 295. The log adds one branch per
  call with no open mark, and no entry for a plain call with one. Expected cost: a few instructions (estimate).
- Interpreter `records` benchmark: cap 16 261, today 14 916. A write pushes one entry and no longer clones the key
  for `note_write`. Expected: equal or lower (estimate, to be measured in step 1).
- Full corpus run: cap 155 G instructions, today 143.9 G, so about 7 % of room (derived). Step 1 must show the
  differential mode off costs under 0.5 % (target, not a measurement). If a step needs more, the step is redesigned.
  No cap is raised (ratchet rule).
- The work ratchet (`metrics/<major>/work.json`) counts compiles and objects. The log does not move it.

## Consequences

Easier:

- A gate about "what ran" has one place to ask and one form: a table of measured sequences. A reviewer checks the
  table against the probe, and does not have to think of code paths the author missed.
- An unlisted kind of code makes a gate keep main's answer. Review round N cannot find "one more kind" that is
  served by mistake.
- Order is stored once. Derived counts that lose order go away.
- A new feature adds cells, not a hook in `commit_transaction`.

Harder:

- Every effect path must reach the log. A missed dispatch point is wrong for every gate at once.
- Gates become exact. Today's wider predicates serve some windows no cell measured; the migration finds them, and
  each one costs a probe.
- The migration rewrites the files with the longest review loops in the study.

### Risks

1. **Lost passes during migration.** A gate that moves from counts to sequence equality serves fewer windows
   unless every window it serves today is listed. The owner counts a lost pass, and a clean pass that becomes
   flagged, as top priority. Guard: the old and new gate run side by side for one pull request; a difference
   blocks the step.
2. **An effect that bypasses the log.** Platform writes (page client, XMLport import, FlowField rows, record
   links), native providers, background sessions and the .NET sidecar do not all go through `Session::call` or the
   Record write path. Guard: the counter chain against `MemStore::change_counter`, the `Opaque` entry, and the
   differential mode of step 1. A path with no counter to chain to stays a risk.
3. **Lists come back as "cannot matter" entries.** The shared table of unobservable entry classes is the one place
   where enumeration can return. Guard: one table, one pin per row, no per-gate additions; a review HIGH otherwise.
4. **Cost on the hot path.** Windows stay open across whole test bodies of Microsoft's suites. The entry cap that
   bounds memory turns a long test's window into unknown, which can itself lose a pass. Step 1 sets the cap from a
   measurement (section 3).
5. **Overlap with the value marks ADR** drafted in parallel. Both touch `RecordState` users and the xRec files.
   Order the two migrations; do not run them on the same files at once.

### Alternatives

- **Keep the per-feature logs and rely on recurring finding 38.** No build cost. The study shows the finding
  repeats: 66 of 93 in later rounds, written rule in place.
- **Static reach analysis** (what code can run, from the IR, as `effects.rs` and the reverted `exec/reach.rs`
  do). Answers before the run and costs nothing at run time. It must be conservative for interface calls, events,
  RecordRef and .NET, so it refuses much, and its builtin lists are the enumeration again (9925 rounds 5 to 7).
- **State comparison everywhere** (stamp before, compare after, as `stop_left.rs`). Complete by construction for
  "what changed". It cannot answer order, or "it ran and changed nothing" (a commit of nothing, a trigger that
  only reads), which the transaction and xRec cells need. A stamp per window costs more than a log entry.
- **A full trace of every call and statement** (as `capture.rs` or the impact trace). Complete, but it holds
  depth and frames, the fixture facts the study counts 82 findings against, and it is too costly for every run.
- **Record writes inside `al-data`.** One real single point for writes, with no cross-check needed. It changes
  the `Store` seam (ADR-003, ADR-035) for a gain the counter chain already gives.

### Size (estimate)

Derived from the steps, not measured:

- Step 1: 4 to 5 agent days. New code about 600 to 900 lines with tests.
- Steps 2 to 6: 2 to 3 agent days each with review, 10 to 15 days together.
- Step 7: 1 day.
- Total: 15 to 21 agent days. With steps 2 to 6 in parallel: 2 to 3 calendar weeks.
- This is above the study's "1 to 2 weeks". The study's figure fits step 1 and the first two migrations.
- Lines removed: not estimated. The 13 files of groups B and C hold 5 419 lines; how many go is known after
  step 2.

What would change the estimate: a dispatch point found incomplete in step 1 (adds days there); more than a few
windows served today without a cell (each adds a probe); doing group D as well (roughly doubles the migration).

## Conformance

- Step 1's Rust tests: one per dispatch point, one for the counter chain, one for an unknown window.
- The differential mode of step 1, run over the corpus in CI's nightly run.
- `--baseline-diff` on BC 27, 28 and 29 and the flag ratchet, per step.
- `perf_vm.rs` and `perf_budget.rs`, unchanged caps.
- From step 7: the test on the `counter` class of `session_fields.rs`.
