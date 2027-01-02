# ADR-081: Daily corpus bumps that block only on wrong values and lost true passes

- Status: Accepted (owner, 2026-11-30; amendment 2 on 2026-12-19)
- Date: 2026-11-30

## Context

`CLAUDE.md` hard rule 3 said: "When a corpus bump pins the probe, delete the assumption and cite the pin. If the
probe disagrees, fix the code." The check behind it, `al-test-cli --awaiting-assumptions` (`awaiting.rs`, run by
`tests/suite/awaiting_assumptions.rs` and `tools/corpus_bump.sh`), failed a bump for every awaited assumption whose
pin landed, with one of three messages:

1. "the pin landed: remove the assumption" (every awaited test passes);
2. "the pin contradicts the assumption: fix the code" (an awaited test ends with another value than real BC);
3. "the runtime does not run N of its tests" (refusals).

The third made one bump (pull request 9764) wait for about 66 serving changes and weeks of work. A refusal is not a
wrong value, and the awaited tests are new corpus cases: the oracle did not have them before the bump.

The owner decided on 2026-11-30 (`owner-review.md`, 09:10 entry):

> YES to daily small bumps that block only on wrong values. Tests that do not run yet go to not-passing with one
> issue per area; assumptions whose pinned tests pass are removed by the bump tool. CONSTRAINT (owner's words,
> condensed): at a bump, results may move only between failed and not run. A TRUE pass must never become not run or
> failed, even if the pass involved something wrong: outside it looks like we turned off something truly green (what
> happened to WALDO). FALSE passes (a pass the pin shows is wrong) may be shut down immediately.

## Decision

