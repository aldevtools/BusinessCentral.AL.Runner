#!/usr/bin/env python3
"""Test of tools/coverage_select.py and the map format of tools/coverage_map.py: python3 tools/tests/test_coverage_select.py"""
import os
import subprocess
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, ".."))
import coverage_map as cm  # noqa: E402
import coverage_select as cs  # noqa: E402

SRC = """const LIMIT: u32 = 3; // a { brace in a comment
fn first(a: Vec<u8>) -> impl Fn() -> u8 {
    let text = "a } brace in a string";
    move || a[0]
}
trait T { fn declared(&self); }
impl T for X {
    fn declared(&self) {
        fn inner<'a>(c: char) -> bool { c == '}' }
    }
}
"""


def git(repo, *args):
    subprocess.run(["git", "-C", repo, "-c", "commit.gpgsign=false", "-c", "user.name=t", "-c", "user.email=t@example.invalid", *args],
                   check=True, capture_output=True)


def write(path, text):
    with open(path, "w") as f:
        f.write(text)


class Parser(unittest.TestCase):
    def test_functions_and_their_lines(self):
        self.assertEqual(cs.rust_fns(SRC), [("first", 2, 5), ("declared", 8, 10), ("inner", 9, 9)])

    def test_the_innermost_function_owns_a_line_and_a_const_has_none(self):
        fns = cs.rust_fns(SRC)
        self.assertEqual([cs.fn_at(fns, n) for n in (1, 4, 8, 9)], [None, "first", "declared", "inner"])

    def test_a_test_file_gives_its_target_and_module_prefix(self):
        self.assertEqual(cs.test_prefix("crates/al-vm/tests/language/xrec/copy.rs"), ("al-vm", "language", "xrec::copy::"))
        self.assertEqual(cs.test_prefix("crates/al-test-cli/tests/suite/main.rs"), ("al-test-cli", "suite", ""))
        self.assertEqual(cs.test_prefix("crates/al-vm/tests/dotnet.rs"), ("al-vm", "dotnet", ""))
        self.assertIsNone(cs.test_prefix("crates/al-vm/src/lib.rs"))
        self.assertIsNone(cs.test_prefix("crates/al-vm/tests/support/mod.rs"))


