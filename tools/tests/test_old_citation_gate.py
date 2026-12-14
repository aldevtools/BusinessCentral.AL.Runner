#!/usr/bin/env python3
"""Test of tools/old_citation_gate.py (the two CI steps of the old citation ratchet): python3 tools/tests/test_old_citation_gate.py"""
import importlib.util
import os
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location("gate", os.path.join(HERE, "..", "old_citation_gate.py"))
gate = importlib.util.module_from_spec(spec)
spec.loader.exec_module(gate)

CITE = "see Foo.al:12"
BARE = "see the assertion (:123)"
PLAIN = "no citation here, at 10 o'clock"


def reader(files):
    """A content reader over {(path, side): text}; a path not listed raises like a failed API call."""
    def read(path, side):
        if (path, side) not in files:
            raise gate.ReadFailed(path)
        return files[(path, side)]
    return read


class DocsOnly(unittest.TestCase):
    def test_file_citation_added_selects_full_run(self):
        rows = [("docs/a.md", "modified", "docs/a.md")]
        self.assertTrue(gate.full_run_reason(rows, reader({("docs/a.md", "head"): CITE, ("docs/a.md", "base"): PLAIN})))

    def test_bare_span_added_selects_full_run(self):
        rows = [("docs/a.md", "modified", "docs/a.md")]
        self.assertTrue(gate.full_run_reason(rows, reader({("docs/a.md", "head"): BARE, ("docs/a.md", "base"): PLAIN})))

    def test_bare_span_removed_selects_full_run(self):
        rows = [("docs/a.md", "modified", "docs/a.md")]
        self.assertTrue(gate.full_run_reason(rows, reader({("docs/a.md", "head"): PLAIN, ("docs/a.md", "base"): BARE})))

    def test_plain_edit_stays_docs_only(self):
        rows = [("docs/a.md", "modified", "docs/a.md")]
        self.assertIsNone(gate.full_run_reason(rows, reader({("docs/a.md", "head"): PLAIN, ("docs/a.md", "base"): PLAIN})))

    def test_rename_out_of_docs_reads_the_old_file(self):
        rows = [("notes/x.md", "renamed", "docs/adr/x.md")]
        self.assertTrue(gate.full_run_reason(rows, reader({("notes/x.md", "head"): PLAIN, ("docs/adr/x.md", "base"): CITE})))

    def test_rename_into_docs_reads_the_new_file(self):
        rows = [("docs/x.md", "renamed", "notes/x.md")]
        self.assertTrue(gate.full_run_reason(rows, reader({("docs/x.md", "head"): CITE, ("notes/x.md", "base"): PLAIN})))

    def test_rename_between_other_paths_is_not_read(self):
        rows = [("notes/y.md", "renamed", "notes/x.md")]
        self.assertIsNone(gate.full_run_reason(rows, reader({})))

    def test_unreadable_file_selects_full_run(self):
        rows = [("docs/a.md", "modified", "docs/a.md")]
        self.assertTrue(gate.full_run_reason(rows, reader({("docs/a.md", "head"): PLAIN})))

    def test_added_and_removed_read_one_side(self):
        rows = [("docs/n.md", "added", "docs/n.md"), ("docs/o.md", "removed", "docs/o.md")]
        files = {("docs/n.md", "head"): PLAIN, ("docs/o.md", "base"): PLAIN}
        self.assertIsNone(gate.full_run_reason(rows, reader(files)))


class BaseTable(unittest.TestCase):
    def test_found_returns_the_text(self):
        self.assertEqual(gate.base_table(lambda: (200, "x = 1\n")), ("table", "x = 1\n"))

    def test_verified_absence_is_absent(self):
        self.assertEqual(gate.base_table(lambda: (404, "")), ("absent", None))

    def test_other_status_is_a_failure(self):
        for status in (500, 502, 403, 0):
            with self.assertRaises(gate.ReadFailed):
                gate.base_table(lambda s=status: (s, ""))


class ParseResponse(unittest.TestCase):
    def test_every_line_ending_the_cli_prints_is_read(self):
        for sep in ("\r\n\r\n", "\n\n"):
            out = "HTTP/2.0 200 OK\nX-A: 1\r\nX-B: 2" + sep + "x = 1\n"
            self.assertEqual(gate.parse_response(out), (200, "x = 1\n"))
            out = "HTTP/2.0 404 Not Found\nX-A: 1" + sep + '{"status":"404"}'
            self.assertEqual(gate.parse_response(out)[0], 404)

    def test_no_headers_is_no_answer(self):
        self.assertEqual(gate.parse_response(""), (0, ""))
        self.assertEqual(gate.parse_response("garbage"), (0, ""))


if __name__ == "__main__":
    unittest.main()
