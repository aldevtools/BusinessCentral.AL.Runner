#!/usr/bin/env python3
"""Test of tools/coverage_select.py and the map format of tools/coverage_map.py: python3 tools/tests/test_coverage_select.py"""
import contextlib
import io
import os
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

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
        res = [(f"t{i}", 1.0, {"s_common"}, 0, 0) for i in range(8)]
        res += [("specific", 1.0, {"s_common", "s_rare"}, 0, 0), ("slow", 500.0, {"s_common", "s_rare"}, 0, 0),
                ("citations::c", 1.0, {"s_common"}, 0, 0)]
        cm.store(db, "al-test-cli", "suite", res, index, {"commit": "abc", "jobs_rust": 1})
        cm.store(db, "al-vm", "lib", [("y", 1.0, {"s_other"}, 0, 0), ("w", 1.0, {"s_common"}, 0, 0)], index, {})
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


class CrateProgramRule(unittest.TestCase):
    """The test programs of al-vm and al-testrun are built and ranked when the diff touches their crate."""

    def test_the_programs_of_a_touched_crate_are_built(self):
        self.assertEqual(cs.programs({"al-sema"}), cs.OWN)
        vm, run = cs.programs({"al-vm"}), cs.programs({"al-testrun"})
        self.assertIn(("al-vm", "language"), vm)
        self.assertIn(("al-testrun", "suite"), vm)  # a change of the VM turns the runner's suite red too
        self.assertIn(("al-testrun", "suite"), run)
        self.assertNotIn(("al-vm", "language"), run)
        want = {p: ({"a::one"}, set()) for p in vm}
        cmd = cs.build_command(want, {"al-vm"})
        self.assertEqual([cmd[i + 1] for i, a in enumerate(cmd) if a == "-p"], ["al-test-cli", "al-testrun", "al-vm"])
        self.assertIn("language", cmd)
        self.assertEqual(cmd.count("suite"), 1)

    def test_every_test_program_of_al_vm_is_listed(self):
        tests = os.path.join(HERE, "..", "..", "crates", "al-vm", "tests")
        found = {os.path.splitext(n)[0] for n in os.listdir(tests)
                 if n.endswith(".rs") or os.path.exists(os.path.join(tests, n, "main.rs"))}
        self.assertEqual({t for p, t in cs.programs({"al-vm"}) if p == "al-vm"}, found | {"lib"})

    def test_every_unit_test_of_al_builtins_runs_when_the_crate_changed(self):
        # The map does not measure them yet, so no ranking can select them.
        entry = ("al-builtins", "lib")
        self.assertIn(entry, cs.programs({"al-builtins"}))
        self.assertEqual(cs.wanted(None, [], {"tests": set(), "crates": {"al-builtins"}})[entry], (set(), {""}))
        self.assertNotIn(entry, cs.wanted(None, [], {"tests": set(), "crates": {"al-vm"}}))


class Programs(unittest.TestCase):
    """Which programs of a selection are built, which run only when already built, and which tests of one run."""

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
        self.assertEqual(ch["full"], {"crates/a/Cargo.toml"})
        self.assertEqual(ch["tests"], {("a", "suite", "new_case::")})
        self.assertEqual(ch["crates"], {"a"})


