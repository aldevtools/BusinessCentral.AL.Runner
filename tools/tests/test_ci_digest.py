#!/usr/bin/env python3
"""Test of tools/ci-digest.py on saved logs (tools/tests/fixtures/ci-digest-*.log): python3 tools/tests/test_ci_digest.py"""
import importlib.util
import json
import os
import subprocess
import sys
import unittest
from unittest import mock

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.join(HERE, "..", "ci-digest.py")
spec = importlib.util.spec_from_file_location("ci_digest", TOOL)
cd = importlib.util.module_from_spec(spec)
sys.path.insert(0, os.path.join(HERE, ".."))
spec.loader.exec_module(cd)


def fixture(name):
    with open(os.path.join(HERE, "fixtures", name), encoding="utf-8") as f:
        return f.read()


class T(unittest.TestCase):
    def test_bc_publish_keeps_the_http_status_and_drops_config_and_warnings(self):
        lines, _, _ = cd.digest_lines(fixture("ci-digest-bc-publish-422.log"))
        text = "\n".join(lines)
        self.assertIn("HTTP 422 after 0s", text)
        self.assertIn("##[error]Process completed with exit code 1.", text)
        for noise in ("publish_timeout", "AL0640", "AL0603", "already deployed", "Failed request", "timeout is"):
            self.assertNotIn(noise, text)
        self.assertEqual(cd.guess_class(lines)[0], "test failure")

    def test_repeated_line_is_shown_once_with_its_count(self):
        lines, _, _ = cd.digest_lines(fixture("ci-digest-bc-publish-422.log"))
        self.assertEqual(sum("20 passed, 10 failed, 0 skipped, 0 codeunit" in l for l in lines), 1)
        self.assertTrue(any(l.endswith("(x2)") for l in lines))

    def test_rust_failure_lists_test_names_and_the_assertion(self):
        lines, tests, _ = cd.digest_lines(fixture("ci-digest-rust-test.log"))
        self.assertEqual(tests, ["suite::record_filter_roundtrip", "suite::second"])
        text = "\n".join(lines)
        self.assertIn("panicked at crates/al-test-cli/tests/suite/record.rs:42:9", text)
        self.assertIn('left: "1..5"', text)

    def test_infra_class(self):
        lines, _, _ = cd.digest_lines(fixture("ci-digest-infra.log"))
        self.assertEqual(cd.guess_class(lines)[0], "infra")

    def test_exit_code_alone_gets_its_step_and_the_line_before(self):
        lines, _, _ = cd.digest_lines(fixture("ci-digest-apt-step.log"))
        text = "\n".join(lines)
        self.assertIn("has no installation candidate", text)
        self.assertIn("step: Run if [ ! -e /usr/share/zoneinfo/X ]", text)
        self.assertNotIn("CARGO_HOME", text)
        self.assertEqual(cd.guess_class(lines)[0], "infra")

    def test_conflict_class_from_the_pull_request(self):
        self.assertEqual(cd.guess_class(["x"], "failure", conflicting=True)[0], "conflict")

    def test_cap_keeps_the_last_error(self):
        log = "".join(f"j\ts\t2026-12-10T10:00:00.0000000Z error: problem number {'x' * i}\n" for i in range(200))
        log += "j\ts\t2026-12-10T10:00:01.0000000Z ##[error]the last one\n"
        lines, _, omitted = cd.digest_lines(log, 60)
        self.assertEqual(len(lines), 61)
        self.assertGreater(omitted, 100)
        self.assertEqual(lines[-1], "##[error]the last one")

    def job_log_while_the_run_goes_on(self, api_error=None):
        """job_log with a gh that refuses `run view --log-failed` as for an unfinished run; the API answers."""
        steps = [("Run cargo clippy --all-targets -- -D warnings", "success", "07:07:56", "07:09:23"),
                 ("Tests (debug, binaries side by side)", "failure", "07:11:14", "07:29:16"),
                 ("Doc tests", "skipped", "07:29:16", "07:29:16")]
        job = {"name": "test", "steps": [{"name": n, "conclusion": c, "started_at": f"2026-12-23T{a}Z",
                                          "completed_at": f"2026-12-23T{b}Z"} for n, c, a, b in steps]}

        def fake(args, ttl=0):
            if args[0] == "run":
                raise RuntimeError("run 7 is still in progress; logs will be available when it is complete")
            if args[-1].endswith("/logs"):
                self.assertIn("--allow-escape-sequences", args)
                if api_error:
                    raise RuntimeError(api_error)
                return fixture("ci-digest-job-api.log")
            return json.dumps(job)

        with mock.patch.object(cd.gh_util, "gh", fake):
            return cd.job_log("o/n", 5, "failure")

    def test_unfinished_run_reads_the_job_log_from_the_api_cut_to_the_failed_step(self):
        log = self.job_log_while_the_run_goes_on()
        self.assertNotIn("Current runner version", log)
        self.assertNotIn("cargo clippy", log)
        lines, _, _ = cd.digest_lines(log)
        text = "\n".join(lines)
        self.assertIn("panicked at crates/al-test-cli/tests/suite/last_error_ranges.rs:43:9", text)
        self.assertIn("step: Run tools/run_test_binaries.sh", text)
        for noise in ("\x1b", "2026-12-23T", "UNKNOWN STEP"):
            self.assertNotIn(noise, text)

    def test_unfinished_run_with_a_gh_without_the_option_says_so_in_one_line(self):
        with self.assertRaises(RuntimeError) as e:
            self.job_log_while_the_run_goes_on("unknown flag: --allow-escape-sequences\n\nUsage:  gh api <endpoint>")
        self.assertIn("gh is too old", str(e.exception))
        self.assertNotIn("\n", str(e.exception))

    def test_command_line_file_mode(self):
        out = subprocess.run([sys.executable, TOOL, "--file", os.path.join(HERE, "fixtures", "ci-digest-infra.log")],
                             capture_output=True, text=True)
        self.assertEqual(out.returncode, 0, out.stderr)
        self.assertIn("class (guess): infra", out.stdout)
        self.assertIn("raw 4 lines", out.stdout)


if __name__ == "__main__":
    unittest.main()
