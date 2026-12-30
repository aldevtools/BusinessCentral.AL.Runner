#!/usr/bin/env python3
"""Test of tools/pr-state.py on a hand-made `gh pr view --json` answer: python3 tools/tests/test_pr_state.py"""
import importlib.util
import os
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
import sys
sys.path.insert(0, os.path.join(HERE, ".."))
spec = importlib.util.spec_from_file_location("pr_state", os.path.join(HERE, "..", "pr-state.py"))
ps = importlib.util.module_from_spec(spec)
spec.loader.exec_module(ps)


def run(name, conclusion, started="2026-12-10T10:00:00Z", status="COMPLETED"):
    return {"name": name, "status": status, "conclusion": conclusion, "startedAt": started}


PR = {"number": 7, "title": "Fix the thing", "url": "https://example.test/pull/7", "state": "OPEN", "isDraft": True,
      "headRefName": "fix-thing", "headRefOid": "0123456789abcdef0123", "baseRefName": "main", "mergeable": "MERGEABLE",
      "mergeStateStatus": "BEHIND", "reviewDecision": "", "labels": [{"name": "bug"}],
      "closingIssuesReferences": [{"number": 5}],
      "comments": [{"createdAt": "2026-12-10T09:00:00Z", "author": {"login": "ann"}, "body": "**READY** after the fix\nmore"},
                   {"createdAt": "2026-12-10T09:30:00Z", "author": None, "body": "thanks\nfor this"}],
      "reviews": [{"submittedAt": "2026-12-10T09:10:00Z", "author": {"login": "bob"}, "state": "CHANGES_REQUESTED",
                   "body": "Verdict: fix first\nreason"}],
      "statusCheckRollup": [run("test", "FAILURE", "2026-12-10T08:00:00Z"), run("test", "SUCCESS", "2026-12-10T09:00:00Z"),
                            run("neighbors", "FAILURE"), run("corpus", None, status="IN_PROGRESS"),
                            run("docs", "SKIPPED"), {"context": "ext/status", "state": "SUCCESS"}]}


class T(unittest.TestCase):
    def test_newest_run_per_check_name_wins(self):
        names = {c["name"]: c for c in ps.checks_of(PR["statusCheckRollup"])}
        self.assertEqual(names["test"]["conclusion"], "success")
        self.assertEqual(names["ext/status"]["conclusion"], "success")

    def test_card_facts(self):
        c = ps.card(PR)
        self.assertEqual((c["state"], c["draft"], c["mergeable"], c["merge_state"]), ("open", True, "mergeable", "behind"))
        self.assertEqual(c["review_decision"], "none")
        self.assertEqual(c["closes"], [5])
        self.assertEqual(c["ci"]["code"], 1)
        self.assertEqual(c["ci"]["failing"], ["neighbors"])
        self.assertEqual(c["ci"]["running"], ["corpus"])
        self.assertEqual(c["ci"]["counts"], {"pass": 2, "fail": 1, "running": 1, "skipped": 1})

    def test_verdict_lines_come_from_reviews_and_comments(self):
        got = [v["line"] for v in ps.card(PR)["verdicts"]]
        self.assertEqual(got, ["**READY** after the fix", "Verdict: fix first"])

    def test_ci_exit_codes(self):
        ok = [{"name": "a", "running": False, "conclusion": "success"}]
        self.assertEqual(ps.ci_summary(ok)[0], 0)
        self.assertEqual(ps.ci_summary([])[0], 3)
        self.assertEqual(ps.ci_summary(ok + [{"name": "b", "running": True, "conclusion": ""}])[0], 3)
        self.assertEqual(ps.ci_summary(ok + [{"name": "b", "running": False, "conclusion": "cancelled"}])[0], 1)


if __name__ == "__main__":
    unittest.main()
