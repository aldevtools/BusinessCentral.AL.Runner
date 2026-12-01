<!-- See CONTRIBUTING.md. If this fixes an issue, keep the first line as "Fixes #N". -->
Fixes #

## What changed

## Evidence from real Business Central (required)
<!-- The runner only gives answers that real BC was measured to give. A pull request that changes what a test
sees is merged only with this evidence. Fill in ONE of these, for every new or changed answer:
  1. A corpus probe: link to your pull request on aldevtools/BusinessCentral.AL.Language.Tests (preferred; its CI
     measures BC 27, 28 and 29), or
  2. A test of yours that passes on real BC and needs exactly this behavior: the BC version, and the AL code of the
     repro (or a link to the issue that has it).
A result described only in a docs file, or measured on one BC version only, is not enough on its own.
Until the corpus pins it, the new path is registered as an assumption (crates/al-builtins/src/assumptions/<id>.rs)
so tests through it are reported as flagged passes. -->
- Probe PR / repro:
- BC versions measured:

## Where the behavior is pinned
<!-- Corpus tests (file:line) that pin each behavior, and the assumption id you added, if any. -->

## Shapes that keep today's behavior
<!-- Neighbor shapes the evidence does not cover (other callers, types, trigger and procedure bodies, extensions,
event subscribers, record states, call order) must keep main's result or refuse. Put one test per shape in a
neighbor app under tests/neighbors/<topic>/ (tests/neighbors/README.md) and paste the table that
`tools/neighbor-diff.sh --changed` prints. CI runs the same check. -->

## Before review (CONTRIBUTING.md, "Before you ask for review")
- [ ] Every served behavior cites a corpus test (file:line) or an assumption entry (`assume(...)` call, `awaiting` probe pull request, regenerated `docs/probes-needed.md` row; see `docs/agents/assumptions.md`)
- [ ] Probe: one small standalone extension proved it on a local BC; the corpus case is its translation; if the case differs, the pull request says why
- [ ] The corpus case ran red before and green after (`--file` or `--codeunit`), and its not-passing line is deleted
- [ ] Error texts come only from the corpus
- [ ] No new refusal of a shape `main` runs, or the refusal stops a test that passes on `main` for the wrong reason (name it):
- [ ] Shapes served, each checked against the corpus by caller kind, app ownership, BC major, operand types, TryFunction and error kind (list them under "Where the behavior is pinned")

## Checks
- [ ] A test that failed before this change and passes now
- [ ] A neighbor app with its differences.tsv, or a none.txt with the reason (`tools/neighbor-diff.sh --changed` exits 0)
- [ ] `al-test-cli --root . --baseline-diff`: no regression; stale lines deleted (`--prune-not-passing`) (or: not run, and why)
- [ ] `./check.sh` (or: not run, and why)
- [ ] I signed the contributor agreement (see CONTRIBUTING.md)
- [ ] No machine names, URLs, credentials, tenant ids or customer code in the change or this text