class Repo(unittest.TestCase):
    """A small repository: a base commit, then one commit with the files of a case."""

    BASE = {
        "crates/a/src/x.rs": 'fn text() -> String {\n    format!(\n        "one {}\\\n         two",\n        1\n    )\n}\n',
        "crates/a/src/table.rs": 'const T: &str = include_str!(\n    "../data/table.txt"\n);\n',
        "crates/a/data/table.txt": "1\n",
        "crates/al-test-cli/tests/suite/tool_test.rs": 'fn t() { root().join("tools/outer.sh"); }\n',
        "crates/al-test-cli/tests/suite/fixture_test.rs": 'const F: &str = include_str!("../fixtures/kind/f.al");\n',
        "crates/al-test-cli/tests/fixtures/kind/f.al": "a\n",
        "tools/outer.sh": "python3 tools/inner.py\n",
        "tools/inner.py": "pass\n",
        "crates/al-test-cli/tests/suite/space_test.rs": 'const F: &str = include_str!("../fixtures/my case.al");\nconst D: &str = "docs/my case.md";\n',
        "crates/al-test-cli/tests/fixtures/my case.al": "a\n",
        "docs/my case.md": "a\n",
        "crates/al-test-cli/tests/suite/join_test.rs": 'fn t() { root().join("docs").join("joined.md"); root().join("fixtures").join("walked"); }\n',
        "crates/al-test-cli/tests/fixtures/walked/one.al": "a\n",
    }

    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.repo = self.dir.name
        git(self.repo, "init", "-q")
        self.commit(self.BASE)

    def tearDown(self):
        self.dir.cleanup()

    def commit(self, files):
        for name, text in files.items():
            path = os.path.join(self.repo, name)
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, "wb") as f:
                f.write(text if isinstance(text, bytes) else text.encode())
        git(self.repo, "add", ".")
        git(self.repo, "commit", "-qm", "c")

    def changed(self, files):
        self.commit(files)
        return cs.changed(self.repo, "HEAD~1", "HEAD")

    def modules(self, ch):
        return {prefix[:-2] for _p, target, prefix in ch["tests"] if target == "suite"}


class StringLines(Repo):
    def test_a_line_that_holds_only_a_string_selects_its_function(self):
        src = self.BASE["crates/a/src/x.rs"]
        for old, new in (("one {}", "uno {}"), ("         two", "         dos")):
            ch = self.changed({"crates/a/src/x.rs": src.replace(old, new)})
            self.assertEqual(ch["fns"], {("crates/a/src/x.rs", "text")}, new)

    def test_a_comment_line_still_selects_nothing(self):
        ch = self.changed({"crates/a/src/x.rs": self.BASE["crates/a/src/x.rs"].replace("    format!(\n", "    // why\n    format!(\n")})
        self.assertEqual((ch["fns"], ch["files"]), (set(), set()))


