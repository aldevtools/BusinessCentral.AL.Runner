#!/usr/bin/env python3
"""The pending-removal count of a corpus bump and how it moved (ADR-081 decision 3, owner 2026-12-13).

Usage: tools/pending_removal.py [REPO]     (default: the repository of this script; run before the bump commit)

`metrics/awaiting-pending.txt` also lists, besides the serving-pending ids and the pin line, the landed assumptions whose
removal the bump tool cannot apply (one row per entry and area: `<id> <area> <corpus pin> <issue or ->`, `#` lines are
comments; a row is a line of four words). The bump has rewritten it in
the working tree; HEAD is main before the bump. Prints:

  pending removal: N entries (+D at this bump, H on main; the last bump +P)
  ASK THE OWNER before landing: ...        only when the count grew at this bump and at the bump before it

A bump is a commit that moves the `corpus` pin. The last bump is the newest one in the first-parent history of HEAD
(a train merge counts as the merge, not as its branch's commits); its growth is the count of the list at that commit
minus the count at its first parent. Exit 3 when it prints the ask line, 0 when not; any other exit is an error.
"""
import os
import subprocess
import sys

LIST = "metrics/awaiting-pending.txt"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def count(text):
    """The number of entries (distinct ids) of the list `text`."""
    rows = (l.split() for l in text.splitlines() if not l.lstrip().startswith("#"))
    return len({r[0] for r in rows if len(r) == 4})


def git(repo, *args):
    """The stdout of a git call; the script stops when git fails (a failed history read is no empty list)."""
    r = subprocess.run(["git", "-C", repo, *args], capture_output=True, text=True)
    if r.returncode != 0:
        sys.exit(f"pending_removal: `git {' '.join(args)}` failed: {r.stderr.strip()}")
    return r.stdout


def show(repo, rev):
    """The list at commit `rev`: empty when the commit has no such file, or when `rev` is None (no parent)."""
    if rev is None:
        return ""
    tree = git(repo, "ls-tree", "--name-only", rev, LIST)
    return git(repo, "show", f"{rev}:{LIST}") if tree.strip() else ""


def parent(repo, commit):
    """The first parent of `commit`, or None for a root commit."""
    parents = git(repo, "rev-list", "--parents", "-n", "1", commit).split()[1:]
    return parents[0] if parents else None


def last_bump(repo):
    """The newest commit on the first-parent history of HEAD (main) that moved the `corpus` pin, or None. A train merge
    is that commit, not the commits of the bump branch it brought in: what landed is the merge against main before it."""
    if git(repo, "rev-parse", "--is-shallow-repository").strip() == "true":
        sys.exit("pending_removal: the checkout is shallow, so the last bump cannot be read; fetch the full history "
                 "(git fetch --unshallow)")
    return git(repo, "log", "-1", "--first-parent", "--format=%H", "HEAD", "--", "corpus").strip() or None


def summary(repo=ROOT):
    """(lines, ask): the report lines and whether the owner is to be asked before this bump lands."""
    with open(os.path.join(repo, LIST), encoding="utf-8") as f:
        new = count(f.read())
    head = count(show(repo, "HEAD"))
    bump = last_bump(repo)
    grew_before = (count(show(repo, bump)) - count(show(repo, parent(repo, bump)))) if bump else 0
    grew_now = new - head
    lines = [f"pending removal: {new} entries ({grew_now:+d} at this bump, {head} on main; the last bump "
             f"{grew_before:+d})"]
    ask = grew_now > 0 and grew_before > 0
    if ask:
        lines.append(f"ASK THE OWNER before landing: the pending-removal count grew at this bump ({head} -> {new}) and "
                     f"at the one before (+{grew_before}); ADR-081 decision 3 (owner, 2026-12-13)")
    return lines, ask


if __name__ == "__main__":
    out, asked = summary(sys.argv[1] if len(sys.argv) > 1 else ROOT)
    print("\n".join(out))
    sys.exit(3 if asked else 0)
