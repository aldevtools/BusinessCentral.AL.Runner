#!/usr/bin/env python3
"""The contradicted assumptions of the corpus pin, checked and shown (ADR-081 amendment 2, point 3).

    python3 -I tools/contradicted_assumptions.py LIST OUTPUT

LIST is metrics/awaiting-pending.txt, read by `read_list` in the one form that `Pending::parse` (awaiting_pending.rs)
accepts: any other line exits 1, in both modes. Its rows `<id> contradicted <issue>` are the landed assumptions whose pin shows a
wrong value that main already gives (crates/al-test-cli/src/awaiting_contradicted.rs owns them). OUTPUT is what
`al-test-cli --awaiting-assumptions` printed; its lines `contradicted-by-pin <id>: <cases>` name the wrong cases.

1. Writes a warning with every contradicted assumption to the job summary ($GITHUB_STEP_SUMMARY, else stdout).
2. Exits 1 unless the issue of every row is an open issue with the label `wrong-result` whose body has the line
   "Passes that rest on `<id>`: N" (printed by `al-test-cli --passes-through <id>`): those passes are suspect.
   An issue that cannot be read fails too, after three attempts, and so does an id of OUTPUT without a row.

`al-test-cli --awaiting-assumptions` itself fails on a contradicted assumption without a row, without an issue number or
with a case on no not-passing list; this script holds only what needs the network. Without a row it calls no `gh`.

    python3 -I tools/contradicted_assumptions.py --added BASE_LIST LIST [MAIN_OUTPUT MAIN_EXIT [HEAD_OUTPUT]]

The case rows (`<id> contradicted-case ...`) that LIST has and the base branch's BASE_LIST has not. Without MAIN_OUTPUT it
prints them, one per line. CI runs this on `pull_request` runs only (see
awaiting_contradicted.rs for the bump bot's push). MAIN_OUTPUT is what the base branch's `al-test-cli --awaiting-assumptions` printed on the tree
of LIST, MAIN_EXIT its exit code: exit 1 unless it has every added row, so a case that main does not end wrongly cannot
enter, at a new pin or at the same one. A row names the case and not the value: that main gives another wrong value for it
is not seen. A run of main that broke or timed out (an exit code above 1), or that passed no
corpus test of a major with an added row (no Microsoft apps), gives no row: every added row is refused. The job summary
shows how many rows came in. HEAD_OUTPUT, the output of this tree's own check, serves one case only, see `given`.
"""
import json
import os
import re
import subprocess
import sys
import time
import unicodedata

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from corpus_bump_area_issues import gh_and_repo  # noqa: E402

LABEL = "wrong-result"
# The lines of LIST besides its comments; matched whole.
NUMBER = "(?:0|[1-9][0-9]*)"
PIN = re.compile("corpus [^ ]+")
ROW = re.compile(f"([^ ]+) contradicted (-|{NUMBER})")
CASE_ROW = re.compile(f"([^ ]+) contradicted-case {NUMBER} [^ ]+ {NUMBER} [^ ].*")
OTHER = re.compile(f"[^ ]+(?: (?!contradicted(?:-case)? )[^ ]+ [^ ]+ (?:-|{NUMBER}))?")
PASSED = re.compile(r"^BC (\d+)\.\S+: [1-9]\d*/\d+ pass", re.M)
# The form of a base branch from before the case rows (pull request 12982): the cases first, then the id.
OLD_BY_PIN = re.compile(r"end otherwise than on real BC: (.*)\.\ncontradicted-by-pin (\S+)$", re.M)
BY_PIN = re.compile(r"^contradicted-by-pin ([^\s:]+): (.*)$", re.M)
ATTEMPTS = 3


def passes_line(assumption):
    """The line of an issue body that names the pass count of `assumption`; group 1 is the count."""
    return re.compile(rf"^Passes that rest on `{re.escape(assumption)}`: (\d+)\b", re.M)


def view(number):
    """(issue, None), or (None, why it cannot be read)."""
    gh, repo = gh_and_repo()
    why = ""
    for attempt in range(ATTEMPTS):
        if attempt:
            time.sleep(attempt)
        r = subprocess.run([gh, "issue", "view", number, "--repo", repo, "--json", "state,labels,body,url"],
                           capture_output=True, text=True)
        if r.returncode == 0:
            return json.loads(r.stdout), None
        why = r.stderr.strip()
    return None, why


def check(assumption, number):
    """(the pass count the issue names or None, the problems of the row)."""
    if not number.isdigit():
        return None, [f"its row names no issue (`{number}`)"]
    issue, why = view(number)
    if issue is None:
        return None, [f"issue #{number} cannot be read: {why}"]
    problems = []
    if "/pull/" in issue["url"]:
        problems.append(f"#{number} is a pull request, not an issue")
    if issue["state"] != "OPEN":
        problems.append(f"issue #{number} is not open")
    if LABEL not in [l["name"] for l in issue["labels"]]:
        problems.append(f"issue #{number} has no label `{LABEL}`")
    count = passes_line(assumption).search((issue["body"] or "").replace("\r\n", "\n"))
    if not count:
        problems.append(f"the body of issue #{number} has no line \"Passes that rest on `{assumption}`: N\" "
                        f"(`al-test-cli --passes-through {assumption}`)")
    return count and count.group(1), problems


