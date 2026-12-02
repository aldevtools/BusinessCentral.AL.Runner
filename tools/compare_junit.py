#!/usr/bin/env python3
"""Compares the test outcomes of two JUnit files written by `al-test-cli --junit` or `al-runner --junit`.

Usage: compare_junit.py DEMAND.xml EAGER.xml [--allow FILE] [--reasons]
       compare_junit.py --entries FILE [--title TEXT] [--build B] [--root DIR] [--json MAIN.json HEAD.json] MAIN.xml HEAD.xml

Prints every test whose outcome (pass, fail, not run) differs, with both reasons, and exits 1 if
there is any. `--allow` names a file of `classname::name` lines (comments start with `#`) whose
difference is a known and reviewed one. `--reasons`: the reason (failure or refusal message) must be
the same too. Used by CI to compare the demand-driven compile of dependency apps against the eager
one (ADR-013 decision 6, hard rule 4), and a pass that grows the main pass's compile against one that
compiles from source (ADR-063, `--reasons`).

`--entries` is the table `tools/neighbor-diff.sh` prints: one markdown row per test whose outcome differs
between a main binary and the head binary. A difference is another status, another set of assumption ids
(a clean pass that became flagged), or another failure message; a refusal's text is not compared. FILE
holds `classname::name<TAB>entry[<TAB>version]` lines (tests/neighbors/README.md); a row with a version applies
only when `--build B` (the run's BC build) is of that major or major.minor. An entry counts only when it states
the head result and its evidence exists under `--root` (default: this repository), see `states_head`. Exit 1 while a difference has no such entry, while an entry
has no difference (stale), when neither file has a test, when a side has a test stopped by a resource limit,
when neither side ran a test (a side that runs nothing while the other ran is a difference per test), when nothing passed on either side and nothing differs, or when the entries file
has a malformed row or a duplicate key. `--json`: the `--output-json` documents of the two runs; a test whose row there has
`status: skipped` (the test runner skipped it) is `skipped`, not `not run` (JUnit writes `<skipped>` for both). An ASSUMED entry of a test counts the `<baseline>` ids of its side as ids of the test. `--stale-note`: a stale entry is printed as a note and does not fail (a folder
the pull request does not change already has its change on main); a difference without an entry still fails. The suite-level `baseline_assumptions` is the pseudo test `<baseline>`.
"""
import json
import os
import re
import sys
import xml.etree.ElementTree as ET


def outcomes(path, json_path=None):
    """The outcome of each test of a JUnit file: key -> (status, message, assumption ids). With `json_path`, the
    `--output-json` document of the same run: a test whose row has `status: skipped` is `skipped`."""
    skipped = set()
    if json_path:
        with open(json_path) as f:
            rows = json.load(f).get("tests", [])
        skipped = {f"{t.get('codeunitName')}::{t.get('method')}" for t in rows if t.get("status") == "skipped"}
    out = {}
    for case in ET.parse(path).getroot().iter("testcase"):
        key = f"{case.get('classname')}::{case.get('name')}"
        if case.find("failure") is not None or case.find("error") is not None:
            status, why = "fail", (case.find("failure") if case.find("failure") is not None else case.find("error")).get("message", "")
        elif case.find("skipped") is not None:
            status = "skipped" if key in skipped else "not run"
            why = case.find("skipped").get("message", "")
        else:
            status, why = "pass", ""
        ids = [p.get("value", "") for p in case.iter("property") if p.get("name") == "assumptions"]
        out[key] = (status, why, ",".join(ids))
    # The Runner dialect's suite-level `baseline_assumptions`: the install baseline ran through these assumptions.
    # One pseudo test, so a head whose baseline newly relies on an assumption is a difference that needs an entry.
    for p in ET.parse(path).getroot().findall("./properties/property"):
        if p.get("name") == "baseline_assumptions" and p.get("value"):
            out[BASELINE] = ("pass", "", p.get("value"))
    return out


BASELINE = "<baseline>"
ID = re.compile(r"[a-z0-9]+(-[a-z0-9]+)*")
# A PINNED entry by token: a pinned corpus citation (al-test-cli citation.rs: an optional kind, the object name in double
# quotes and not a `<placeholder>`, an optional member and cell), then nothing or a note after white space. A pending
# one (`corpus-pr<N>:`) is no pin. The suite test `every_pinned_token_the_gate_accepts_is_a_citation_the_check_reads`
# keeps this grammar inside the one `citation::find` reads. A bare member is ASCII, as `citation.rs` reads it.
PINNED_TOKEN = re.compile(
    r"""corpus:(?:[a-z]+:)?"[^"<\n][^"\n]*"(?:/(?:"[^"\n]+"|[A-Za-z_][A-Za-z0-9_]*))?(?:#'(?:[^'\n]|'')*')?(?:\s.*)?""",
    re.S,
)


