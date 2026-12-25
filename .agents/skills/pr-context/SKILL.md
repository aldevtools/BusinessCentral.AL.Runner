---
name: pr-context
description: Use when you start work on, review or fix a pull request. One command gives its state, checks, review verdicts, changed files with their code owner from docs/codemap.md and docs/codemap/, and the digest of failed CI jobs.
---
# Pull request context

```
tools/pr-context.sh 10642                 # run it inside a checkout, so the code map is found
tools/pr-context.sh 1528 --corpus         # the corpus repository
tools/pr-context.sh 10642 --files 80      # more than the first 40 changed files
```

The pack holds: `tools/pr-state.py` (head, mergeable, review decision, labels, check counts, failing checks, the last
verdict lines and comments), the changed files with `+added -deleted` and the codemap owner line of each, and
`tools/ci-digest.py` when a check failed. Parts alone: `tools/pr-state.py N [--ci] [--json]` (`--ci` exit code: 0 all
passed, 1 a check failed, 3 running), `tools/codemap-owner.py PATH --header`.

Then read only the owner modules' `//!` headers and the changed ranges (skill `code-owner-lookup`), not whole files and
not the whole diff. Saves: separate `gh pr view`, `gh pr checks`, comment threads and a raw CI log.
