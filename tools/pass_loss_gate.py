#!/usr/bin/env python3
"""Reads the pass-loss tables of a `--baseline-diff --pass-loss-before` run (pass_loss.rs) and says whether a loss blocks.

usage: pass_loss_gate.py DIFF.txt [MAJOR ...]

The first line of each table is matched by tools/pass-loss-line.ere, the one pattern of the bump tooling (the bot,
corpus_bump.sh and corpus_bump_report.py use this module; a Rust test in pass_loss.rs matches the real table line
against the same file, so a wording change fails there). Exit 0: no blocking loss and a table for each MAJOR; 1: a
blocking loss (its table is printed); 3: DIFF.txt unreadable or a MAJOR has no table line (the check cannot run).
"""
import os
import re
import sys

PATTERN = re.compile(
    open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "pass-loss-line.ere"), encoding="utf-8").read().strip()
)


def tables(diff):
    """The tables: each from its first line to the blank line after it. Returns [(major, blocking count, lines)]."""
    out, cur = [], None
    for l in diff.splitlines():
        m = PATTERN.match(l)
        if m:
            cur = (int(m.group(1)), int(m.group(2)), [l])
            out.append(cur)
        elif not l.strip():
            cur = None
        elif cur:
            cur[2].append(l)
    return out


def main(argv):
    try:
        with open(argv[1], encoding="utf-8", errors="replace") as f:
            found = tables(f.read())
    except (OSError, IndexError) as e:
        print(f"pass-loss gate: cannot read the diff output: {e}", file=sys.stderr)
        return 3
    missing = [m for m in argv[2:] if not any(t[0] == int(m) for t in found)]
    if missing:
        print(f"pass-loss gate: no `Pass loss, BC` line for BC {', '.join(missing)}: the check cannot run", file=sys.stderr)
        return 3
    blocking = [t for t in found if t[1] > 0]
    for _, _, lines in blocking:
        print("\n".join(lines), file=sys.stderr)
    return 1 if blocking else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