def assumed(named, ran, main_ids, root):
    """Whether the comma-separated ids `named` are assumption registry entries (al-builtins build.rs: the file name is
    the id), each is among the flags `ran`, and each flag of `ran` is named or was already in `main_ids`."""
    named = named.split(",")
    flags = [i.strip() for i in ran.split(",") if i.strip()]
    old = [i.strip() for i in main_ids.split(",") if i.strip()]
    registry = os.path.join(root, "crates", "al-builtins", "src", "assumptions")
    return (
        all(ID.fullmatch(a) and os.path.isfile(os.path.join(registry, a + ".rs")) for a in named)
        and all(a in flags for a in named)
        and all(f in named or f in old for f in flags)
    )


def states_head(entry, head, root, main_ids="", baseline_ids=""):
    """Whether `entry` states the head result `head` (status, message, ids) and cites evidence that exists.

    REFUSED text: the head does not run the test, with a message that starts with text.
    SKIPPED text: the test runner skipped the test on the head (`--json`), clean, with a message that starts with text.
    SKIPPED ASSUMED id[,id] text: the same, flagged: the ids as an ASSUMED entry states them.
    ASSUMED id[,id]: the head ran through exactly the ids the entry names or the main run already had, and each
    named id is an assumption registry entry (al-builtins build.rs: the file name is the id). A test's run includes
    the install baseline of its side: `baseline_ids` (head) count as ids of the head, and the caller passes main's
    baseline ids in `main_ids`.
    PINNED token: the head passes or fails clean, and the entry is a pinned citation token (`PINNED_TOKEN`), then
    nothing or a note after white space; the al-test-cli citation check resolves it (citation_scan.rs reads every differences.tsv).
    PINNED file:line (the old form, while open pull requests still write it): the head passes or fails clean, and
    corpus/<file> has that line.
    """
    status, why, ids = head
    kind, _, rest = entry.partition(" ")
    if kind == "REFUSED":
        return status == "not run" and rest.strip() != "" and why.startswith(rest)
    if kind == "SKIPPED":
        named, text = rest.split(" ", 2)[1:] if rest.startswith("ASSUMED ") and rest.count(" ") >= 2 else ("", rest)
        if status != "skipped" or text.strip() == "" or not why.startswith(text):
            return False
        return assumed(named, ids, main_ids, root) if named else not ids
    if kind == "ASSUMED":
        # The flagged baseline of a run covers a test only when the head ran it (pass or fail).
        ran = f"{ids},{baseline_ids}" if status in ("pass", "fail") else ids
        return assumed(rest.split(" ", 1)[0], ran, main_ids, root)
    if kind == "PINNED" and rest.startswith("corpus:"):
        return bool(PINNED_TOKEN.fullmatch(rest)) and not ids and status in ("pass", "fail")
    if kind == "PINNED":
        m = re.fullmatch(r"([\w.-]+(?:/[\w.-]+)*):([1-9]\d*)(\s.*)?", rest)
        if not m or ids or status not in ("pass", "fail") or ".." in m.group(1).split("/"):
            return False
        corpus = os.path.realpath(os.path.join(root, "corpus"))
        path = os.path.realpath(os.path.join(corpus, m.group(1)))
        if not path.startswith(corpus + os.sep) or not os.path.isfile(path):
            return False
        with open(path, "rb") as f:
            return sum(1 for _ in f) >= int(m.group(2))
    return False


def cell(o):
    status, why, ids = o
    text = status + (f", flagged ({ids})" if ids else "") + (f": {why[:160]}" if why else "")
    return text.replace("|", "\\|").replace("\n", " ")


# How the reason of a test starts that al-runner did not run because the run hit a resource limit, not because of the
# test: crates/al-testrun/src/runtime/memory.rs (REASON) and runtime/run.rs (TIME_LIMIT_REASON). The neighbor_diff
# tests of al-test-cli check that both texts are still the runtime's.
RESOURCE_LIMITS = ("memory limit (", "the test used more than the time limit of ")


MISSING = ("missing", "", "")


def differs(m, h):
    """Whether a test's outcome differs between main `m` and head `h` (see the module text)."""
    return not (m[0] == h[0] and m[2] == h[2] and (m[0] != "fail" or m[1] == h[1]))


def not_comparable(main, head):
    """Why the two runs cannot be compared, or None: a side has a test stopped by a resource limit, or no test ran."""
    for side, out in (("main", main), ("head", head)):
        hit = [k for k in sorted(out) if out[k][0] == "not run" and out[k][1].startswith(RESOURCE_LIMITS)]
        if hit:
            n = len(hit)
            return f"{side}: {n} test{'s' if n > 1 else ''} not run for a resource limit, first {hit[0]}: {out[hit[0]][1]}"
    both = {k: v for k, v in {**main, **head}.items() if k != BASELINE}
    # Each side on its own: a side that runs nothing while the other ran is a difference per test, shown in the table.
    if all(o[0] == "not run" for out in (main, head) for k, o in out.items() if k != BASELINE):
        first = sorted(both)[0]
        return f"no test ran on either side, first {first}: {both[first][1]}"
    passed = any(o[0] == "pass" for out in (main, head) for k, o in out.items() if k != BASELINE)
    if both and not passed and all(differs(main.get(k, MISSING), head.get(k, MISSING)) is False for k in both):
        first = sorted(both)[0]
        return f"nothing passed on either side, first {first}: {both[first][1]}"
    return None


