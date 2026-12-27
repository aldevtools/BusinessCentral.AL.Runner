#!/usr/bin/env python3
"""The axis table check (tests/neighbors/README.md, "Axis table"): a gate serves only what a probe cell measures.

Usage: axis_table.py FOLDER...   the folders under tests/neighbors/ one pull request adds or changes
`tools/neighbor-diff.sh --plan` and `--changed` run it on those folders; nothing else decides which they are.

Two files in one of the folders:
  probe-facts.tsv   axis, value, cell: one row per value of a fact the probe measured (the cell is its citation,
                    `corpus:...` or `corpus-pr<N>:...`), or listed as not measured (`NOT MEASURED reason`).
                    A fact with one measured value was held constant.
  axes.tsv          axis, kind, values or reason: what the gate serves on that axis. `rule`: every value; `cells`:
                    exactly the values named (`a|b`); `no-shape`: the gate does not read the fact, with the reason.
An open axis (a count, position, window, length or size by a word of its name, or a number by its values) served as
`rule` names in the third column the measured ends and one value inside. For numbers the check compares the smallest
and largest measured one; for other values the reviewer checks that the ends are named.
It fails when a folder's differences.tsv has a PINNED or ASSUMED row (the head newly serves a shape) and the folder
does not hold the two files (a `<topic>-review-r<N>` folder may use the table of `<topic>`), and for each table: a rule
over fewer than two measured values or over a value listed as not measured, a rule on an open axis that names fewer
than three values, a served value without a cell, a probe fact without a row, a row without a probe fact, a malformed row.
A folder named in tools/axis-table-exempt.txt (folders that existed when the check landed), or named `<line>-...`,
needs no table; a table it holds is still checked.
The cells are not resolved against the corpus: a citation is checked for its form only (issue 12250).
Exit 0: no error. 1: errors, one per line. Test: python3 tools/tests/test_axis_table.py
"""
import os
import re
import sys

CELL = re.compile(r"corpus(-pr\d+)?:\S")
NOT_MEASURED = "NOT MEASURED"
SERVING = re.compile(r"(SKIPPED )?(PINNED|ASSUMED) ")
WORD = re.compile(r"[A-Z]+(?![a-z])|[A-Z]?[a-z]+")
OPEN_WORDS = {w for one in ("count", "position", "window", "length", "size") for w in (one, one + "s")}
NUMBER = re.compile(r"-?\d+(\.\d+)?")
REVIEW_ROUND = re.compile(r"-review-r\d+$")


def rows(text, name, widths, errs):
    """The data rows of a table as (line number, columns); a row whose column count is not in `widths` is an error."""
    out = []
    for n, line in enumerate(text.splitlines(), 1):
        if not line.strip() or line.startswith("#"):
            continue
        cols = [c.strip() for c in line.split("\t")]
        if len(cols) not in widths or not all(cols):
            errs.append(f"{name} line {n}: {len(cols)} columns, or an empty one; it takes {' or '.join(map(str, widths))}")
        else:
            out.append((n, cols))
    return out


def read_facts(text, errs):
    """axis -> (measured values, values listed as not measured), in file order."""
    facts = {}
    for n, (axis, value, cell) in rows(text, "probe-facts.tsv", (3,), errs):
        if cell.startswith(NOT_MEASURED):
            facts.setdefault(axis, ([], []))[1].append(value)
        elif CELL.match(cell):
            facts.setdefault(axis, ([], []))[0].append(value)
        else:
            errs.append(f"probe-facts.tsv line {n}: '{cell}' is no probe citation (corpus:... or corpus-pr<N>:...) and no '{NOT_MEASURED} reason'")
    return facts


def open_axis(axis, values):
    """Whether two values cannot stand for the rest of the axis: a count, position, window, length, size or number."""
    named = any(word.lower() in OPEN_WORDS for word in WORD.findall(axis))
    return named or any(NUMBER.fullmatch(v) for v in values)


def missing_ends(arg, measured):
    """The smallest and largest measured number that `arg` (`a|b`) does not name."""
    numbers = sorted((v for v in measured if NUMBER.fullmatch(v)), key=float)
    named = {v.strip() for v in arg.split("|")}
    return [end for end in dict.fromkeys(numbers[:1] + numbers[-1:]) if end not in named]


def unserved(axis, arg, measured, unmeasured):
    """The errors of the values `arg` (`a|b`) names: each needs a measured cell."""
    errs = []
    for v in (v.strip() for v in arg.split("|")):
        if v in unmeasured:
            errs.append(f"{axis}: serves '{v}', which the probe lists as not measured")
        elif v not in measured:
            errs.append(f"{axis}: serves '{v}', which no probe cell measures")
    return errs


