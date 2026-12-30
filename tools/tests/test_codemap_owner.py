#!/usr/bin/env python3
"""Test of tools/codemap-owner.py on a hand-made codemap: python3 tools/tests/test_codemap_owner.py"""
import contextlib
import importlib.util
import io
import os
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, ".."))
spec = importlib.util.spec_from_file_location("codemap_owner", os.path.join(HERE, "..", "codemap-owner.py"))
co = importlib.util.module_from_spec(spec)
spec.loader.exec_module(co)

MAP = """# Code map
## Crates and modules
### al-one

- `lib.rs`: The root. Entry: `Root`.
- `json/`: Parsing. Entry: `parse`. Files: `parse.rs`, `yaml.rs`

### al-two

- `lib.rs`: Another root. Entry: `Other`.
- `parse.rs`: Not the json one. Entry: `p`.
"""


class T(unittest.TestCase):
    def setUp(self):
        self.entries = co.parse(MAP)

    def test_file_of_a_crate_matches_its_own_entry(self):
        hits = co.owners(self.entries, "crates/al-two/src/lib.rs")
        self.assertEqual([(h[1], h[2]) for h in hits], [("al-two", "lib.rs")])

    def test_file_listed_in_a_directory_entry(self):
        hits = co.owners(self.entries, "crates/al-one/src/json/yaml.rs")
        self.assertEqual([(h[1], h[2]) for h in hits], [("al-one", "json/")])

    def test_unlisted_file_has_no_owner(self):
        self.assertEqual(co.owners(self.entries, "crates/al-one/src/json/other.rs"), [])

    def test_crate_decides_between_equal_names(self):
        hits = co.owners(self.entries, "crates/al-two/src/parse.rs")
        self.assertEqual([(h[1], h[2]) for h in hits], [("al-two", "parse.rs")])

    def test_maps_reads_the_index_and_every_crate_file(self):
        with tempfile.TemporaryDirectory() as top:
            os.makedirs(os.path.join(top, "docs", "codemap"))
            for name, text in (("docs/codemap.md", "# Code map\n"), ("docs/codemap/al-two.md", MAP)):
                with open(os.path.join(top, name), "w", encoding="utf-8") as f:
                    f.write(text)
            found = co.maps(top)
        self.assertEqual([name for name, _ in found], ["docs/codemap.md", "docs/codemap/al-two.md"])
        entries = [e for name, text in found for e in co.parse(text, name)]
        hits = co.owners(entries, "crates/al-two/src/parse.rs")
        self.assertEqual([h[4] for h in hits], ["docs/codemap/al-two.md"])

    def test_word_search_skips_the_heads_of_crate_files_and_lists_by_crate(self):
        head = "Code map of one crate.\nLine format and rules: the head of `docs/codemap.md`.\n\n"
        files = {
            "docs/codemap.md": "Line format: x\n### al-vm\n- `format.rs`: Format.\n",
            "docs/codemap/al-cache.md": head + "### al-cache\n- `lib.rs`: The cache format.\n",
        }
        with tempfile.TemporaryDirectory() as top:
            os.makedirs(os.path.join(top, "docs", "codemap"))
            for name, text in files.items():
                with open(os.path.join(top, name), "w", encoding="utf-8") as f:
                    f.write(text)
            out, real_root = io.StringIO(), co.root
            co.root = lambda: top
            try:
                with contextlib.redirect_stdout(out):
                    self.assertEqual(co.main(["format"]), 0)
            finally:
                co.root = real_root
        self.assertEqual(out.getvalue().splitlines(), [
            "format: docs/codemap.md:1 Line format: x",
            "format: docs/codemap/al-cache.md:5 - `lib.rs`: The cache format.",
            "format: docs/codemap.md:3 - `format.rs`: Format.",
        ])


if __name__ == "__main__":
    unittest.main()
