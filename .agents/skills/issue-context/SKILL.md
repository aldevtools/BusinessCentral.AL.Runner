---
name: issue-context
description: Use when you pick up or look into an issue. One card with state, labels, body start, linked pull requests with their state, the history of "Combined into #N" and the newest comments.
---
# Issue context

```
tools/issue-card.py 10626                 # about 25 to 60 lines
tools/issue-card.py 10626 10636           # several
tools/issue-card.py 10626 --comments 5 --body-lines 60
tools/issue-card.py 1500 --corpus         # the corpus repository
```

The card shows: state and close reason, labels, linked pull requests (the ones that close it and the ones that
cross-reference it, with open, merged or closed), every "Combined into/from #N", "Duplicate of #N" or
"Superseded by #N" from the body and comments, issues that mention it, the first body lines and the newest comments.
A closed issue with `combine: combined into #N` is answered in #N: run the card on #N.

Needs a logged-in `gh`. Saves: several `gh issue view` and timeline reads and long comment threads.
