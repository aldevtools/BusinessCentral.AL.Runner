#!/usr/bin/env python3
"""Test of tools/pending_removal.py: python3 tools/tests/test_pending_removal.py"""
import os, subprocess, sys, tempfile, unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import pending_removal as p

HEADER = "# comment\n"


def git(repo, *args):
    subprocess.run(["git", "-C", repo, "-c", "user.name=t", "-c", "user.email=t@example.com",
                    "-c", "commit.gpgsign=false", *args], check=True, capture_output=True)


class T(unittest.TestCase):
    def repo(self):
        d = tempfile.mkdtemp()
        git(d, "init", "-q")
        os.makedirs(os.path.join(d, "metrics"))
        self.d = d
        return d

    def commit(self, ids, pin):
        """A commit with the list of `ids` (one area each) and the `corpus` marker file at `pin`."""
        with open(os.path.join(self.d, p.LIST), "w") as f:
            f.write(HEADER + "".join(f"{i} area pin -\n" for i in ids))
        with open(os.path.join(self.d, "corpus"), "w") as f:
            f.write(pin)
        git(self.d, "add", "-A")
        git(self.d, "commit", "-q", "-m", pin)

    def write(self, ids):
        with open(os.path.join(self.d, p.LIST), "w") as f:
            f.write(HEADER + "".join(f"{i} area pin -\n" for i in ids) + "a other pin 4\n" * bool(ids))

    def write_ids(self, ids):
        with open(os.path.join(self.d, p.LIST), "w") as f:
            f.write(HEADER + "".join(f"{i} area pin -\n" for i in ids))

    def test_count_is_distinct_ids(self):
        self.assertEqual(p.count("# c\na x pin -\na y pin 3\nb x pin -\n\n"), 2)
        self.assertEqual(p.count(""), 0)

    def test_the_pin_line_and_the_serving_ids_are_no_entries(self):
        # metrics/awaiting-pending.txt holds the serving ids and the pin besides the rows (one atomic file).
        self.assertEqual(p.count("corpus abc\nserving-id\n# c\na x pin -\n"), 1)
        self.assertEqual(p.count("corpus abc\nserving-id\n"), 0)

    def test_two_growths_in_a_row_ask_the_owner(self):
        self.repo()
        self.commit([], "pin1")
        self.commit(["a"], "pin2")  # the last bump: 0 -> 1
        self.write(["a", "b"])  # this bump: 1 -> 2
        lines, ask = p.summary(self.d)
        self.assertTrue(ask, lines)
        self.assertIn("+1 at this bump, 1 on main; the last bump +1", lines[0])
        self.assertIn("ASK THE OWNER", lines[1])

    def test_growth_after_a_flat_or_shrinking_bump_does_not_ask(self):
        self.repo()
        self.commit(["a"], "pin1")
        self.commit(["a"], "pin2")  # the last bump: 1 -> 1
        self.write(["a", "b"])
        self.assertFalse(p.summary(self.d)[1])
        self.commit(["a", "b"], "pin3")  # 1 -> 2 is growth: the next growth asks
        self.write(["a", "b", "c"])
        self.assertTrue(p.summary(self.d)[1])
        self.write(["a"])  # a shrinking bump never asks
        self.assertFalse(p.summary(self.d)[1])

    def test_no_bump_in_the_history_is_no_growth(self):
        d = self.repo()
        with open(os.path.join(d, "x"), "w") as f:
            f.write("x")
        git(d, "add", "-A")
        git(d, "commit", "-q", "-m", "x")
        self.write(["a"])
        lines, ask = p.summary(d)
        self.assertFalse(ask)
        self.assertIn("the last bump +0", lines[0])

    def test_shallow_checkout_fails_loudly(self):
        self.repo()
        self.commit([], "pin1")
        self.commit(["a"], "pin2")
        self.commit(["a"], "pin3")
        shallow = tempfile.mkdtemp()
        subprocess.run(["git", "clone", "-q", "--depth", "1", "file://" + self.d, shallow], check=True,
                       capture_output=True)
        os.makedirs(os.path.join(shallow, "metrics"), exist_ok=True)
        with open(os.path.join(shallow, p.LIST), "w") as f:
            f.write(HEADER + "a x pin -\nb x pin -\n")
        with self.assertRaises(SystemExit) as e:
            p.summary(shallow)
        self.assertIn("shallow", str(e.exception))

    def test_intervening_non_bump_commit_keeps_the_last_bump(self):
        self.repo()
        self.commit([], "pin1")
        self.commit(["a"], "pin2")  # the last bump: 0 -> 1
        with open(os.path.join(self.d, "x"), "w") as f:
            f.write("x")
        git(self.d, "add", "-A")
        git(self.d, "commit", "-q", "-m", "other")
        self.write(["a", "b"])
        self.assertTrue(p.summary(self.d)[1])

    def test_a_bump_that_adds_the_list_counts_from_empty(self):
        d = self.repo()
        with open(os.path.join(d, "corpus"), "w") as f:
            f.write("pin1")
        git(d, "add", "-A")
        git(d, "commit", "-q", "-m", "p1")
        self.commit(["a"], "pin2")  # parent has no list file: empty, not an error
        self.write(["a", "b"])
        self.assertTrue(p.summary(d)[1])

    def merge_bump(self, base_ids, branch_ids, main_ids):
        """History: a base commit (list `base_ids`, pin1); a bump branch (pin2, list `branch_ids`); a commit on main
        (list `main_ids`, same pin); a train merge of the branch that keeps the branch's list."""
        self.repo()
        self.commit(base_ids, "pin1")
        git(self.d, "checkout", "-q", "-b", "bump")
        self.commit(branch_ids, "pin2")
        git(self.d, "checkout", "-q", "-")
        self.write_ids(main_ids)
        git(self.d, "add", "-A")
        git(self.d, "commit", "-q", "-m", "main removal")
        git(self.d, "merge", "-q", "--no-ff", "-X", "theirs", "-m", "train", "bump")

    def test_the_landed_change_is_the_first_parent_not_the_bump_branch(self):
        # The branch swaps A for B (+0); main removed A meanwhile; the merged list is [B]: on main it grew 0 -> 1.
        self.merge_bump(["a"], ["b"], [])
        self.write_ids(["b", "c"])
        lines, ask = p.summary(self.d)
        self.assertTrue(ask, lines)
        self.assertIn("the last bump +1", lines[0])

    def test_a_flat_landed_bump_breaks_the_streak(self):
        # The branch adds B (+1); main added B without a pin move; the merge lands flat on main.
        self.merge_bump(["a"], ["a", "b"], ["a", "b"])
        self.write_ids(["a", "b", "c"])
        lines, ask = p.summary(self.d)
        self.assertFalse(ask, lines)
        self.assertIn("the last bump +0", lines[0])


if __name__ == "__main__":
    unittest.main()
