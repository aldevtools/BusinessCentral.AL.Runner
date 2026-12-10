#!/usr/bin/env python3
"""Test of tools/issue-card.py on a hand-made issue and timeline: python3 tools/tests/test_issue_card.py"""
import importlib.util
import os
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, ".."))
spec = importlib.util.spec_from_file_location("issue_card", os.path.join(HERE, "..", "issue-card.py"))
ic = importlib.util.module_from_spec(spec)
spec.loader.exec_module(ic)

ISSUE = {"number": 20, "title": "A wrong result", "url": "https://example.test/issues/20", "state": "CLOSED",
         "stateReason": "DUPLICATE", "labels": [{"name": "wrong-result"}], "author": {"login": "ann"},
         "createdAt": "2026-12-01T10:00:00Z", "closedAt": "2026-12-05T10:00:00Z",
         "body": "First line\n\nSecond line\n## Combined from\n#11, #12\n",
         "comments": [{"createdAt": "2026-12-05T09:00:00Z", "author": {"login": "bob"}, "body": "Combined into #30.\nthanks"},
                      {"createdAt": "2026-12-06T09:00:00Z", "author": None, "body": "late note"}],
         "closedByPullRequestsReferences": [{"number": 40, "title": "Fix it"}]}
TIMELINE = [{"event": "cross-referenced", "source": {"issue": {"number": 41, "title": "Probe", "state": "closed",
                                                                "pull_request": {"merged_at": "2026-12-04"}}}},
            {"event": "cross-referenced", "source": {"issue": {"number": 30, "title": "The combined issue", "state": "open"}}},
            {"event": "labeled"}]


class T(unittest.TestCase):
    def test_combine_history_reads_body_and_comments(self):
        c = ic.card(ISSUE, TIMELINE)
        self.assertEqual([(h[2], h[3]) for h in c["combine"]], [("combined from", [11, 12]), ("combined into", [30])])

    def test_linked_prs_have_their_state(self):
        c = ic.card(ISSUE, TIMELINE)
        self.assertEqual(c["prs"], {"40": ("Fix it", "closes it"), "41": ("Probe", "merged")})
        self.assertEqual([m["number"] for m in c["mentioned_by_issues"]], [30])

    def test_comments_are_limited_to_the_newest(self):
        c = ic.card(ISSUE, TIMELINE, ncomments=1)
        self.assertEqual((c["ncomments"], len(c["comments"]), c["comments"][0]["by"]), (2, 1, "ghost"))

    def test_body_blank_lines_dropped_and_capped(self):
        self.assertEqual(ic.card(ISSUE, TIMELINE, body_lines=2)["body"], ["First line", "Second line"])


if __name__ == "__main__":
    unittest.main()