def read_entries(path, build):
    """The entries of FILE that apply on a run of BC build `build`: key -> (shown key, entry). A row with a third
    column applies only when that column is the build's major (`27`) or major.minor (`29.1`)."""
    with open(path) as f:
        rows = [l.rstrip("\n").split("\t") for l in f if l.strip() and not l.startswith("#")]
    entries = {}
    for r in rows:
        if len(r) not in (2, 3) or (len(r) == 3 and not re.fullmatch(r"(27|28|29)(\.\d+)?", r[2].strip())):
            raise ValueError(f"a row is not 'key<TAB>entry[<TAB>major or major.minor of 27-29]': {r!r}")
        key = r[0].strip()
        if len(r) == 3 and not (build == r[2].strip() or build.startswith(r[2].strip() + ".")):
            continue
        if key in entries:
            raise ValueError(f"duplicate key {key} (two rows apply to this run)")
        shown = key if len(r) == 2 else f"{key} ({r[2].strip()})"
        entries[key] = (shown, r[1].strip())
    return entries


def entries_table(path, title, main, head, root, build, stale_note=False):
    """The neighbor table (see the module text); returns the exit code."""
    if title:
        print(f"### {title}\n")
    try:
        entries = read_entries(path, build)
    except ValueError as e:
        print(f"error in the entries file: {e}\n")
        return 1
    if not main and not head:
        print("neither file has a test: the app did not compile or ran nothing (see the logs)\n")
        return 1
    why = not_comparable(main, head)
    if why:
        print(f"not compared, {why} (see the logs)\n")
        return 1
    print("| test | main | head | entry |\n|---|---|---|---|")
    keys = sorted(set(main) | set(head))
    under = {"main": main.get(BASELINE, MISSING)[2], "head": head.get(BASELINE, MISSING)[2]}
    differ = missing = 0
    used = set()
    for key in keys:
        m, h = main.get(key, ("missing", "", "")), head.get(key, ("missing", "", ""))
        if not differs(m, h):
            continue
        differ += 1
        used.add(key)
        entry = entries.get(key, ("", ""))[1]
        own = key != BASELINE
        old = f"{m[2]},{under['main']}" if own else m[2]
        if not states_head(entry, h, root, old, under["head"] if own else ""):
            missing += 1
            entry = "MISSING"
        print(f"| {key} | {cell(m)} | {cell(h)} | {entry.replace('|', chr(92) + '|')} |")
    print(f"\n{differ} of {len(keys)} tests differ, {missing} without an entry\n")
    stale = sorted(written for key, (written, _) in entries.items() if key not in used)
    for written in stale:
        print(f"{'note: ' if stale_note else ''}stale entry, no difference: {written}")
    if stale:
        print()
    return 1 if missing or (stale and not stale_note) else 0


def main(argv):
    allow = set()
    args = argv[1:]
    reasons = "--reasons" in args
    if reasons:
        args.remove("--reasons")
    stale_note = "--stale-note" in args
    if stale_note:
        args.remove("--stale-note")
    title = ""
    if "--title" in args:
        i = args.index("--title")
        title = args[i + 1]
        del args[i : i + 2]
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    if "--root" in args:
        i = args.index("--root")
        root = args[i + 1]
        del args[i : i + 2]
    build = ""
    if "--build" in args:
        i = args.index("--build")
        build = args[i + 1]
        del args[i : i + 2]
    jsons = (None, None)
    if "--json" in args:
        i = args.index("--json")
        jsons = (args[i + 1], args[i + 2])
        del args[i : i + 3]
    entries = None
    if "--entries" in args:
        i = args.index("--entries")
        entries = args[i + 1]
        del args[i : i + 2]
    if "--allow" in args:
        i = args.index("--allow")
        with open(args[i + 1]) as f:
            allow = {l.strip() for l in f if l.strip() and not l.startswith("#")}
        del args[i : i + 2]
    if len(args) != 2:
        print(__doc__)
        return 2
    demand, eager = outcomes(args[0], jsons[0]), outcomes(args[1], jsons[1])
    if entries is not None:
        return entries_table(entries, title, demand, eager, root, build, stale_note)
    bad = 0
    for key in sorted(set(demand) | set(eager)):
        d = demand.get(key, ("missing", "", ""))
        e = eager.get(key, ("missing", "", ""))
        if d[0] == e[0] and (not reasons or d[1] == e[1]):
            continue
        mark = "allowed" if key in allow else "DIFFERS"
        if key not in allow:
            bad += 1
        print(f"{mark}: {key}\n  demand: {d[0]} {d[1][:300]}\n  eager:  {e[0]} {e[1][:300]}")
    what = "outcome or reason" if reasons else "outcome"
    print(f"{len(demand)} tests compared, {bad} {what} difference(s)")
    return 1 if bad else 0


sys.exit(main(sys.argv))
