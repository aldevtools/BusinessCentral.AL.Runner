#!/usr/bin/env python3
"""Test of tools/axis_table.py on hand-made tables: python3 tools/tests/test_axis_table.py"""
import importlib.util
import os
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location("axis_table", os.path.join(HERE, "..", "axis_table.py"))
at = importlib.util.module_from_spec(spec)
spec.loader.exec_module(at)

FACTS = """# axis\tvalue\tcell
UseLax\ttrue\tcorpus-pr1650:"XPL Tests"/Lax_On
UseLax\tfalse\tcorpus-pr1650:"XPL Tests"/Lax_Off
MinOccurs\tOnce\tcorpus-pr1650:"XPL Tests"/Lax_On
MinOccurs\tZero\tNOT MEASURED the port does not compile on BC 27
element count\t2\tcorpus-pr1650:"XPL Tests"/Lax_On
app of the port\ttest app\tcorpus-pr1650:"XPL Tests"/Lax_On
"""
AXES = """# gate: al-vm/src/xmlport/lax_order.rs, lax_order_measured
UseLax\trule
MinOccurs\tcells\tOnce
element count\tcells\t2
app of the port\tno-shape\tBC does not tell the app of a port apart (CLAUDE.md rule 3)
"""


def errors(facts=FACTS, axes=AXES):
    return at.check(facts, axes)[0]