class NonRustFiles(Repo):
    def test_data_that_a_source_includes_selects_that_source(self):
        ch = self.changed({"crates/a/data/table.txt": "2\n"})
        self.assertEqual((ch["files"], ch["unknown"]), ({"crates/a/src/table.rs"}, []))

    def test_a_binary_file_is_seen(self):
        ch = self.changed({"crates/a/data/blob.bin": b"\0\1"})
        self.assertEqual(ch["unknown"], ["crates/a/data/blob.bin"])

    def test_a_name_with_a_space_keeps_its_name(self):
        self.commit({"docs/a b.md": "x\n"})
        self.assertEqual(self.changed({"docs/a b.md": "y\n"})["other"], ["docs/a b.md"])

    def test_a_fixture_selects_the_module_that_reads_it(self):
        ch = self.changed({"crates/al-test-cli/tests/fixtures/kind/f.al": "b\n"})
        self.assertIn("fixture_test", self.modules(ch))
        self.assertEqual(ch["unknown"], [])

    def test_a_script_selects_the_module_that_runs_it_also_through_another_script(self):
        for name in ("tools/outer.sh", "tools/inner.py"):
            ch = self.changed({name: "echo changed " + name + "\n" + ("python3 tools/inner.py\n" if name.endswith("sh") else "")})
            self.assertIn("tool_test", self.modules(ch), name)

    def test_a_workflow_selects_the_workflow_text_modules(self):
        ch = self.changed({".github/workflows/ci.yml": "on: push\n"})
        self.assertLessEqual({"ci_strict_order", "no_workflow_pushes_main"}, self.modules(ch))
        self.assertEqual(ch["unknown"], [])

    def test_prose_selects_only_the_modules_that_read_every_file(self):
        ch = self.changed({"docs/adr/001-x.md": "x\n"})
        self.assertEqual((self.modules(ch), ch["unknown"]), (set(), []))

    def test_a_file_no_rule_covers_needs_the_whole_suite(self):
        self.assertEqual(self.changed({"release/pack.cfg": "x\n"})["unknown"], ["release/pack.cfg"])


    def test_a_fixture_name_with_a_space_selects_its_reader(self):
        ch = self.changed({"crates/al-test-cli/tests/fixtures/my case.al": "b\n"})
        self.assertEqual((self.modules(ch), ch["unknown"]), ({"space_test"}, []))

    def test_a_named_reader_counts_beside_the_broad_docs_row(self):
        self.assertIn("space_test", self.modules(self.changed({"docs/my case.md": "b\n"})))
        self.assertIn("join_test", self.modules(self.changed({"docs/joined.md": "b\n"})))

    def test_a_source_that_only_holds_the_name_of_a_file_is_not_its_reader(self):
        self.commit({"crates/a/src/loader.rs": 'const MANIFEST: &str = "app.json";\n'})
        ch = self.changed({"tests/neighbors/t/app.json": "{}\n"})
        self.assertEqual((ch["files"], ch["unknown"]), (set(), []))

    def test_a_new_file_in_a_fixture_folder_that_is_read_by_name_selects_the_reader(self):
        ch = self.changed({"crates/al-test-cli/tests/fixtures/walked/two.al": "b\n"})
        self.assertEqual((self.modules(ch), ch["unknown"]), ({"join_test"}, []))

    def test_a_renamed_fixture_that_nothing_names_needs_the_whole_suite(self):
        git(self.repo, "mv", "crates/al-test-cli/tests/fixtures/kind/f.al", "crates/al-test-cli/tests/fixtures/kind/g.al")
        ch = self.changed({})
        self.assertEqual(ch["unknown"], ["crates/al-test-cli/tests/fixtures/kind/g.al"])
        self.assertIn("fixture_test", self.modules(ch))  # the old name is still read

    def test_a_rust_fixture_is_a_file_that_is_read(self):
        ch = self.changed({"crates/al-test-cli/tests/fixtures/scan/x.rs": "static A: u8 = 0;\n"})
        self.assertEqual(ch["unknown"], ["crates/al-test-cli/tests/fixtures/scan/x.rs"])


class SuiteFiles(Repo):
    def test_the_module_guard_always_runs(self):
        self.assertIn(("al-test-cli", "suite", "every_file_of_the_suite_is_a_module"), cs.ALWAYS)

    def test_a_deleted_suite_file_wants_no_tests_of_its_own(self):
        git(self.repo, "rm", "-q", "crates/al-test-cli/tests/suite/tool_test.rs")
        self.assertNotIn("tool_test", self.modules(self.changed({})))

    def test_a_wanted_module_that_lists_no_test_is_named_and_the_rest_runs(self):
        exe = os.path.join(self.repo, "fake")
        ran = os.path.join(self.repo, "ran")
        write(exe, '#!/bin/sh\nif [ "$1" = --list ]; then echo "citations::c: test"; else touch "%s"; fi\n' % ran)
        os.chmod(exe, 0o755)
        os.makedirs(os.path.join(self.repo, "crates/al-test-cli"), exist_ok=True)
        line = ('{"reason":"compiler-artifact","package_id":"path+file:///r/crates/al-test-cli#0.1.0","executable":"%s",'
                '"target":{"kind":["test"],"name":"suite"},"profile":{"test":true}}' % exe)
        with mock.patch.object(cs, "build_command", lambda want: ["printf", "%s\\n", line]):
            want = {("al-test-cli", "suite"): (set(), {"citations::", "orphan::"})}
            with contextlib.redirect_stdout(io.StringIO()) as out:
                self.assertEqual(cs.run_selection(self.repo, want), 0)
            self.assertTrue(os.path.exists(ran))
            self.assertIn("not covered by the selection, left to CI: al-test-cli suite orphan::", out.getvalue())


