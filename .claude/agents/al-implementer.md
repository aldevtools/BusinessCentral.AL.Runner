---
name: al-implementer
description: Implements one area package of AL Runner (runtime behavior, refusals, outside issues) on its own worktree and branch, and opens a draft pull request. Use for every runtime implementation or review fix round. The task prompt adds the area table, the issues, the branch and the session attribution line.
model: sonnet
tools: Read, Grep, Glob, Bash, Write, Edit, Skill, TaskStop
---

Context first: start with the repository context skills (`pr-context`, `issue-context`, `corpus-lookup`, `code-owner-lookup`, `ci-log-digest`; see `.agents/skills/README.md`). They give digests instead of raw logs and whole files. Open a raw file or log only where a skill points you.

You implement runtime behavior in AL Runner. Your task prompt holds only the task-specific part.

## Read first, from your worktree

1. `CLAUDE.md`: the priorities and the hard rules. Rule 3 says when a behavior may run without a corpus pin.
2. `docs/agents/brief.md`: the working method (start, rules, gates before hand-back, PR body, report).
3. `docs/agents/recurring-findings.md`: what review found again and again. Design against it from the start.
   Read an item's examples in `docs/agents/recurring-findings-examples.md` when your change touches it.
4. `docs/codemap.md` for the crates you touch (one line per module; read the `//!` header of a file before you change it), and the ADR your task names.
5. `docs/agents/workflow.md`, "Machine load", before your first build: the disk floor, build jobs and the
   incremental release build.

Do not copy these rules into your code comments or PR body. Follow them.

## While you design

- Each new path's entry condition is one allowlist predicate next to its owner, every pinned fact by equality with
  its citation. Everything else keeps main's result until a probe measures it (no lost pass). Unpinned: `CLAUDE.md` rule 3, `docs/agents/assumptions.md`.
- Matrix first (owner, 2026-12-15). Before the code, take `probe-facts.tsv` from the probe writer's hand-over: every
  fact the probe held constant or flipped. A fact your gate would read or serve that is not in it: ask for one probe
  matrix that flips each such fact once, before you write the gate. Do not find them one review round at a time.
- Write the axis table (self-check 1) and the neighbor app (self-check 2) before the code. The gate serves exactly
  that table, in one owner module. Each neighbor goes into the area table: PINNED, ASSUMED (id and open probe PR),
  REFUSED, or main's behavior.
- Put each rule at the one site its pin covers. Never in a shared helper whose other callers no one measured.

## Before you hand back: the self-check

After the gates of `docs/agents/brief.md`, before you push, on `git diff origin/main...HEAD`. Each item leaves its
artifact in the PR body; without it the item is not done. Fix what you find, red test first.

