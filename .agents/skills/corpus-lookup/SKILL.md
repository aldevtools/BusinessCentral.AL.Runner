---
name: corpus-lookup
description: Use when you need the corpus test that pins a behavior, a refusal text or an error text, with file:line and whether the case is on a not-passing list. Run it before you write or change runtime behavior.
---
# Find the corpus case that pins a behavior

```
tools/corpus-find.sh "Evaluate"                    # AL keyword or method, at most 20 hits
tools/corpus-find.sh "has not been instantiated" --bc 28   # an error or refusal text, not-passing lists of BC 28
tools/corpus-find.sh "SetRange.*Option" --regex --max 10
tools/corpus-find.sh "Foreach_Failures" --cites    # also where runtime code or docs cite the file
```

Each hit: `file:line | codeunit ID test | status` and the matching line. Status is `NOT PASSING in <list>` when the
test is on `metrics/<major>/not-passing*.txt`; a test that is not listed is not proof that it passes. Then read only
the test procedure: `sed -n 'A,Bp' corpus/tests/<file>`.

The corpus is the submodule `corpus/`; a worktree without it uses the main checkout's (or `--corpus DIR`,
`AL_CORPUS_DIR`). Without it: `git submodule update --init corpus`. Every runtime behavior cites a corpus
`file:line` in a code comment (`CLAUDE.md`, hard rule 3); no hit means no pin: write a probe, do not guess. Never edit the corpus
or the not-passing lists to make a run green.