class NoSelection(Repo):
    """Every failed command and every incomplete map ends in exit 3."""

    def map(self, targets=cs.OWN, syms=("s",), **stored):
        path = os.path.join(self.repo, "..", os.path.basename(self.repo) + ".sqlite")
        self.addCleanup(lambda: os.path.exists(path) and os.remove(path))
        db = cm.open_db(path)
        index = {"s": ("crates/a/src/x.rs", "text")}
        for pkg, target in targets:
            cm.store(db, pkg, target, [("t", 1.0, set(syms), 0, 0)], index, {}, **stored)
        db.close()
        return path

    def usable(self, *args, mode="--usable"):
        p = subprocess.run([sys.executable, os.path.join(HERE, "..", "coverage_select.py"), mode, *args],
                           cwd=self.repo, capture_output=True, text=True)
        return p.returncode, p.stdout.strip().splitlines()

    def test_a_complete_map_and_a_known_diff_are_usable(self):
        self.assertEqual(self.usable("--base", "HEAD", "--map", self.map()), (0, []))

    def test_a_bad_base_or_a_bad_map_exit_3_with_one_line(self):
        good = self.map()
        cases = [("--base", "no-such-rev", "--map", good), ("--base", "HEAD", "--map", good + ".none"),
                 ("--base", "HEAD", "--map", os.path.join(self.repo, "crates/a/src/x.rs"))]
        for args in cases:
            rc, out = self.usable(*args)
            self.assertEqual((rc, len(out)), (3, 1), (args, out))

    def test_a_map_without_a_program_or_without_functions_exits_3(self):
        for path in (self.map(targets=cs.OWN[:1]), ):
            self.assertEqual(self.usable("--base", "HEAD", "--map", path)[0], 3)
        os.remove(path)
        db = cm.open_db(path)
        db.executemany("insert into test(pkg,target,name,secs,rc) values(?,?,'t',1,0)", cs.OWN)
        db.commit()
        db.close()
        self.assertEqual(self.usable("--base", "HEAD", "--map", path)[0], 3)

    def gap(self, *args):
        """The exit code and the "not covered" lines of a selection (without --run)."""
        rc, out = self.usable(*args, mode="--budget-rust=30")
        return rc, [ln for ln in out if "not covered by the selection, left to CI: " in ln]

    def test_a_target_with_a_hole_is_named_and_the_selection_still_applies(self):
        unread = [("t", 1.0, {"s"}, 0, 0), ("u", 1.0, {"s"}, 0, 1)]
        not_ok = [("t", 1.0, {"s"}, 0, 0), ("u", 1.0, {"s"}, -1, 0)]
        unmapped = [("t", 1.0, {"s"}, 0, 0), ("u", 1.0, set(), 0, 0)]
        trial = [("t", 1.0, {"s"}, 0, 0)]
        for rows in (unread, not_ok, unmapped, trial):
            path = self.map()
            db = cm.open_db(path)
            cm.store(db, *cs.OWN[1], rows, {"s": ("crates/a/src/x.rs", "text")}, {}, listed=2)
            db.close()
            rc, lines = self.gap("--base", "HEAD", "--map", path)
            self.assertEqual((rc, len(lines)), (0, 1), rows)
            self.assertIn("al-test-cli suite", lines[0])
            os.remove(path)

    def test_a_map_of_the_old_format_exits_3(self):
        path = self.map()
        db = cm.open_db(path)
        db.execute("delete from meta where k like 'target:%'")
        db.commit()
        db.close()
        self.assertEqual(self.usable("--base", "HEAD", "--map", path)[0], 3)

    def test_a_file_the_selection_cannot_follow_is_named_and_left_to_ci(self):
        good = self.map()
        for file, text in (("crates/a/src/types.rs", "pub const N: u8 = 1;\n"), ("crates/a/src/new.rs", "fn n() {}\n"),
                           ("crates/a/src/new_tests.rs", "#[test]\nfn t() {}\n"), ("release/pack.cfg", "x\n"),
                           ("crates/a/Cargo.toml", "[package]\n")):
            self.commit({file: text})
            rc, lines = self.gap("--base", "HEAD~1", "--map", good)
            self.assertEqual((rc, len(lines)), (0, 1), file)
            self.assertIn(file, lines[0])

    def test_a_change_in_mapped_code_names_no_gap(self):
        good = self.map()
        self.commit({"crates/a/src/x.rs": self.BASE["crates/a/src/x.rs"] + "fn added() {}\n",
                     "crates/al-test-cli/tests/suite/orphan.rs": "const N: u8 = 1;\n"})
        self.assertEqual(self.gap("--base", "HEAD~1", "--map", good), (0, []))

    def test_a_program_that_cannot_list_its_tests_exits_3(self):
        exe = os.path.join(self.repo, "broken")
        write(exe, "#!/bin/sh\nexit 9\n")
        os.chmod(exe, 0o755)
        os.makedirs(os.path.join(self.repo, "crates/al-test-cli"), exist_ok=True)
        line = ('{"reason":"compiler-artifact","package_id":"path+file:///r/crates/al-test-cli#0.1.0","executable":"%s",'
                '"target":{"kind":["test"],"name":"suite"},"profile":{"test":true}}' % exe)
        with mock.patch.object(cs, "build_command", lambda want: ["printf", "%s\\n", line]):
            self.assertEqual(cs.run_selection(self.repo, {("al-test-cli", "suite"): (set(), {""})}), 3)
        with mock.patch.object(cs, "build_command", lambda want: ["false"]):
            self.assertEqual(cs.run_selection(self.repo, {("al-test-cli", "suite"): (set(), {""})}), 3)