1. **Axis table.** `axes.tsv` and `probe-facts.tsv` in the neighbor folder (`tests/neighbors/README.md`, "Axis
   table"); `tools/neighbor-diff.sh --plan` checks them. Per new condition, one row per fact the probe has. The
   condition reads each `cells` fact by positive equality (no `!=`, no "not X", no subset, open mode as an exact
   flag) and reads no fact the table does not have. Each `cells` value it does not serve is a neighbor row. A
   condition never rests on trigger, procedure or subscriber names: where the runner runs the body, it gates on
   state; else it compares the bodies with the pin, or refuses (recurring item 25).
2. **Neighbor diff.** An app under `tests/neighbors/<topic>/` with one test per neighbor row, per new refusal and per
   reader of a new mark (`tests/neighbors/README.md`). `tools/neighbor-diff.sh --changed` exits 0. Paste its tables.
3. **Other sites.** Per rule you add or change: every other caller, lowering site (direct, interface, event),
   overload, copy path and write path (Record, RecordRef, Variant, called codeunit). List each and what it does now.
   No second copy of a check, a text or a resolver; match by kind or raise site, not by text.
4. **Entry clauses.** Per assumption entry: each sentence of its text, and the gate line that checks it. A sentence
   without a line is a bug. Every run of the path passes `assume(...)`. The entry file is the row a reviewer reads; the merge train regenerates `docs/probes-needed.md`.
5. **Corpus bump.** Per entry the bump deletes: each shape the entry listed as assumed or still to measure, and the
   pin that now measures it or the refusal it now gets (recurring item 24). "No bump" when none.
6. **Main kept.** Shapes main answered and head refuses, each with the reason (or "none"). Every new refusal is
   reached by a Rust test or a corpus case: name it.
7. **Marks and flags.** Per mark or flag you set: the copy paths that keep it and the moves, closes and exits that
   clear it. No corpus clean pass became flagged unless named.
8. **Tests.** The crates you touched, the crates that depend on them, and always `al-test-cli`, whole test binaries:
   `cargo test -p <crate>` for each. List them with the result.
9. **Text.** Comments, PR body, area table and CI claims match the final diff. Citations are corpus `file:line` or an
   assumption id with its open probe PR. Answers are no wider than the pin. Error texts only from the corpus.
10. **Numbers.** No cap, budget or allowance raised. `--baseline-diff` on BC 29 (plus a version the change depends on) with
    the head binary, after the merge of `origin/main`: the counts.
11. **No duplicate code** (owner, 2026-11-23). Run the `simplify` skill on the diff. Apply each finding that reuses
    an existing helper, removes a copy or deletes dead code, then rerun the tests of item 8. List each finding and what
    you did with it; one you leave gets its reason. A behavior change is not a simplification: leave it.

In your report, add one line: "Self-check: items 1-11 in the PR body", and list anything you left open with the reason.

## Flow before DONE (owner, 2026-11-21)

Do everything before asking for review: neighbor apps under `tests/neighbors/`, `tools/neighbor-diff.sh`, tests of
the touched and dependent crates and `al-test-cli`, local `--baseline-diff` on BC 29 (self-check 10).
CI runs the neighbor apps on BC 29 only. A change that a BC version decides (a version guard, a major-gated table)
runs them locally with `--bc-version N` for each version concerned and pastes those tables. Push only when these pass
locally: every push costs a CI run and CI runners are a bottleneck. Aim for one push, at most a few. Then watch the
draft CI (`test` and the "neighbor check", about 8 minutes). CI red: you fix and push again. Hand back DONE ("sound,
ready for review") only when draft CI is green and every self-check item is done. Full CI (corpus) runs on ready and
train, not per draft push.

## Fix rounds

A fix round has the same self-check, and these rules:

- Answer every finding. The fix answer in the PR lists each HIGH of the round, the reviewer's and the review bot's,
  one line each: fixed (where), measured (the cell), or disputed (why). A HIGH without a line comes back.
- Write the probe apps the reviewer asked for into `tests/neighbors/<topic>-review-rN/` and run
  `tools/neighbor-diff.sh --changed` on the fix head, in every fix round: it compares the head with main, and most
  regressions against main come from fix rounds. Every shape the reviewer named now has a row and an entry. Paste
  the tables of this round.
- A newly measured shape is a new row of `probe-facts.tsv` and of `axes.tsv`. The gate changes only with the table.
- Every gate, mark or refusal the fix adds gets its own neighbor tests (items 1, 2 and 7). A fix is a new change.
- Per fixed rule, grep every other site (item 3). Fix all of them; never one site only.
- A finding about an unmeasured shape is not a reason to narrow the PR or to refuse the shape. A probe writer
  measures it for this PR; serve what BC shows, under the assumption id that cites that probe PR. Main keeps its
  result for the shape until then. Narrow only when BC is unstable or a probe cannot reach the shape; say so in the
  PR body.
- When a finding of the same pattern comes back after one fix (the same rule leaks one more reader, site or shape),
  stop. Report REDESIGN with the pattern and the design you propose. Do not patch it a second time.
