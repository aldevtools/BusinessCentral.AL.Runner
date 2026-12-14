# ADR-081: Daily corpus bumps that block only on wrong values and lost true passes

- Status: Accepted (owner, 2026-11-30)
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

3. **All awaited tests pass (REMOVE).** The bump tool removes the entry by itself (`--apply-removals`,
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
   nothing: the check prints the exact edits and each line it cannot rewrite (`cannot: path:line: reason`), and the
   bump fails until a person applies them.

4. **The pass-loss table.** `tools/corpus_bump.sh` writes the pass-rate report of the old pin before the pin moves
   and gives it to `--baseline-diff --pass-loss-before DIR`. Each version then prints the passes it lost, true and
   flagged apart. The true row count must be 0.

## What it replaces in CLAUDE.md

Hard rule 3, bullet "When a corpus bump pins the probe, delete the assumption and cite the pin. If the probe
disagrees, fix the code. The probe always wins." The new text:

> When a corpus bump pins the probe (ADR-081): a wrong value blocks the bump (fix the code); tests that do not run
> yet go on the not-passing lists and stay with the assumption until their area issue serves them; when every pinned
> test passes, apply the edits the check prints (delete the assumption, cite the pin). A true pass never becomes
> failed or not run. The probe always wins.

The owner changes `CLAUDE.md` himself; the pull request that implements this ADR leaves it as it is.

## Consequences

- Bumps can land daily. The serving work moves to area issues instead of blocking the pin.
- More assumptions stay alive after their pin lands. `metrics/awaiting-pending.txt` counts them and only a bump can
  raise the count.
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
- `crates/al-test-cli/tests/suite/awaiting_assumptions.rs`: the check over the real registry and injected entries.