class T(unittest.TestCase):
    def test_a_table_that_serves_only_measured_cells_passes(self):
        errs, notes = at.check(FACTS, AXES)
        self.assertEqual(errs, [])
        self.assertEqual(len(notes), 1)
        self.assertIn("app of the port", notes[0])

    def test_a_rule_needs_two_measured_values(self):
        e = errors(axes=AXES.replace("element count\tcells\t2", "element count\trule"))
        self.assertEqual(len(e), 1, e)
        self.assertIn("element count: served as a rule, but the probe held it constant at '2'", e[0])

    def test_an_open_axis_served_as_a_rule_needs_two_ends_and_a_value_inside(self):
        rule = AXES.replace("element count\tcells\t2", "element count\trule")
        two = FACTS + 'element count\t1\tcorpus-pr1650:"XPL Tests"/One\n'
        e = errors(two, rule)
        self.assertEqual(len(e), 1, e)
        self.assertIn("element count: served as a rule on an open axis", e[0])
        three = two + 'element count\t20\tcorpus-pr1650:"XPL Tests"/Many\n'
        self.assertIn("served as a rule on an open axis", errors(three, rule)[0])
        self.assertIn("served as a rule on an open axis", errors(three, rule.replace("count\trule", "count\trule\t1|20"))[0])
        self.assertEqual(errors(three, rule.replace("count\trule", "count\trule\t1|2|20")), [])
        e = errors(three, rule.replace("count\trule", "count\trule\t1|2|19"))
        self.assertIn("element count: serves '19', which no probe cell measures", e[0])
        # A window is open by its name, a number by its values.
        for axis, a, b in (("window", "empty", "one write"), ("Rows", "1", "2")):
            facts = FACTS + "".join(f'{axis}\t{v}\tcorpus-pr1650:"XPL Tests"/T\n' for v in (a, b))
            self.assertIn(f"{axis}: served as a rule on an open axis", errors(facts, AXES + f"{axis}\trule\n")[0])

    def test_an_open_name_is_read_word_by_word_and_in_the_plural(self):
        for axis in ("RowCount", "element_count", "ElementPosition", "counts", "RowPosition", "ROWLength", "page-sizes", "Windows"):
            facts = FACTS + "".join(f'{axis}\t{v}\tcorpus-pr1650:"XPL Tests"/T\n' for v in ("first", "last"))
            e = errors(facts, AXES + f"{axis}\trule\n")
            self.assertEqual(len(e), 1, (axis, e))
            self.assertIn(f"{axis}: served as a rule on an open axis", e[0])
        # A word that only holds the letters is not open.
        for axis in ("Account", "Discounted", "Resize"):
            facts = FACTS + "".join(f'{axis}\t{v}\tcorpus-pr1650:"XPL Tests"/T\n' for v in ("yes", "no"))
            self.assertEqual(errors(facts, AXES + f"{axis}\trule\n"), [], axis)

    def test_the_named_numbers_include_the_smallest_and_largest_measured(self):
        def cells(*values):
            return FACTS.replace('element count\t2\t', 'element count\t1\t') + "".join(f'element count\t{v}\tcorpus-pr1650:"XPL Tests"/T\n' for v in values)

        def rule(named):
            return AXES.replace("element count\tcells\t2", f"element count\trule\t{named}")

        # By number, not by text: "20" is the largest of 1, 3, 20.
        facts = cells("2", "3", "20")
        for named in ("1|2|3", "2|3|20"):
            e = errors(facts, rule(named))
            self.assertEqual(len(e), 1, (named, e))
            self.assertIn("element count: served as a rule, but the third column lacks the measured end", e[0])
        self.assertEqual(errors(facts, rule("20|1|3")), [])
        # A word beside the numbers does not lift the check of the numbers.
        e = errors(cells("2", "20", "none"), rule("1|2|none"))
        self.assertIn("lacks the measured end '20'", e[0])

    def test_an_axis_with_only_a_bad_citation_prints_it(self):
        e = errors(facts=FACTS + "Format\tXml\tprobably the same\n", axes=AXES + "Format\trule\n")
        self.assertIn("'probably the same' is no probe citation", e[0])

    def test_a_rule_may_not_cover_a_value_listed_as_not_measured(self):
        facts = FACTS + 'MinOccurs\tUnbounded\tcorpus-pr1650:"XPL Tests"/Unbounded\n'
        e = errors(facts, AXES.replace("MinOccurs\tcells\tOnce", "MinOccurs\trule"))
        self.assertEqual(len(e), 1, e)
        self.assertIn("MinOccurs: served as a rule, but the probe lists 'Zero' as not measured", e[0])

    def test_a_served_value_without_a_cell_fails(self):
        e = errors(axes=AXES.replace("element count\tcells\t2", "element count\tcells\t2|3"))
        self.assertEqual(len(e), 1, e)
        self.assertIn("element count: serves '3', which no probe cell measures", e[0])
        e = errors(axes=AXES.replace("MinOccurs\tcells\tOnce", "MinOccurs\tcells\tOnce|Zero"))
        self.assertIn("MinOccurs: serves 'Zero', which the probe lists as not measured", e[0])

    def test_every_probe_fact_needs_a_row_and_every_row_a_probe_fact(self):
        e = errors(axes=AXES.replace("element count\tcells\t2\n", ""))
        self.assertEqual(len(e), 1, e)
        self.assertIn("element count: the probe held it constant at '2', and the axis table has no row", e[0])
        e = errors(axes=AXES + "sibling state\trule\n")
        self.assertEqual(len(e), 1, e)
        self.assertIn("sibling state: served, but probe-facts.tsv has no cell", e[0])

    def test_no_shape_needs_a_reason(self):
        e = errors(axes=AXES.replace("no-shape\tBC does not tell the app of a port apart (CLAUDE.md rule 3)", "no-shape"))
        self.assertEqual(len(e), 1, e)
        self.assertIn("app of the port: no-shape needs its reason", e[0])

    def test_malformed_rows_fail(self):
        self.assertIn("unknown kind 'all'", errors(axes=AXES + "x\tall\n")[0])
        self.assertIn("axes.tsv line 6: axis 'UseLax' twice", errors(axes=AXES + "UseLax\trule\n")[0])
        self.assertIn("probe-facts.tsv line 2: 2 columns", errors(facts="# c\nUseLax\ttrue\n" + FACTS)[0])
        self.assertIn("is no probe citation", errors(facts=FACTS + "Format\tXml\tprobably the same\n")[0])
        self.assertIn("cells needs its values", errors(axes=AXES.replace("MinOccurs\tcells\tOnce", "MinOccurs\tcells"))[0])

    def folder(self, d, name, files):
        p = os.path.join(d, name)
        os.makedirs(p)
        for f, text in files.items():
            with open(os.path.join(p, f), "w") as fh:
                fh.write(text)
        return p

    def test_folders_need_a_table_only_when_the_head_newly_serves(self):
        with tempfile.TemporaryDirectory() as d:
            refused = self.folder(d, "a", {"differences.tsv": "T::A\tREFUSED First() on a part\n"})
            self.assertEqual(at.check_folders([refused])[0], [])
            serving = self.folder(d, "b", {"differences.tsv": "# key\tentry\nT::A\tASSUMED some-id (corpus PR 1)\n"})
            e = at.check_folders([refused, serving])[0]
            self.assertEqual(len(e), 1, e)
            self.assertIn("b/differences.tsv has a PINNED or ASSUMED row", e[0])
            self.assertIn("axes.tsv", e[0])
            # A table in another folder of the pull request does not answer for this one.
            table = self.folder(d, "c", {"axes.tsv": AXES, "probe-facts.tsv": FACTS})
            e = at.check_folders([refused, serving, table])[0]
            self.assertEqual(len(e), 1, e)
            self.assertIn("b/differences.tsv", e[0])
            row = {"differences.tsv": "T::A\tPINNED corpus:x\n"}
            own = self.folder(d, "g", dict(row, **{"axes.tsv": AXES, "probe-facts.tsv": FACTS}))
            self.assertEqual(at.check_folders([own, table])[0], [])
            # A review round of a topic is the same gate: the topic's table answers for it.
            again = self.folder(d, "g-review-r2", row)
            self.assertEqual(at.check_folders([own, again])[0], [])
            self.assertIn("g-review-r2/differences.tsv", at.check_folders([table, again])[0][0])
            half = self.folder(d, "e", {"axes.tsv": AXES})
            self.assertIn("holds axes.tsv without probe-facts.tsv", at.check_folders([half])[0][0])
            bad = self.folder(d, "f", {"axes.tsv": AXES + "sibling state\trule\n", "probe-facts.tsv": FACTS})
            self.assertIn("f/axes.tsv: sibling state: served", at.check_folders([bad])[0][0])

    def test_a_folder_of_a_pull_request_open_before_the_check_needs_no_table(self):
        with tempfile.TemporaryDirectory() as d:
            row = {"differences.tsv": "T::A\tPINNED corpus:x\n"}
            old = self.folder(d, "9999-topic", row)
            round2 = self.folder(d, "9999-topic-review-r2", row)
            other = self.folder(d, "9999-topical", row)
            exempt = at.read_exempt("# comment\n9999-topic\n")
            self.assertEqual(at.check_folders([old, round2], exempt)[0], [])
            self.assertIn("9999-topical/differences.tsv", at.check_folders([old, other], exempt)[0][0])
            # A table an exempt folder does hold is still checked.
            bad = self.folder(d, "9999-topic-review-r3", {"axes.tsv": AXES + "sibling state\trule\n", "probe-facts.tsv": FACTS})
            self.assertEqual(len(at.check_folders([bad], exempt)[0]), 1)

if __name__ == "__main__":
    unittest.main()