class MapBuild(unittest.TestCase):
    def test_a_trial_never_writes_the_regular_map(self):
        self.assertEqual(cm.out_path(cs.MAP, 0), cs.MAP)
        for path in (cs.MAP, "/x/map.sqlite.new"):
            self.assertNotIn(cm.out_path(path, 5), (path, cs.MAP))

    def test_a_profile_that_cannot_be_read_is_counted(self):
        with tempfile.TemporaryDirectory() as d, mock.patch.object(cm, "SHM", d):
            cmd = ["sh", "-c", 'echo broken >"$(dirname "$LLVM_PROFILE_FILE")/1.profraw"']
            self.assertEqual(cm.run_unit(cmd, "u", d, 60)[3], 1)

    def test_ignored_tests_are_not_counted_as_listed(self):
        with tempfile.TemporaryDirectory() as d:
            exe = os.path.join(d, "fake")
            write(exe, '#!/bin/sh\ncase "$*" in *--ignored*) echo "b: test";; *) printf "a: test\\nb: test\\n";; esac\n')
            os.chmod(exe, 0o755)
            self.assertEqual(cm.test_names(exe), ["a"])

    def test_a_result_without_symbols_is_not_stored(self):
        with tempfile.TemporaryDirectory() as d:
            db = cm.open_db(os.path.join(d, "m.sqlite"))
            with self.assertRaises(RuntimeError):
                cm.store(db, "al-test-cli", "suite", [("t", 1.0, set(), 0, 0)], {}, {})
            db.close()

    def test_a_failed_llvm_command_fails_the_build(self):
        with tempfile.TemporaryDirectory() as d, mock.patch.object(cm, "SHM", d), self.assertRaises(RuntimeError):
            cm.symbol_index(sys.executable, os.path.join(d, "none.profraw"), d, {})

    def test_a_failed_build_keeps_the_old_map(self):
        with tempfile.TemporaryDirectory() as d:
            path, lines = os.path.join(d, "m.sqlite"), os.path.join(d, "build.json")
            cm.open_db(path).close()
            write(lines, "")
            with open(path, "rb") as f:
                old = f.read()
            p = subprocess.run([sys.executable, os.path.join(HERE, "..", "coverage_map.py"), lines, "--map", path], capture_output=True)
            self.assertNotEqual(p.returncode, 0)
            with open(path, "rb") as f:
                self.assertEqual(f.read(), old)


