#!/usr/bin/env python3
"""pr-state.py: one card per pull request: head, mergeable, checks (counts, failing ones), reviews and comments.

  pr-state.py N [N...]       the card of each PR (default repo aldevtools/BusinessCentral.AL.Runner)
  pr-state.py N --ci         the checks part only; exit 0 all passed, 1 a check failed, 3 still running or no checks
  pr-state.py N --json       the card as JSON
  Options: --repo OWNER/NAME, --corpus (aldevtools/BusinessCentral.AL.Language.Tests)

One `gh pr view --json` call (cached 60 s in ~/.cache/al-runner-tools/gh/) instead of gh pr view, gh pr checks and the
comment threads. Failing checks are named only; the error lines of a failed job: tools/ci-digest.py N.
Verdict lines: the first line of each review or comment that starts with ** (bold), "verdict" or a state word
(READY, APPROVED, FIX, BLOCKED, DONE); the last 3 are shown. Needs Python 3 and the gh CLI.
"""
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gh_util  # noqa: E402

FIELDS = ("number,title,state,isDraft,headRefName,headRefOid,baseRefName,mergeable,mergeStateStatus,reviewDecision,"
          "labels,closingIssuesReferences,comments,reviews,statusCheckRollup,url")
OK = {"success", "skipped", "neutral"}
VERDICT = re.compile(r"^(\*\*|verdict\b|(ready|approved|approve|fix|blocked|done|lgtm)\b)", re.I)


def checks_of(rollup):
    """The newest entry per check name: [{name, status, conclusion}] with status running|done and lowercase conclusion."""
    newest = {}
    for c in rollup or []:
        name = c.get("name") or c.get("context")
        if name and c.get("startedAt", "") >= newest.get(name, {}).get("startedAt", ""):
            newest[name] = c
    out = []
    for name, c in sorted(newest.items()):
        if "state" in c and "conclusion" not in c:  # a commit status
            state = c["state"].lower()
            out.append({"name": name, "running": state in ("pending", "expected"),
                        "conclusion": {"success": "success", "pending": "", "expected": ""}.get(state, "failure")})
        else:
            out.append({"name": name, "running": c.get("status") != "COMPLETED",
                        "conclusion": (c.get("conclusion") or "").lower()})
    return out


def ci_summary(checks):
    """(exit code, counts): 1 a check failed, 3 running or no checks, 0 all passed."""
    n = {"pass": 0, "fail": 0, "running": 0, "skipped": 0}
    for c in checks:
        if c["running"]:
            n["running"] += 1
        elif c["conclusion"] == "skipped":
            n["skipped"] += 1
        elif c["conclusion"] in OK:
            n["pass"] += 1
        else:
            n["fail"] += 1
    code = 1 if n["fail"] else 3 if n["running"] or not checks else 0
    return code, n


def verdicts(talk):
    """The last 3 verdict lines of [(when, who, text)], oldest first."""
    found = []
    for when, who, text in sorted(talk):
        line = next((l.strip() for l in (text or "").splitlines() if VERDICT.match(l.strip())), None)
        if line:
            found.append({"at": when[:16], "by": who, "line": line[:160]})
    return found[-3:]


def card(d):
    login = lambda a: (a or {}).get("login", "ghost")
    talk = [(c["createdAt"], login(c["author"]), c["body"]) for c in d["comments"]]
    talk += [(r.get("submittedAt") or "", login(r["author"]), f"{r['body'] or ''}") for r in d["reviews"]]
    shown = sorted((c["createdAt"], login(c["author"]), (c["body"] or "").strip().splitlines()[:1] or [""]) for c in d["comments"])
    code, n = ci_summary(checks := checks_of(d["statusCheckRollup"]))
    return {"number": d["number"], "title": d["title"], "url": d["url"], "state": d["state"].lower(), "draft": d["isDraft"],
            "branch": d["headRefName"], "base": d["baseRefName"], "head": d["headRefOid"], "mergeable": d["mergeable"].lower(),
            "merge_state": (d["mergeStateStatus"] or "").lower(), "review_decision": (d["reviewDecision"] or "none").lower(),
            "labels": [l["name"] for l in d["labels"]],
            "closes": [i["number"] for i in d["closingIssuesReferences"]],
            "reviews": [{"at": (r.get("submittedAt") or "")[:16], "by": login(r["author"]), "state": r["state"].lower()}
                        for r in d["reviews"]][-3:],
            "verdicts": verdicts(talk),
            "last_comments": [{"at": t[:16], "by": w, "first_line": b[0][:140]} for t, w, b in shown[-3:]],
            "ci": {"code": code, "counts": n, "failing": [c["name"] for c in checks if not c["running"]
                   and c["conclusion"] not in OK], "running": [c["name"] for c in checks if c["running"]]}}


def print_ci(ci, indent="  "):
    k = ci["counts"]
    word = {0: "PASS", 1: "FAILED", 3: "RUNNING or none"}[ci["code"]]
    print(f"{indent}CI {word}: pass {k['pass']}, fail {k['fail']}, running {k['running']}, skipped {k['skipped']}")
    for name in ci["failing"]:
        print(f"{indent}  FAIL {name}")
    for name in ci["running"][:8]:
        print(f"{indent}  running {name}")


def print_card(c):
    print(f"#{c['number']} {c['title']}  {c['url']}")
    print(f"  {c['state']}{' draft' if c['draft'] else ''} | {c['branch']} -> {c['base']} @ {c['head'][:12]} | mergeable "
          f"{c['mergeable']} ({c['merge_state']}) | review {c['review_decision']}")
    print(f"  labels: {', '.join(c['labels']) or '-'} | closes: {' '.join('#%d' % i for i in c['closes']) or '-'}")
    print_ci(c["ci"])
    for v in c["verdicts"]:
        print(f"  verdict {v['at']} {v['by']}: {v['line']}")
    for r in c["reviews"]:
        print(f"  review {r['at']} {r['by']}: {r['state']}")
    for m in c["last_comments"]:
        print(f"  comment {m['at']} {m['by']}: {m['first_line']}")


def main(argv):
    repo, argv = gh_util.pick_repo(argv)
    as_json, ci_only = "--json" in argv, "--ci" in argv
    nums = [a for a in argv if a.isdigit()]
    if not nums or "-h" in argv or "--help" in argv:
        print(__doc__.strip())
        return 2
    cards, worst = [], 0
    for n in nums:
        try:
            c = card(gh_util.gh_json(["pr", "view", n, "-R", repo, "--json", FIELDS], ttl=60))
        except (RuntimeError, KeyError) as e:
            gh_util.fail(f"{repo}#{n}: {e}")
        cards.append(c)
        worst = max(worst, c["ci"]["code"], key=lambda x: {0: 0, 3: 1, 1: 2}[x])
        if not as_json:
            if ci_only:
                print(f"#{n} {c['title']} @ {c['head'][:12]}")
                print_ci(c["ci"])
            else:
                print_card(c)
    if as_json:
        print(json.dumps(cards if len(cards) != 1 else cards[0], indent=1))
    return worst if ci_only else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