1. **What blocks a bump.** Only two things:
   - (a) a pinned test that ends with another value than real BC's (BLOCK, "the pin contradicts the assumption:
     fix the code"; a must-not-compile case with other codes is the same). A failure flagged
     `ran-after-refused-step` (ADR-083) is not one: it is listed per area like a test not run, naming the step;
   - (b) a case that passed before the bump and is failed or not run after it, unless it is a false pass (below).
     Results move only between failed and not run. Three checks enforce it:
     - `--baseline-diff --pass-loss-before FILE --pass-loss-awaiting AWAITING` exits 1 when its table counts a
       blocking loss (also under `--no-ratchet`): a true pass (one that ran through no assumption), or a "pass the pin
       does not show wrong" (a flagged pass none of whose assumptions has a BLOCK verdict in AWAITING, the output of
       the bump's own `--awaiting-assumptions` run, made before the code fix that removes the verdict). Without
       `--pass-loss-awaiting` every lost flagged pass blocks.
     - `--list-changes REV --pass-loss-before FILE --pass-loss-awaiting AWAITING` exits 5 when a pull request adds a
       not-passing line for such a pass (the line hides the loss from the regressions).
     - PR CI: `--list-changes` exits 6 when the pull request moves the corpus pin (`corpus_commit` in
       `oracle/oracle.toml` or the `corpus` gitlink) and adds a line for any case the base oracle had. The step fails.
     The bump bot and `tools/corpus_bump.sh` run the first two (the script lists a nonzero exit as a to-do; the bot
     commits nothing); PR CI is the merge gate.

   A false pass (a flagged pass that ran through an assumption the new pin shows is wrong, so the assumption has a
   BLOCK verdict in the same bump's awaiting run) may be refused. The pass-loss table lists it with its assumptions.
   Its not-passing line never lands in the bump pull request (exit 6): it lands in a pull request of its own, which
   does not move the pin, as an accepted regression (ADR-065: a warning in CI and the owner's OK in review).

2. **Awaited tests that do not run yet (PENDING-SERVE).** They are new corpus cases: `--list-new-cases` puts them on
   the normal not-passing lists (allowed for cases the oracle did not have before, never for cases it had). The
   assumption stays, so its flagged passes stay passes. The check lists them per area (the corpus area folder of the
   test codeunit) for one runner issue per area. The ids of these "landed, serving pending" entries are kept in
   `metrics/awaiting-pending.txt`, whose first line names the corpus pin. The list is a ratchet: only
   `--update-awaiting-pending` at a new pin adds an id (a bump); at the same pin it can only delete one. PR CI keeps
   that against the base branch: `--list-changes` exits 3 when the file gains an id at the pin of the base file. The area
   issue serves the pinned shapes and deletes the entry and its line. The bump tool opens and updates the area
   issues (`tools/corpus_bump_area_issues.py --pin SHA`): one open issue per area, found by its stable title
   "Serve the awaited corpus tests of area <area> (ADR-081)"; its body is replaced by the area's current list at each
   bump. It runs only for a bump that committed: the bot workflow runs it after it opens the bump pull request,
   `tools/corpus_bump.sh` prints the command for after the commit. `--dry-run` prints the titles and bodies and calls
   nothing. It never closes an issue: an aborted awaiting run, a BLOCK verdict and a bump pull request closed unmerged
   all leave no `pending-serve` line, and none of them means the work is done. An area issue is closed by
   `--close-served REGISTRY` only when every assumption id named in its body is absent from the assumption registry of
   main (`al-test-cli --list-assumptions` of main's build; a registry without an id line closes nothing). The bot
   workflow runs it on its main checkout before the bump, so an issue closes at the first bump run after the removal
   merged. A bump pull request that is closed unmerged leaves its issue bodies at its pin until the next bump rewrites
   them.

3. **All awaited tests pass (REMOVE).** The bump tool removes the entry by itself (`--apply-removals` (it needs every configured BC version, and it judges only an entry whose awaited tests the run all ran: amendment 1, point 3),
   `awaiting_remove.rs` `plan`) only when every one of these holds:
   - the entry sets `awaited_cover_gates: true`: the reviewed statement that its awaited cases measure every shape
     the code paths that mark it run. A gate may admit shapes the pin does not measure (recurring finding 24); only
     a person can say it does not, so the flag is set by hand, with the entry, and checked in its review;
   - every line outside the entry file that names its registry variant is a one-line mark statement
     (`assume(...Assumption::<Variant>);`) that is not the only statement of its block and whose deletion leaves no
     unused import;
   - every other line that names the entry id or its corpus pull request is a pending citation token of that pull
     request (rewritten as pinned), outside another entry file and the generated table of `docs/probes-needed.md`.

   The tool then deletes the entry file and the mark lines, writes the tokens as pinned and regenerates
   `docs/probes-needed.md` (`--assumptions-doc`); the bump commits these files. When one condition fails it removes
   nothing: the check prints the exact edits and each line it cannot rewrite (`cannot: path:line: reason`) and the
   entry goes to the pending-removal list (amendment 1); a person applies the edits.

4. **The pass-loss table.** `tools/corpus_bump.sh` writes the pass-rate report of the old pin before the pin moves
   and gives it to `--baseline-diff --pass-loss-before DIR`. Each version then prints the passes it lost, true and
   flagged apart. The true row count must be 0.

## Amendment 1 (owner, 2026-12-13): a removal the tool cannot apply waits in a list

Decision 3 said the bump fails until a person applies the edits of a removal the tool cannot do. That broke the owner
rule of 2026-11-30 that a bump blocks only on wrong values: a REMOVE changes no test result, so it cannot hide a lost
pass. The rule text, verbatim:

1. Only BLOCK fails the awaiting check. A REMOVE the tool cannot apply goes to a pending-removal list in the repo, with
   the entry id, area and pin.
2. One runner issue per area, linked from the list. An issue is closed only when all its entries are removed.
3. Every bump report shows the pending-removal count and the change since the last bump. If the count grows two bumps
   in a row, the owner is asked before the bump lands.
4. The ADR amendment is its own small pull request, with this rule text.

How it is built, by the same pattern as the serving-pending list:

- The rows of `metrics/awaiting-pending.txt` (`awaiting_pending_removal.rs`; the file holds the pin line, the serving
  ids of decision 2 and these rows, and is replaced by one rename, point 3): one row `<id> <area> <corpus pin> <issue>`
  per entry and area. The bump (`--awaiting-assumptions --update-awaiting-pending`) adds the lines of an entry whose
  removal the tool cannot apply, with the pin of that bump, and keeps the pin and issue of a line it has. It drops the
  lines of an entry that is gone or has another verdict. The check fails only on a listed id that is no manual removal
  any more (the pull request that removes an entry deletes its lines); it never fails on the verdict REMOVE itself.
  A removal the tool can apply (`awaited_cover_gates`) is still applied by `--apply-removals` and never listed; the
  same run without the flag is a dry run that names the flag and fails.
- The check prints one `pending-remove <area>: <cases> (assumption `<id>`)` line per area.
  `tools/corpus_bump_area_issues.py` opens or updates one issue per area from them, titled "Remove the landed
  assumptions of area <area> (ADR-081)", and with `--link LIST` writes the issue number into the list; the bot
  workflow commits that change to the bump branch. `--close-served` closes such an issue by the rule of decision 2: only
  when every assumption id of its body is gone from the registry of main.
- `tools/pending_removal.py` counts the entries (distinct ids) in the working tree against HEAD and reads the growth of
  the last bump from git: the newest commit of the first-parent history of HEAD that moved the `corpus` pin (a train merge is that
  commit, not the commits of the branch it brought in), its count minus its first parent's. A count that cannot be
  read (a shallow checkout, a failed git read) makes `tools/pending_removal_step.sh` exit 1 and the hand bump an
  unfinished one. `tools/corpus_bump.sh` and the bot's pull request body print "pending removal: N entries (+D at this bump,
  H on main; the last bump +P)". When D and P are both above 0 they print "ASK THE OWNER before landing" (a to-do of the
  hand bump, a "Left for a person" item of the bot). A bump that moves the corpus pin and leaves the list unchanged is
  visible to that lookup: its growth is 0, so it breaks the streak (`tools/tests/test_pending_removal.py`).

### Amendment 1, point 2 (owner, 2026-12-13): which failures block

Decision 1 blocks on an awaited test that ends otherwise than on real BC. Two cases showed that a test can fail or pass
there without contradicting the assumption. The check now reads them so:

- **BLOCK only when the failing test ran through the assumption.** `AwaitedCase.marks` holds the ids the run recorded
  for the test. A failing test blocks when its marks contain the id of the entry. A failing test whose marks lack the id
  failed for another reason (for example no Cronus rows in the corpus run, ADR-047): the verdict is PENDING-SERVE
  ("fails without running through the assumption"), listed per area like a test not run. A test the run recorded no
  marks for (`Runtime::recorded_assumptions_in` is `None`; an empty record is a known-empty set and does not block)
  counts as run through and blocks.
- **A reclassified test must not be a pass on main.** A test that moves from BLOCK to PENDING-SERVE fails or is not run
  at the new pin. When it passed on main it is a lost pass, and the lost-pass gate (decision 4) handles it as before.
- **A case real BC skipped on a version is not measured there.** The oracle `<skipped/>` (for example codeunit 97185 on
  BC 27.5, `oracle/27/junit.xml:18671`, corpus issue aldevtools/BusinessCentral.AL.Language.Tests#2221) is no oracle case
  on that version: it neither blocks nor counts there. On the versions where real BC ran the test it counts as before.
  The skip gives that version no pin, so a removal with such a case (`Verdict::Remove.unmeasured`) is never automatic:
  it waits in the pending-removal list, and a person removes the mark once the shape is measured on that version.
- **The removal list gains lines only at a bump.** At the pin the lists were last written at
  (`metrics/awaiting-pending.txt`), `--update-awaiting-pending` may delete lines and link issues, not add (as with the
  serving list), so the growth shows in the history of the pin.

## Amendment 2 (owner, 2026-12-19): a bump only moves the pin

Why: bump 10747 grew to 464 corpus merges because runtime rules were written inside the bump, and each review round
found new problems in those rules. Some of the new rules refused code that main runs, and partner suites lost passing
tests. Nothing measured the partner suites during a bump. Where this amendment and the text above differ, this
amendment is in force.

1. **No runtime behavior in a bump.** A bump pull request holds the pin, the oracle, the tables and golden files that
   are generated from the corpus, the not-passing lists, citations and the removal of assumptions whose tests all
   pass. New behavior and new refusals go in pull requests of their own, before or after the bump.
2. **What blocks a bump: a test that passes on main and does not pass after it.** This holds for the corpus and for the
   partner and Microsoft suites of the edge gate (SCM, ERM-Purchase, cold-deps, NP Retail, Gardens), with main as the
   baseline. "Does not pass" includes failed and not run. A suite we cannot run ourselves does not block.
3. **A wrong value that main already gives does not block.** This replaces decision 1 (a) and point 1 of amendment 1
   for that case. The new corpus case goes on the not-passing list, main keeps its answer, the assumption stays and its
   passes stay flagged. The case gets an issue with the label `wrong-result`, and these issues go before new features.

   *How the check does it (built):* the awaiting check records the assumption as `<id> contradicted <issue>` in
   `metrics/awaiting-pending.txt` and fails on one without a row, an issue number or a not-passing line for each wrong
   case. Each wrong case has its own row, `<id> contradicted-case <major> <suite or -> <codeunit> <test>`, written by the
   tool only at a new pin. For every added case a `pull_request` run of CI builds the base commit, runs its check, with the Microsoft apps, on the
   tree of the pull request, and fails on a case that it does not end wrongly (the case is compared, not the value), or when that build or run breaks. So a
   case row, with its `<id> contradicted <issue>` row and no other kind of row, may also come in by hand at the same pin (2027-01-02); the job summary shows how
   many did. Awaited tests of the entry that do not run are listed as serving pending beside the rows. A case
   that passed and that real BC skips or fails in the new oracle blocks the bump; one the corpus deleted is listed as
   information (ADR-065 section 3). PR CI (`tools/contradicted_assumptions.py`) needs the issue open, labelled and naming the passes that rest on
   the id, and shows a warning with that count in the job summary. Every lost flagged pass blocks
   (`--pass-loss-awaiting` is gone). This builds the first two points of "Still to build".
4. **A false pass is not shut off in a bump.** It is fixed by serving the measured behavior, in its own pull request.
5. **When a bump is blocked,** the fix lands first as its own pull request, and the bump is made again on the new main.
   The bump never waits for a feature, only for the repair of a test that would be lost.
6. **The corpus may be ahead of the runner.** A corpus pull request merges when real Business Central passes it and its
   review is done. It does not wait for the runner. New cases the runner does not pass are tracked by the lists
   (`metrics/<major>/not-passing*.txt`, `metrics/awaiting-pending.txt`) and by one issue per area.
7. **Existing corpus cases are the exception.** A corpus pull request that changes the expected result of an existing
   case adds a new case and keeps the old one when the old one is still true on real Business Central. When the old
   one is wrong, the runner is fixed first if it passes the old case today.
   The same holds for setup code in the corpus's shared apps (install, login and company-open code of the helper apps):
   it runs before every test of the suite, so one statement the runner refuses there stops them all. Example: corpus
   pull request 2092 added a login subscriber bound by id, and main (`ea26b3cf35`) ran none of 26 install-session
   tests of corpus master on BC 29.2 (2026-12-19). The runner serves such a shape before the pin moves past it.
8. **The bump bot runs every day a green corpus master run exists.** An unmerged bump is replaced by the next one, not
   extended with runtime
   changes. A person may fix citations and generated files on its branch.
9. **No new blocker in shared setup code as a side effect.** Shared setup code is everything that runs before or around
   every test: install and upgrade code, login and company-open subscribers, and the test runner's events. One refusal
   there can stop every test. This holds for every pull request, not only for a bump:
   - "Not measured yet" and "measured but not implemented yet" are no reasons to refuse there. For a
     shape that main runs today, the runner keeps main's answer, and the gap gets a probe and an issue. A shape that
     main does not run follows hard rule 3 of `CLAUDE.md` as everywhere else.
   - The only reason is a false pass that the refusal stops. The pull request names that false pass, lists the passes
     it costs on the suites of point 2, and the owner accepts it before it merges.
   - A bump never adds one (point 1). Its report names every reason that newly stops tests, with the number of tests
     per reason, so a blocker cannot go unnoticed.

Still to build; until then a person checks these by hand before a bump lands:

- The awaiting check lists a wrong value that main already gives. It fails today.
- Every lost flagged pass blocks. `pass_loss.rs`, `tools/corpus_bump.sh` and `tools/corpus_bump_bot.sh` still let one go
  when the awaiting check blocks its assumption.
- A daily run of main against the newest corpus master, with the newly refused and failed cases that pass at the pin. It
  shows a case of point 7 the day it merges, not at the next bump.
- The bump runs the suites of point 2 against main and prints the new reasons of point 9.
- The bot replaces its open, unmerged bump. Today it opens no new bump while one is open.

## What it replaces in CLAUDE.md

Hard rule 3, bullet "When a corpus bump pins the probe, delete the assumption and cite the pin. If the probe
disagrees, fix the code. The probe always wins." The new text:

> When a corpus bump pins the probe (ADR-081): when every pinned test passes, delete the assumption and cite the pin.
> Tests that do not pass yet go on the not-passing lists with an issue, and the assumption stays. A bump holds no
> runtime behavior, and no test that passes on main may fail or stop running. The probe always wins: fix a wrong
> value in its own pull request.

The owner changes `CLAUDE.md` himself; the pull request that implements this ADR leaves it as it is.

### Amendment 1, point 3 (review of PR 10785, rounds 4 to 6): evidence, a complete run, and one file

Five review rounds each found one more way a run could drop or change a list row without having run the tests of its
entry (`--explain`, then a dependency fetch, then a cache build). Two causes, two rules:

- **Evidence, not flags.** A run drops or changes the id or rows of an entry in `metrics/awaiting-pending.txt`, and
  applies or lists a removal, only when it ran every oracle case of the entry's awaited codeunits and tests on every
  configured BC version and has their results (`awaiting::ran_every_oracle_case`, the run's own results, not a list of
  flags). The id and rows of an entry that is in the registry and that the run did not judge stay as they are, with
  their pin and issue link; an id that no entry of the registry has any more is stale and goes. A wrong value the run
  finds still fails the check. The writing flags still refuse a run of a subset of the configured versions.
  Only tests that ran are evidence for a serving-pending id too: a partial run lists no id and prints no
  `pending-serve` line.
- **A complete run publishes a new pin.** A new pin closes the window in which a bump adds ids and rows. A run with a
  landed entry that has an oracle case it did not run (`awaiting_pending::Run::unsettled`) publishes no new pin and
  changes nothing; the complete retry adds the rows.
- **One write order for the combined command (round 9).** The command plans every automatic removal in memory first
  (`awaiting_remove::Staged`), then writes: the list (one rename; it refuses before any file changes), the rewritten
  files, the entry files last. The registry is in the binary, so the retry makes the same plan: a finished rewrite is
  unchanged, a deleted entry file is already gone. A failure at any write point leaves a state the complete retry
  with the same binary finishes (`a_failed_write_at_any_step_of_the_combined_command_is_finished_by_the_retry`).
- **One file, one rename.** The serving ids, the pending-removal rows and the pin they share are one file,
  `metrics/awaiting-pending.txt`: the pin line, then the ids, then the rows (a line of one word is an id, a line of
  four words a row, `#` lines are comments). `--update-awaiting-pending` replaces it by one rename of a temporary
  file, so no partial state exists. The file `metrics/awaiting-pending-removal.txt` of the first version of this
  amendment is gone; it never reached main.

## Consequences

- Bumps can land daily. The serving work moves to area issues instead of blocking the pin.
- More assumptions stay alive after their pin lands. `metrics/awaiting-pending.txt` counts them and only a bump can
  raise the count. its rows count the landed ones nobody has removed yet, and the owner
  is asked when it grows at two bumps in a row.
- A bump needs one extra run of the old pin (the pass-rate report) to tell true passes from flagged ones.

## Conformance

- `crates/al-test-cli/src/awaiting.rs` unit tests: the three verdicts, the per-area lists.
- `crates/al-test-cli/src/awaiting_pending.rs` unit tests: the ratchet over `metrics/awaiting-pending.txt`.
- `crates/al-test-cli/src/awaiting_remove.rs` unit tests: the automatic plan and each reason it falls back to a person.
- `crates/al-test-cli/tests/suite/corpus_bump_area_issues.rs`: the area issues, updated by title, opened, never closed by the pull request step, closed only when every id of the body is gone from the registry, dry run.
- `crates/al-test-cli/src/pass_loss.rs` unit tests: the table (true, not shown wrong, contradicted) and the blocking
  passes among added lines; `awaiting.rs` `a_failing_awaited_test_says_fix_the_code`: the BLOCK ids read back.
- `crates/al-test-cli/tests/corpus_harness.rs` `list_changes_refuses_a_lost_pass_line_when_the_pin_moves` (exit 6)
  and `list_changes_refuses_a_pending_id_added_at_the_same_pin` (exit 3); `tests/suite/ci_strict_order.rs`
  `a_lost_pass_line_in_a_pin_moving_pull_request_fails`: PR CI fails on exit 6.
- `crates/al-test-cli/tests/suite/awaiting_assumptions.rs`: the check over the real registry and injected entries;
  amendment 1: `a_removal_the_tool_cannot_do_alone_is_listed_and_does_not_fail`,
  `an_automatic_removal_is_applied_and_not_listed`; amendment 1, point 2:
  `a_test_real_bc_skipped_is_not_measured_on_that_version`; `awaiting.rs` unit tests
  `a_failure_that_never_ran_through_the_assumption_is_not_a_block`,
  `a_failure_the_run_decided_without_marks_is_pending_serving`,
  `a_run_that_compared_no_awaited_test_keeps_the_linked_rows`, `a_failed_list_write_leaves_the_old_list_whole`,
  `an_automatic_removal_with_a_skipped_version_is_left_to_a_person` and
  `a_case_real_bc_skipped_is_not_measured_on_that_version`.
- `crates/al-test-cli/src/awaiting_pending.rs` and `awaiting_pending_removal.rs` unit tests: the file and its rows; `tools/tests/test_pending_removal.py`: the
  count and the two-bumps rule; `tests/suite/corpus_bump_area_issues.rs`: the removal issues, the links, the close.
