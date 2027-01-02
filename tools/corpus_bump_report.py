#!/usr/bin/env python3
"""The pull request body of the corpus bump bot (tools/corpus_bump_bot.sh bump).

Usage: corpus_bump_report.py DIR

DIR holds what the bump wrote: meta.json (sha, old, run, repo), bump.log (tools/corpus_bump.sh), corpus-log.txt
(the corpus commits of the bump), NAME.txt and NAME.code for the checks diff (al-test-cli --baseline-diff),
awaiting (--awaiting-assumptions), gates (al-test-cli gate_completeness), harness (corpus_harness) and golden
(corpus_resolve_deps, the generated pinned_columns.rs), and the
JUnit files of the old pin (before/) and the new pin (after/).

The body lists what is left for a person and decides none of it: a regression (ADR-065: a case not in the
not-passing lists that does not pass), a case that fails on the
new pin and did not on the old one, an assumption whose corpus pin landed, a corpus guard without a gate, a
failing harness command, a stale golden file, a rename-map error (ADR-065 amendment 1). Each list is cut to stay under GitHub's limit of 65536 characters, with the full count.
"""
import json
import os
import re
import sys
import xml.etree.ElementTree as ET

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # python -I drops the script's directory
import measured_server_todo  # noqa: E402
import pass_loss_gate  # noqa: E402
import pending_removal  # noqa: E402

# The repository whose history the pending-removal count reads; the tests give a small one of their own.
REPO = os.environ.get("CORPUS_BUMP_REPORT_REPO") or os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LIST_CAP = 60  # lines per list
TEXT_CAP = 4000  # characters per quoted output


def read(d, name, default=""):
    try:
        with open(os.path.join(d, name), encoding="utf-8", errors="replace") as f:
            return f.read()
    except OSError:
        return default


def code(d, name):
    try:
        return int(read(d, name + ".code", "0").strip() or "0")
    except ValueError:
        return 1


def fails(folder):
    """classname name of each failed case, per JUnit file name."""
    out = {}
    if not os.path.isdir(folder):
        return out
    for f in sorted(os.listdir(folder)):
        if not f.endswith(".xml"):
            continue
        try:
            root = ET.parse(os.path.join(folder, f)).getroot()
        except ET.ParseError:
            continue
        out[f] = {
            f"{c.get('classname')} {c.get('name')}"
            for c in root.iter("testcase")
            if c.find("failure") is not None or c.find("error") is not None
        }
    return out


def capped(lines):
    lines = list(lines)
    shown = lines[:LIST_CAP]
    more = len(lines) - len(shown)
    if more > 0:
        shown.append(f"... and {more} more ({len(lines)} in all)")
    return shown


def quote(text):
    text = text.strip()
    if len(text) > TEXT_CAP:
        text = text[:TEXT_CAP] + "\n... (cut; the full output is in the workflow log)"
    return "```\n" + text + "\n```"


def regressions(diff):
    """The lines of each regressions section of the baseline diff (ADR-065), with its version."""
    out, version, inside = [], None, False
    for line in diff.splitlines():
        m = re.match(r"Baseline diff, (BC [^:]+):", line)
        if m:
            version, inside = m.group(1), False
            continue
        if line.startswith("Regressions: not listed and not passing"):
            inside = True
            continue
        if inside and line and not line.startswith(" "):
            inside = False
        if inside and line.startswith("    "):
            out.append(f"{version}: {line.strip()}")
    return out


def removed(diff):
    """The passing cases the corpus removed, from the notes of rename_map.rs `Carry::removed_note`."""
    out, version = [], None
    for l in diff.splitlines():
        m = re.match(r"note: (BC \S+): \d+ passing case\(s\) removed from the corpus ", l)
        if m:
            version = m.group(1)
        elif version and l.startswith("  "):
            out.append(f"{version}: {l.strip()}")
        else:
            version = None
    return out


