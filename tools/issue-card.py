#!/usr/bin/env python3
"""issue-card.py: one page per issue: state, labels, body start, linked pull requests, combine history, last comments.

  issue-card.py N [N...]     the card of each issue (default repo aldevtools/BusinessCentral.AL.Runner)
  issue-card.py N --json     the card as JSON
  Options: --repo OWNER/NAME, --corpus (aldevtools/BusinessCentral.AL.Language.Tests),
           --body-lines N (default 25), --comments N (default 3)

Reads the issue (`gh issue view --json`) and its timeline (`gh api .../timeline`), cached 60 s in
~/.cache/al-runner-tools/gh/. Linked pull requests: the ones that close it, and the ones the timeline shows as
cross-references, each with its state. Combine history: every "Combined into #N", "Combined from #A, #B",
"Duplicate of #N" or "Superseded by #N" in the body or the comments; follow an "into" pointer with the same command.
Output stays near 60 lines. Needs Python 3 and the gh CLI.
"""
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gh_util  # noqa: E402

FIELDS = "number,title,state,stateReason,labels,author,createdAt,closedAt,body,comments,closedByPullRequestsReferences,url"
COMBINE = re.compile(r"(?i)\b(combined (?:into|from|with)|duplicate of|superseded by|replaced by|split (?:into|from))\s+"
                     r"((?:#\d+(?:\s*(?:,|and|\+)\s*)?)+)")


def combine_history(entries):
    """[(when, who, 'combined into', [numbers])] from [(when, who, text)], oldest first."""
    out = []
    for when, who, text in sorted(entries):
        for m in COMBINE.finditer(text or ""):
            out.append((when[:10], who, m.group(1).lower(), [int(n) for n in re.findall(r"#(\d+)", m.group(2))]))
    return out


def linked_prs(closing, timeline):
    """{number: (title, state)} from the closing references and the cross-reference events of the timeline."""
    found = {}
    for p in closing or []:
        found[p["number"]] = (p.get("title", ""), "closes it")
    for ev in timeline or []:
        issue = (ev.get("source") or {}).get("issue") or {}
        if ev.get("event") == "cross-referenced" and issue.get("pull_request"):
            merged = (issue["pull_request"] or {}).get("merged_at")
            found.setdefault(issue["number"], (issue.get("title", ""), "merged" if merged else issue.get("state", "")))
    return found


def card(issue, timeline, body_lines=25, ncomments=3):
    login = lambda a: (a or {}).get("login", "ghost")
    entries = [(issue["createdAt"], login(issue["author"]), issue["body"])]
    entries += [(c["createdAt"], login(c["author"]), c["body"]) for c in issue["comments"]]
    cross = sorted({(ev["source"]["issue"]["number"], ev["source"]["issue"].get("title", ""))
                    for ev in timeline or [] if ev.get("event") == "cross-referenced"
                    and not ev["source"]["issue"].get("pull_request")})
    return {"number": issue["number"], "title": issue["title"], "url": issue["url"], "state": issue["state"].lower(),
            "reason": (issue.get("stateReason") or "").lower(), "author": login(issue["author"]),
            "created": issue["createdAt"][:10], "closed": (issue.get("closedAt") or "")[:10],
            "labels": [l["name"] for l in issue["labels"]],
            "body": [l[:200] for l in (issue["body"] or "").splitlines() if l.strip()][:body_lines],
            "prs": {str(n): v for n, v in sorted(linked_prs(issue.get("closedByPullRequestsReferences"), timeline).items())},
            "combine": combine_history(entries[1:] + entries[:1]),
            "mentioned_by_issues": [{"number": n, "title": t[:100]} for n, t in cross if n != issue["number"]][:8],
            "ncomments": len(issue["comments"]),
            "comments": [{"at": c["createdAt"][:10], "by": login(c["author"]),
                          "text": [l[:200] for l in (c["body"] or "").splitlines() if l.strip()][:5]}
                         for c in issue["comments"][-ncomments:]]}


def print_card(c):
    print(f"#{c['number']} {c['title']}  {c['url']}")
    print(f"  {c['state']}{' (' + c['reason'] + ')' if c['reason'] else ''} | by {c['author']} {c['created']}"
          + (f" | closed {c['closed']}" if c["closed"] else "") + f" | labels: {', '.join(c['labels']) or '-'}")
    for h in c["combine"]:
        print(f"  combine: {h[2]} {' '.join('#%d' % n for n in h[3])}  ({h[1]}, {h[0]})")
    for n, (title, state) in c["prs"].items():
        print(f"  PR #{n} [{state}] {title[:100]}")
    for m in c["mentioned_by_issues"]:
        print(f"  mentioned by issue #{m['number']} {m['title']}")
    print("  body:")
    for l in c["body"]:
        print(f"    {l}")
    print(f"  comments ({c['ncomments']}, newest {len(c['comments'])}):")
    for m in c["comments"]:
        print(f"    {m['at']} {m['by']}:")
        for l in m["text"]:
            print(f"      {l}")


def main(argv):
    repo, argv = gh_util.pick_repo(argv)
    opts = {"--body-lines": 25, "--comments": 3}
    for o in opts:
        if o in argv:
            i = argv.index(o)
            opts[o] = int(argv[i + 1])
            del argv[i:i + 2]
    as_json = "--json" in argv
    nums = [a for a in argv if a.isdigit()]
    if not nums or "-h" in argv or "--help" in argv:
        print(__doc__.strip())
        return 2
    cards = []
    for n in nums:
        try:
            issue = gh_util.gh_json(["issue", "view", n, "-R", repo, "--json", FIELDS], ttl=60)
            try:
                timeline = gh_util.gh_json(["api", f"repos/{repo}/issues/{n}/timeline?per_page=100"], ttl=60)
            except RuntimeError:
                timeline = []  # the card is still useful without the cross-references
            c = card(issue, timeline, opts["--body-lines"], opts["--comments"])
        except (RuntimeError, KeyError) as e:
            gh_util.fail(f"{repo}#{n}: {e}")
        cards.append(c)
        if not as_json:
            print_card(c)
    if as_json:
        print(json.dumps(cards if len(cards) != 1 else cards[0], indent=1))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
