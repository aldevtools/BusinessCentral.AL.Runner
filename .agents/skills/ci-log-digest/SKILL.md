---
name: ci-log-digest
description: Use when a CI check, run or job is red and you need to know why. Prints the deciding lines (errors, failing tests, HTTP status, timeout, cancelled) and a guess of the class (infra, test failure, conflict) instead of the raw log.
---
# CI log digest

Never open a raw CI log (often 5 MB, 30,000 lines) and never pipe `gh run view --log` into your context.

```
tools/ci-digest.py 10642              # a pull request: one digest per failed check
tools/ci-digest.py 48532417292        # a run id (7+ digits), else tried as a job id
tools/ci-digest.py --job 149072106266
tools/ci-digest.py --file saved.log   # or - for stdin
# other repository: --repo OWNER/NAME, or --corpus for aldevtools/BusinessCentral.AL.Language.Tests
```

Output per failed job: header, `class (guess): infra | test failure | conflict | unknown`, failing test names, at
most 60 lines (`--max-lines`), and a raw-versus-digest size line. The class is a guess from patterns: read the lines
before you rerun or fix. `infra` (HTTP 5xx, runner shutdown, missing package) is usually a rerun; `test failure`
needs a fix; `conflict` means merge the base branch (or renumber an object id).

Needs Python 3 and a logged-in `gh`. Details: the header of `tools/ci-digest.py`. Test: `python3 tools/tests/test_ci_digest.py`.