class Selection(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        path = os.path.join(self.dir.name, "map.sqlite")
        db = cm.open_db(path)
        index = {"s_common": ("crates/a/src/x.rs", "common"), "s_rare": ("crates/a/src/x.rs", "rare"), "s_other": ("crates/a/src/y.rs", "other")}
        res = [(f"t{i}", 1.0, {"s_common"}, 0) for i in range(8)]
        res += [("specific", 1.0, {"s_common", "s_rare"}, 0), ("slow", 500.0, {"s_common", "s_rare"}, 0), ("citations::c", 1.0, {"s_common"}, 0)]
        cm.store(db, "al-test-cli", "suite", res, index, {"commit": "abc", "jobs_rust": 1})
        cm.store(db, "al-vm", "lib", [("y", 1.0, {"s_other"}, 0), ("w", 1.0, {"s_common"}, 0)], index, {})
        db.close()
        self.map = cs.Map(path)

    def tearDown(self):
        self.map.db.close()
        self.dir.cleanup()

    def names(self, ch, budget=60):
        chosen, always, _ = cs.select(self.map, dict({"fns": set(), "files": set(), "tests": set()}, **ch), budget)
        return [self.map.tests[t][2] for _s, t in chosen], [self.map.tests[t][2] for t in always]

    def test_a_function_every_test_runs_selects_nothing_and_a_rare_one_selects_its_test(self):
        self.assertEqual(self.names({"fns": {("crates/a/src/x.rs", "common")}}), ([], ["citations::c"]))
        self.assertEqual(self.names({"fns": {("crates/a/src/x.rs", "rare")}})[0], ["specific"])

    def test_a_test_of_a_program_step_4_does_not_build_is_not_chosen(self):
        chosen, _a, _s = cs.select(self.map, {"fns": {("crates/a/src/y.rs", "other")}, "files": set(), "tests": set()}, 60)
        self.assertEqual(chosen, [])

    def test_a_test_longer_than_the_budget_is_left_out(self):
        self.assertEqual(self.names({"fns": {("crates/a/src/x.rs", "rare")}}, budget=600)[0], ["specific", "slow"])

    def test_an_unknown_function_and_a_change_outside_a_function_select_by_file(self):
        self.assertEqual(self.names({"fns": {("crates/a/src/y.rs", "new_fn")}})[0], [])  # the only test of its target
        self.assertEqual(self.names({"files": {"crates/a/src/x.rs"}})[0], ["specific"])

    def test_a_changed_test_file_is_always_run(self):
        self.assertEqual(sorted(self.names({"tests": {("al-test-cli", "suite", "t1")}})[1]), ["citations::c", "t1"])

    def test_a_second_store_keeps_the_other_target(self):
        self.assertEqual(sorted(self.map.count.items()), [(("al-test-cli", "suite"), 11), (("al-vm", "lib"), 2)])


class Programs(unittest.TestCase):
    """A selection builds only what today's step 4 builds; any other test program runs only when it is already built."""

    def test_only_the_three_programs_of_step_4_are_built(self):
        want = {("al-test-cli", "lib"): ({"a::one"}, set()), ("al-test-cli", "suite"): (set(), {"citations::"}),
                ("al-vm", "dotnet"): (set(), {"table"})}
        self.assertEqual(cs.build_command(want)[4:], ["-p", "al-test-cli", "--lib", "--test", "suite"])

    def test_a_table_check_is_wanted_only_when_its_crate_changed(self):
        # It failed twice in the replay without executing a changed function.
        entry = ("al-vm", "dotnet")
        self.assertNotIn(entry, cs.wanted(None, [], {"tests": set(), "crates": {"al-builtins"}}))
        self.assertEqual(cs.wanted(None, [], {"tests": set(), "crates": {"al-vm"}})[entry],
                         (set(), {"the_declared_result_types_match_the_registry"}))

    def test_a_program_is_built_when_it_is_newer_than_every_source(self):
        with tempfile.TemporaryDirectory() as repo:
            deps = os.path.join(repo, "target/debug/deps")
            os.makedirs(deps)
            os.makedirs(os.path.join(repo, "crates/al-vm/src"))
            src, exe = os.path.join(repo, "crates/al-vm/src/lib.rs"), os.path.join(deps, "al_vm-0123456789abcdef")
            write(src, "")
            self.assertIsNone(cs.built_program(repo, "al-vm", "lib"))
            write(exe, "")
            os.chmod(exe, 0o755)
            write(exe + ".d", "x: crates/al-vm/src/lib.rs\n")
            os.utime(src, (1000, 1000))
            self.assertEqual(cs.built_program(repo, "al-vm", "lib"), exe)
            self.assertIsNone(cs.built_program(repo, "al-testrun", "lib"))
            os.utime(src, (os.path.getmtime(exe) + 10,) * 2)
            self.assertIsNone(cs.built_program(repo, "al-vm", "lib"))

    def test_a_binary_runs_its_chosen_tests_and_its_prefixes_once(self):
        self.assertEqual(cs.picked(["a::one", "a::two", "table_x"], {"a::one", "gone"}, {"table"}), ["a::one", "table_x"])
        self.assertEqual(cs.picked(["a::one"], set(), {""}), ["a::one"])


class Diff(unittest.TestCase):
    def test_changed_lines_map_to_functions_at_both_ends(self):
        with tempfile.TemporaryDirectory() as repo:
            git(repo, "init", "-q")
            os.makedirs(os.path.join(repo, "crates/a/src"))
            os.makedirs(os.path.join(repo, "crates/a/tests/suite"))
            f = os.path.join(repo, "crates/a/src/x.rs")
            write(f, SRC)
            write(os.path.join(repo, "crates/a/Cargo.toml"), "[package]\n")
            git(repo, "add", ".")
            git(repo, "commit", "-qm", "one")
            write(f, SRC.replace("= 3;", "= 4;").replace("    move || a[0]\n", "").replace("c == '}'", "c == '{'").replace("trait T", "// note\ntrait T"))
            write(os.path.join(repo, "crates/a/Cargo.toml"), "[package]\n# x\n")
            write(os.path.join(repo, "crates/a/tests/suite/new_case.rs"), "#[test]\nfn t() {}\n")
            git(repo, "add", ".")
            git(repo, "commit", "-qm", "two")
            ch = cs.changed(repo, "HEAD~1", "HEAD")
        self.assertEqual(ch["fns"], {("crates/a/src/x.rs", "first"), ("crates/a/src/x.rs", "inner"), ("crates/a/tests/suite/new_case.rs", "t")})
        self.assertEqual(ch["files"], {"crates/a/src/x.rs"})
        self.assertEqual(ch["full"], {"a"})
        self.assertEqual(ch["tests"], {("a", "suite", "new_case::")})
        self.assertEqual(ch["crates"], {"a"})


if __name__ == "__main__":
    unittest.main()