def summary(rows, cases, wrong, counts):
    """The warning of the job summary, or nothing when no assumption is contradicted. `wrong` is the case rows the check
    printed."""
    ids = sorted(rows.keys() | cases.keys())
    if not ids:
        return ""
    out = ["> [!WARNING]",
           f"> The corpus pin contradicts {len(ids)} assumption(s), {len(wrong)} wrong case(s): the runner gives a wrong "
           "value there. The cases count as not passing, and the passes that rest on the assumption are suspect "
           "(ADR-081 amendment 2).", ""]
    for i in ids:
        number = rows.get(i, "")
        issue = f"issue #{number}" if number.isdigit() else "no issue"
        n = sum(row.split(" ")[0] == i for row in wrong)
        out.append(f"- `{i}`: {issue}, {n} wrong case(s), {counts.get(i) or 'unknown'} suspect pass(es). Wrong cases: "
                   f"{cases.get(i, '(the check printed none)')}")
    return "\n".join(out) + "\n"


def read(path):
    """The text of `path`, with its line ends as they are."""
    with open(path, encoding="utf-8", newline="") as f:
        return f.read()


def read_list(path):
    """(issue by id, case rows) of LIST, and whether every line has its one form. A line in another form is named on
    stderr: skipped, its case would never be compared with the base branch and its issue never looked up."""
    first, *lines = read(path).removesuffix("\n").split("\n")
    rows, cases, seen = {}, set(), set()
    bad = [] if PIN.fullmatch(first) and plain(first) else [first]
    for l in lines:
        row, case = ROW.fullmatch(l), CASE_ROW.fullmatch(l)
        if not plain(l) or (l[:1] != "#" and (l in seen or not (row or case or OTHER.fullmatch(l)))):
            bad.append(l)
        elif l[:1] == "#":
            continue
        elif row and row[1] in rows:
            bad.append(l)
        elif row:
            rows[row[1]] = row[2]
        elif case:
            cases.add(l)
        seen.add(l)
    bad += sorted(l for l in cases if l.split(" ")[0] not in rows)
    for l in bad:
        print(f"::error::{l!r} is not a line of this list (its form, once, a case row with the row of its issue)",
              file=sys.stderr)
    return rows, cases, not bad


def plain(line):
    """No control character (a tab, the CR of a Windows line end), and no white space at the start or the end."""
    return line == line.strip() and not any(unicodedata.category(c) == "Cc" for c in line)


def main(list_file, output_file):
    rows, _, whole = read_list(list_file)
    # A check that broke before it wrote its output is red by itself; the rows are checked and shown all the same.
    output = read(output_file) if os.path.exists(output_file) else ""
    cases = dict(BY_PIN.findall(output))
    counts, failed = {}, not whole
    lost = [l for l in output.split("\n") if l.startswith("contradicted-by-pin ") and not BY_PIN.fullmatch(l)]
    for l in lost + [f"contradicted-by-pin {i}" for i in sorted(cases.keys() - rows.keys())]:
        failed = True
        print(f"::error::`{l}`: no row `<id> contradicted <issue>` of {list_file} was read for it (ADR-081 amendment 2)")
    for assumption, number in sorted(rows.items()):
        counts[assumption], problems = check(assumption, number)
        for p in problems:
            failed = True
            print(f"::error::contradicted assumption `{assumption}`: {p} (ADR-081 amendment 2)")
    text = summary(rows, cases, case_rows(output), counts)
    if text and os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as f:
            f.write(text)
    print(text or "no contradicted assumption")
    return 1 if failed else 0


def case_rows(text):
    return {l for l in text.split("\n") if CASE_ROW.fullmatch(l)}


def given(text, head_output):
    """The case rows of main's output `text`. A base branch from before pull request 12982 prints the cases of an
    assumption in one line and no rows. Then the rows of this tree's own check count for an assumption when main's line has
    every case of this tree's line. Delete this with OLD_BY_PIN and HEAD_OUTPUT once 12982 is on main."""
    rows = case_rows(text)
    old = {i: set(cases.split(", ")) for cases, i in OLD_BY_PIN.findall(text)}
    if rows or not old or not head_output:
        return rows
    head = read(head_output)
    same = {i for i, cases in BY_PIN.findall(head) if set(cases.split(", ")) <= old.get(i, set())}
    return {r for r in case_rows(head) if r.split(" ")[0] in same}


def added(base_list, list_file, main_output=None, main_exit=None, head_output=None):
    base, now = read(base_list), read(list_file)
    _, cases, whole = read_list(list_file)
    if not whole:
        return 1
    rows = sorted(cases - case_rows(base))
    if main_output is None:
        print("".join(f"{r}\n" for r in rows), end="")
        return 0
    text = read(main_output)
    without = {r.split(" ")[2] for r in rows} - set(PASSED.findall(text))
    broken = f"its check ended with exit code {main_exit}" if main_exit not in ("0", "1") else \
        f"its check passed no corpus test on BC {', '.join(sorted(without))} (no Microsoft apps?)" if without else None
    if broken:
        for r in rows:
            print(f"::error::no proof that the base branch ends the case of `{r}` wrongly too: {broken}")
        return 1
    have = given(text, head_output)
    new = [r for r in rows if r not in have]
    for r in new:
        print(f"::error::the base branch does not end the case of `{r}` wrongly: this pull request introduces that, so "
              "fix the code (ADR-081 amendment 2)")
    print(f"added contradicted cases: {len(rows)}, not wrong on the base branch: {len(new)}")
    if new:
        return 1
    pin = "the same corpus pin" if base.split("\n")[0] == now.split("\n")[0] else "a new corpus pin"
    if rows and os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as f:
            f.write(f"\n> {len(rows)} contradicted case row(s) came in at {pin}: the base branch ends each of these "
                    "cases wrongly too (compared by case, not by value). They count as not passing (ADR-081 amendment 2).\n")
    return 0


if __name__ == "__main__":
    if sys.argv[1:2] == ["--added"] and len(sys.argv) in (4, 6, 7):
        sys.exit(added(*sys.argv[2:]))
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    sys.exit(main(sys.argv[1], sys.argv[2]))
