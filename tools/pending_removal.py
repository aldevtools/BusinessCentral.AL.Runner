#!/usr/bin/env python3
"""The pending-removal count of a corpus bump and how it moved (ADR-081 decision 3, owner 2026-12-13).

Usage: tools/pending_removal.py [REPO]     (default: the repository of this script; run before the bump commit)

`metrics/awaiting-pending-removal.txt` lists the landed assumptions whose removal the bump tool cannot apply (one line
per entry and area: `<id> <area> <corpus pin> <issue or ->`, `#` lines are comments). The bump has rewritten it in
the working tree; HEAD is main before the bump. Prints:

  pending removal: N entries (+D at this bump, H on main; the last bump +P)
  ASK THE OWNER before landing: ...        only when the count grew at this bump and at the bump before it

A bump is a commit that moves the `corpus` pin. The last bump is the newest one in the history of HEAD; its growth is
the count of the list at that commit minus the count at its parent. Exit 3 when it prints the ask line, else 0.
"""
import os
import subprocess
import sys

LIST = "metrics/awaiting-pending-removal.txt"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def count(text):
    """The number of entries (distinct ids) of the list `text`."""
    return len({l.split()[0] for l in text.splitlines() if l.strip() and not l.lstrip().startswith("#")})


def show(repo, rev):
    """The list at `rev` (empty when the commit has no such file)."""
    r = subprocess.run(["git", "-C", repo, "show", f"{rev}:{LIST}"], capture_output=True, text=True)
    return r.stdout if r.returncode == 0 else ""


def last_bump(repo):
    """The newest commit of the history of HEAD that moved the `corpus` pin, or None."""
    out = subprocess.run(["git", "-C", repo, "log", "-1", "--format=%H", "HEAD", "--", "corpus"],
                         capture_output=True, text=True).stdout.strip()
    return out or None


def summary(repo=ROOT):
    """(lines, ask): the report lines and whether the owner is to be asked before this bump lands."""
    with open(os.path.join(repo, LIST), encoding="utf-8") as f:
        new = count(f.read())
    head = count(show(repo, "HEAD"))
    bump = last_bump(repo)
    grew_before = (count(show(repo, bump)) - count(show(repo, bump + "^"))) if bump else 0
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