def check(facts_text, axes_text):
    """(errors, notes) of one table. A note is a `no-shape` row: the reviewer reads its reason."""
    errs, notes = [], []
    facts = read_facts(facts_text, errs)
    seen = set()
    for n, cols in rows(axes_text, "axes.tsv", (2, 3), errs):
        axis, kind, arg = cols[0], cols[1], cols[2] if len(cols) == 3 else ""
        if axis in seen:
            errs.append(f"axes.tsv line {n}: axis '{axis}' twice")
            continue
        seen.add(axis)
        measured, unmeasured = facts.get(axis, ([], []))
        if kind not in ("rule", "cells", "no-shape"):
            errs.append(f"axes.tsv line {n}: unknown kind '{kind}' (rule, cells or no-shape)")
        elif kind == "no-shape":
            if arg:
                notes.append(f"{axis}: no-shape, the gate does not read it. Reason: {arg}")
            else:
                errs.append(f"{axis}: no-shape needs its reason in the third column")
        elif axis not in facts:
            errs.append(f"{axis}: served, but probe-facts.tsv has no cell for it")
        elif kind == "rule":
            if unmeasured:
                errs.append(f"{axis}: served as a rule, but the probe lists '{unmeasured[0]}' as not measured")
            elif len(set(measured)) < 2:
                errs.append(f"{axis}: served as a rule, but the probe held it constant at '{measured[0]}'; serve that cell, or measure a second value")
            elif open_axis(axis, measured):
                if len({v.strip() for v in arg.split("|") if v.strip()}) < 3:
                    errs.append(f"{axis}: served as a rule on an open axis; name in the third column the measured ends and one value inside (a|b|c), or serve cells")
                else:
                    errs += unserved(axis, arg, measured, unmeasured)
                    errs += [f"{axis}: served as a rule, but the third column lacks the measured end '{end}'" for end in missing_ends(arg, measured)]
        elif not arg:
            errs.append(f"{axis}: cells needs its values in the third column")
        else:
            errs += unserved(axis, arg, measured, unmeasured)
    for axis, (measured, unmeasured) in facts.items():
        if axis not in seen:
            what = f"held it constant at '{measured[0]}'" if len(set(measured)) == 1 else "measured it"
            errs.append(f"{axis}: the probe {what}, and the axis table has no row for it")
    return errs, notes


def read(path):
    with open(path, encoding="utf-8") as f:
        return f.read()


def serves(folder):
    """Whether the folder's differences.tsv has a row where the head newly serves a shape (PINNED or ASSUMED)."""
    path = os.path.join(folder, "differences.tsv")
    if not os.path.isfile(path):
        return False
    return any(SERVING.match(line.split("\t")[1]) for line in read(path).splitlines() if not line.startswith("#") and "\t" in line)


def read_exempt(text):
    """The folder names of the exempt list."""
    return [line.strip() for line in text.splitlines() if line.strip() and not line.startswith("#")]


def exempted(name, exempt):
    return any(name == e or name.startswith(e + "-") for e in exempt)


def check_folders(folders, exempt=()):
    """(errors, notes) over the folders of one pull request: each table found, and the rule that each serving folder
    has one (not a folder of `exempt`)."""
    errs, notes, tabled = [], [], set()
    for folder in folders:
        name = os.path.basename(os.path.normpath(folder))
        paths = [os.path.join(folder, f) for f in ("probe-facts.tsv", "axes.tsv")]
        have = [os.path.isfile(p) for p in paths]
        if all(have):
            tabled.add(name)
            e, n = check(*map(read, paths))
            errs += [f"{name}/axes.tsv: {x}" for x in e]
            notes += [f"{name}/axes.tsv: {x}" for x in n]
        elif any(have):
            errs.append(f"{name}: holds {'probe-facts.tsv' if have[0] else 'axes.tsv'} without {'axes.tsv' if have[0] else 'probe-facts.tsv'}; the axis table is both")
    for folder in folders:
        name = os.path.basename(os.path.normpath(folder))
        if serves(folder) and not tabled & {name, REVIEW_ROUND.sub("", name)} and not exempted(name, exempt):
            errs.append(f"{name}/differences.tsv has a PINNED or ASSUMED row (the head newly serves a shape), and the folder holds no axes.tsv and probe-facts.tsv (tests/neighbors/README.md, \"Axis table\")")
    return errs, notes


def main(argv):
    if not argv or argv[0] in ("-h", "--help"):
        print(__doc__)
        return 2
    exempt = read_exempt(read(os.path.join(os.path.dirname(os.path.abspath(__file__)), "axis-table-exempt.txt")))
    errs, notes = check_folders(argv, exempt)
    for n in notes:
        print(f"axis table note: {n}")
    for e in errs:
        print(f"axis table: {e}", file=sys.stderr)
    return 1 if errs else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