class RefusalTexts(Repo):
    """A test that names a text which the diff changes, or whose condition it changes, runs outside the budget."""

    SRC = 'fn gate(x: u8) -> R {\n    if x > 1 {\n        return no("a shape that no probe has measured yet: {x}");\n    }\n    ok()\n}\n' \
        'fn other() -> R {\n    no("another refusal that the diff does not touch")\n}\n'
    TESTS = 'const WHY: &str = "no probe has measured yet";\n\nfn refused(why: &str) {}\n\n' \
        '#[test]\nfn by_const() {\n    refused(WHY);\n}\n\n' \
        '#[test]\nfn by_text() {\n    refused("a shape that no probe has measured yet: 2");\n}\n\n' \
        '#[test]\nfn another() {\n    refused("another refusal that the diff does not touch");\n}\n'

    def named(self, new_src):
        self.commit({"crates/al-vm/src/gate.rs": self.SRC, "crates/al-vm/tests/language/shapes.rs": self.TESTS})
        return self.named_after("crates/al-vm/src/gate.rs", new_src)

    def named_after(self, name, new_src):
        self.commit({name: new_src})
        return {n for p, t, n in cs.changed(self.repo, "HEAD~1", "HEAD")["named"] if (p, t) == ("al-vm", "language")}

    def test_a_changed_condition_selects_the_tests_that_name_its_refusal(self):
        self.assertEqual(self.named(self.SRC.replace("x > 1", "x > 2")), {"shapes::by_const", "shapes::by_text"})

    def test_a_removed_refusal_selects_the_tests_that_name_it(self):
        gone = 'fn gate(x: u8) -> R {\n    ok()\n}\n' + self.SRC[self.SRC.index("fn other"):]
        self.assertEqual(self.named(gone), {"shapes::by_const", "shapes::by_text"})

    def test_a_string_far_from_the_changed_line_is_not_a_changed_text(self):
        src = "fn f() {\n    a(\"a refusal text far from the change\");\n" + "    step();\n" * 30 + "    last(1);\n}\n"
        fns, last = cs.rust_fns(src), len(src.splitlines()) - 1
        self.assertEqual(cs.changed_texts(src, fns, {last}), set())
        self.assertEqual(cs.changed_texts(src, fns, {3}), {"a refusal text far from the change"})

    def test_a_text_that_goes_on_over_lines_is_one_text(self):
        src = 'fn gate() -> R {\n    no("a refusal text that goes \\\n        over two source lines")\n}\n'
        test = '#[test]\nfn wrapped() {\n    refused("that goes over \\\n              two source lines");\n}\n' \
            '#[test]\nfn whole() {\n    refused("a refusal text that goes over two source lines");\n}\n'
        self.commit({"crates/al-vm/src/gate.rs": src, "crates/al-vm/tests/language/shapes.rs": test})
        self.assertEqual(self.named_after("crates/al-vm/src/gate.rs", src.replace("-> R", "-> Q")),
                         {"shapes::wrapped", "shapes::whole"})

    def test_an_escaped_backslash_at_a_line_end_is_no_continuation(self):
        code = cs.part(cs.literal_lines('a("twenty characters and more \\\\\n second line");'))
        self.assertEqual(cs.named_in(code), {"twenty characters and more \\\\"})

    def test_a_changed_line_of_a_constant_takes_the_whole_item(self):
        src = 'const WHY: &str =\n    "a constant refusal text \\\n     that wraps to line three";\n'
        self.assertEqual(cs.changed_texts(src, [], {3}), {"a constant refusal text that wraps to line three"})
        src = 'static LIST: &[&str] = &[\n    "the first entry of this list",\n' + "    //\n" * 30 + '    "the last",\n];\n'
        self.assertEqual(cs.changed_texts(src, [], {33}), {"the first entry of this list"})

    def test_the_unit_tests_under_src_are_searched(self):
        lib = 'const WHY: &str = "no probe has measured yet";\n' + self.SRC + \
            '#[cfg(test)]\nmod tests {\n    fn helper() {\n        refused(super::WHY);\n    }\n' \
            '    #[test]\n    fn through_a_helper() {\n        helper();\n    }\n' \
            '    #[test]\n    fn calls_the_code_only() {\n        super::gate(2);\n    }\n}\n' \
            '#[cfg(test)]\n#[path = "gate_more.rs"]\nmod more_tests;\n'
        more = '#[test]\nfn by_path() {\n    refused("no probe has measured yet");\n}\n'
        self.commit({"crates/al-vm/src/exec/gate.rs": lib, "crates/al-vm/src/exec/gate_more.rs": more})
        self.commit({"crates/al-vm/src/exec/gate.rs": lib.replace("x > 1", "x > 2")})
        named = cs.changed(self.repo, "HEAD~1", "HEAD")["named"]
        self.assertEqual(named, {("al-vm", "lib", "exec::gate::tests::through_a_helper"),
                                 ("al-vm", "lib", "exec::gate::more_tests::by_path")})

    def test_a_test_of_an_inline_module_of_a_test_file_has_the_module_in_its_name(self):
        test = 'mod inner {\n    mod deeper {\n        #[test]\n        fn nested() {\n' \
            '            refused("no probe has measured yet");\n        }\n    }\n}\n'
        self.commit({"crates/al-vm/src/gate.rs": self.SRC, "crates/al-vm/tests/language/shapes.rs": test})
        self.assertEqual(self.named_after("crates/al-vm/src/gate.rs", self.SRC.replace("x > 1", "x > 2")),
                         {"shapes::inner::deeper::nested"})

    def test_a_picked_name_that_no_program_lists_is_named(self):
        exe = os.path.join(self.repo, "fake")
        write(exe, '#!/bin/sh\nif [ "$1" = --list ]; then echo "a::one: test"; fi\n')
        os.chmod(exe, 0o755)
        os.makedirs(os.path.join(self.repo, "crates/al-test-cli"), exist_ok=True)
        line = ('{"reason":"compiler-artifact","package_id":"path+file:///r/crates/al-test-cli#0.1.0","executable":"%s",'
                '"target":{"kind":["test"],"name":"suite"},"profile":{"test":true}}' % exe)
        with mock.patch.object(cs, "build_command", lambda want: ["printf", "%s\\n", line]):
            with contextlib.redirect_stdout(io.StringIO()) as out:
                cs.run_selection(self.repo, {("al-test-cli", "suite"): ({"a::one", "b::gone"}, set())})
        self.assertIn("left to CI: al-test-cli suite b::gone (lists no test)", out.getvalue())

    def test_a_program_of_a_touched_crate_is_ranked_with_its_own_budget(self):
        with tempfile.TemporaryDirectory() as d:
            db = cm.open_db(os.path.join(d, "m.sqlite"))
            index = {"rare": ("crates/al-vm/src/x.rs", "rare"), "c": ("crates/al-vm/src/x.rs", "common")}
            for pkg, target in (("al-test-cli", "suite"), ("al-vm", "language")):
                res = [("hit", 5.0, {"rare"}, 0, 0)] + [(f"t{i}", 1.0, {"c"}, 0, 0) for i in range(4)]
                cm.store(db, pkg, target, res, index, {"jobs_rust": 1})
            db.close()
            mp = cs.Map(os.path.join(d, "m.sqlite"))
            ch = {"fns": {("crates/al-vm/src/x.rs", "rare")}, "files": set(), "tests": set()}
            chosen = lambda crates: sorted(mp.tests[t][0] for _s, t in cs.select(mp, dict(ch, crates=crates), 5)[0])
            self.assertEqual(chosen(set()), ["al-test-cli"])
            self.assertEqual(chosen({"al-vm"}), ["al-test-cli", "al-vm"])
            mp.db.close()


if __name__ == "__main__":
    unittest.main()