def pass_loss(diff):
    """The pass-loss tables of `--baseline-diff --pass-loss-before` (pass_loss.rs): each from its
    `Pass loss, BC` line to the blank line after it."""
    out, inside = [], False
    for l in diff.splitlines():
        if l.startswith("Pass loss, BC "):
            inside = True
        elif not l.strip():
            inside = False
        if inside:
            out.append(l)
    return out


def main(d):
    meta = json.loads(read(d, "meta.json", "{}") or "{}")
    sha, old, run, repo = (meta.get(k, "") for k in ("sha", "old", "run", "repo"))
    body = []
    body.append(f"Corpus bump to master `{sha[:12]}` from `{old[:12]}`, made by the corpus bump bot from corpus run "
                f"[{run}](https://github.com/{repo}/actions/runs/{run}).")
    body.append("")
    body.append("The bot does not merge. It changed only the corpus pin, `oracle/` "
                "and the not-passing lists `metrics/*/not-passing*.txt` "
                "(ADR-065): lines for new oracle cases that do not pass, and the deletion of stale lines. It never "
                "adds a line for a case the old oracle had. In `crates/` and `docs/` it changed only citations by "
                "name, rewritten to the new pin (ADR-065 amendment 2).")
    rewrote = [l.strip()[len("rewrote "):] for l in read(d, "bump.log").splitlines()
               if l.strip().startswith("rewrote ")]
    if rewrote:
        body.append("")
        body.append("Files whose citations by name the bump rewrote:")
        body.extend(f"- `{f}`" for f in capped(rewrote))

    gone = removed(read(d, "diff.txt"))
    if gone:
        body.append("")
        body.append(f"Passing cases the corpus removed, {len(gone)} over the BC versions (information, ADR-065 section 3):")
        body.extend(f"- {c}" for c in capped(gone))

    left = []
    lost = regressions(read(d, "diff.txt"))
    if lost or code(d, "diff") != 0:
        left.append(("Regressions: cases the old oracle had, not in the not-passing lists, that do not pass. Fix the "
                     "code; listing one needs the owner's OK (CLAUDE.md hard rule 2)",
                     capped(lost) or ["(see the baseline diff output below)"]))
    before, after = fails(os.path.join(d, "before")), fails(os.path.join(d, "after"))
    new = sorted(c for f, cases in after.items() for c in cases - before.get(f, set()))
    if new:
        left.append(("Cases that fail on the new pin and did not on the old one. Each is a pin disagreement: fix "
                     "the code or refuse its path", capped(new)))
    loss = pass_loss(read(d, "diff.txt"))
    if any(t[1] > 0 for t in pass_loss_gate.tables("\n".join(loss))):
        left.append(("Passes lost: a pass of the old pin, true or flagged, that fails or does not run now. A bump never "
                     "takes one (ADR-081): fix the code", [quote("\n".join(loss))]))
    if code(d, "awaiting") != 0:
        left.append(("Assumptions whose awaited corpus pin landed (ADR-081): for each contradicted one open an issue with the "
                     "label `wrong-result` and put its number in the row of `metrics/awaiting-pending.txt`; "
                     "apply the printed edits of each assumption whose tests all pass "
                     "(`al-test-cli --root . --awaiting-assumptions`)",
                     [quote(read(d, "awaiting.txt"))]))
    if code(d, "gates") != 0:
        left.append(("Version guards without a gate, or gate evidence without a guard "
                     "(`cargo test -p al-test-cli --test gate_completeness`)", [quote(read(d, "gates.txt"))]))
    if code(d, "harness") != 0:
        left.append(("The corpus harness command failed (`cargo test --release -p al-test-cli --test corpus_harness`)",
                     [quote(read(d, "harness.txt"))]))
    if code(d, "golden") != 0:
        left.append(("Golden files compiled into the runtime are stale (`crates/al-builtins/src/pinned_columns.rs`): "
                     "regenerate with `UPDATE_GOLDEN=1 cargo test --release -p al-test-cli --test corpus_resolve_deps "
                     "-- --ignored` and review the diff", [quote(read(d, "golden.txt"))]))
    renames = [l.strip() for l in read(d, "diff.txt").splitlines()
               if l.startswith("error: ") and ("(ADR-065 amendment 1)" in l or "(ADR-081 amendment 2)" in l)]
    if renames:
        left.append(("Passing cases lost by the new oracle: a renamed or moved case that lost its pass or that the corpus "
                     "rename map sends to no oracle (ADR-065 amendment 1), or a case real BC skips or fails now (ADR-081 "
                     "amendment 2). Fix the code, the corpus map line or the corpus test",
                     capped(renames)))
    unrewritten = [l.strip()[len("not rewritten: "):] for l in read(d, "bump.log").splitlines()
                   if l.strip().startswith("not rewritten: ")]
    if unrewritten:
        left.append(("Citations by name the bump did not rewrite (ADR-065 amendment 2): a test the rename map splits "
                     "or removes. Cite the new test by hand; the citations test fails until then", capped(unrewritten)))
    warnings = [l.strip() for l in read(d, "bump.log").splitlines() if "WARNING" in l]
    if warnings:
        left.append(("Warnings of the bump script", capped(warnings)))

    measured = measured_server_todo.todo(REPO, sha)
    if measured:
        left.append(("A check of the CI job `test` that the bot does not run and cannot satisfy", [measured]))
    removal_counts, ask = pending_removal.summary(REPO)
    if ask:
        left.append((removal_counts[-1], []))
    body.append("")
    body.append("## Left for a person")
    body.append("")
    if not left:
        body.append("Nothing is left for a person. The CI checks of this branch are the gates.")
    for title, items in left:
        body.append(f"- [ ] {title}:")
        for i in items:
            if i.startswith("```"):
                body.append("")
                body.append(i)
                body.append("")
            else:
                body.append(f"  - {i}")
    body.append("")
    body.append("Always by hand: strike the rows of `docs/probes-needed.md` that the new probes settle, and close "
                "the issues the bump fixes. The CI checks on this branch are the same gates as on main.")

    corpus_log = read(d, "corpus-log.txt").strip().splitlines()
    body.append("")
    body.append("## Corpus changes")
    body.append("")
    body.extend(f"- {l}" for l in capped(corpus_log) or ["(none listed)"])

    counts = [l.rstrip() for l in read(d, "bump.log").splitlines()
              if re.match(r"\s+\d+\.\d+: \d+ -> \d+", l) or l.startswith("docs/probes-needed.md")]
    if counts:
        body.append("")
        body.append("## Oracle cases per leg, before -> after (OnPrem in brackets)")
        body.append("")
        body.append(quote("\n".join(counts)))
    if loss:
        body.append("")
        body.append("## Pass loss (ADR-081; blocking losses must be 0)")
        body.append("")
        body.append(quote("\n".join(loss)))
    pending = [l for l in read(d, "awaiting.txt").splitlines() if l.startswith("pending-serve ")]
    body.append("")
    body.append("## Serving pending, per area (ADR-081; one runner issue per area)")
    body.append("")
    body.extend(f"- {l}" for l in pending) if pending else body.append("none")
    removal = [l for l in read(d, "awaiting.txt").splitlines() if l.startswith("pending-remove ")]
    body.append("")
    body.append("## Pending removal (ADR-081 decision 3; landed assumptions the bump tool cannot remove by itself)")
    body.append("")
    body.extend(removal_counts)
    body.extend(f"- {l}" for l in removal)
    summary = [l for l in read(d, "diff.txt").splitlines() if l.startswith("Baseline diff, ")]
    if summary:
        body.append("")
        body.append("## Outcomes on the new pin")
        body.append("")
        body.extend(f"- {l}" for l in summary)
    print("\n".join(body))


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit("usage: corpus_bump_report.py DIR")
    main(sys.argv[1])
