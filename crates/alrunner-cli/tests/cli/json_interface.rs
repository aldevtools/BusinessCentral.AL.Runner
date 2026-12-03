//! The interface the v2 tools use (docs/integrations/alchemist-lethal.md, step 1).

use super::*;

#[test]
fn output_json_without_a_file_is_the_only_thing_on_stdout_and_has_a_row_per_test() {
    let d = tempfile::tempdir().unwrap();
    let app = mixed_app(d.path());
    let o = alrunner(&["test", app.to_str().unwrap(), "--no-download", "--output-json"]);
    assert_eq!(code(&o), 1, "{}", text(&o));
    // The report is on stderr, the document alone on stdout, starting with `{` in column 0.
    assert!(String::from_utf8_lossy(&o.stdout).starts_with("{\n"));
    assert!(String::from_utf8_lossy(&o.stderr).contains("Result: FAILED (exit 1)"));
    let v = json_of(&o);
    assert_eq!(
        (
            v["total"].as_u64(),
            v["passed"].as_u64(),
            v["failed"].as_u64(),
            v["errors"].as_u64()
        ),
        (Some(4), Some(2), Some(1), Some(1))
    );
    assert_eq!((v["skipped"].as_u64(), v["exitCode"].as_u64()), (Some(0), Some(1)));
    assert_eq!(row(&v, "Codeunit50100.Passes")["status"], "pass");
    let fails = row(&v, "Codeunit50100.Fails");
    assert_eq!(
        (fails["status"].as_str(), fails["message"].as_str()),
        (Some("fail"), Some("boom 5"))
    );
    assert!(
        fails["stackTrace"].as_str().is_some_and(|s| s.contains("Fails")),
        "{fails}"
    );
    let refused = row(&v, "Codeunit50100.Refused");
    assert_eq!(refused["status"], "error");
    assert!(
        refused["message"]
            .as_str()
            .is_some_and(|m| m.starts_with("NotRun: out-of-scope: ")),
        "{refused}"
    );
    assert_eq!(refused["notRun"], true);
}

#[test]
fn output_json_with_a_file_keeps_the_report_on_stdout() {
    let d = tempfile::tempdir().unwrap();
    let app = mixed_app(d.path());
    let out = d.path().join("r/out.json");
    let o = alrunner(&[
        "test",
        app.to_str().unwrap(),
        "--no-download",
        "--output-json",
        out.to_str().unwrap(),
    ]);
    assert_eq!(code(&o), 1, "{}", text(&o));
    assert!(String::from_utf8_lossy(&o.stdout).contains("Result: FAILED (exit 1)"));
    let v: serde_json::Value = serde_json::from_str(&std::fs::read_to_string(&out).unwrap()).unwrap();
    assert_eq!(v["total"], 4);
}

#[test]
fn a_qualified_test_name_selects_one_test_and_exclude_test_removes_tests() {
    let d = tempfile::tempdir().unwrap();
    let app = mixed_app(d.path());
    let a = app.to_str().unwrap();
    let run = |extra: &[&str]| {
        let mut args = vec!["test", a, "--no-download", "--output-json"];
        args.extend_from_slice(extra);
        alrunner(&args)
    };
    let o = run(&["--test", "Codeunit50100.Passes"]);
    assert_eq!(code(&o), 0, "{}", text(&o));
    let v = json_of(&o);
    assert_eq!(v["total"], 1);
    assert_eq!(row(&v, "Codeunit50100.Passes")["status"], "pass");
    // The qualified name is matched in any case; a sibling of another codeunit with the same method name is not picked.
    let o = run(&["--test", "codeunit50101.alsopasses"]);
    assert_eq!(json_of(&o)["total"], 1);
    // Nothing matches: exit 6.
    assert_eq!(code(&run(&["--test", "Codeunit50100.AlsoPasses"])), 6);
    // --test-exact.
    let v = json_of(&run(&["--test-exact", "Passes"]));
    assert_eq!(v["total"], 1);
    // --exclude-test leaves out whole qualified names and wins over the selection.
    let o = run(&[
        "--exclude-test",
        "Codeunit50100.Fails",
        "--exclude-test",
        "Codeunit50100.Refused",
    ]);
    assert_eq!(code(&o), 0, "{}", text(&o));
    assert_eq!(json_of(&o)["total"], 2);
    assert_eq!(
        code(&run(&[
            "--test",
            "Codeunit50100.Passes",
            "--exclude-test",
            "Codeunit50100.Passes"
        ])),
        6
    );
}

/// Issue 8059: `--exclude-test-exact NAME` leaves out the test whose method name or qualified name is exactly NAME, in any
/// case; `--exclude-test` with the same text also leaves out every test whose name contains it.
#[test]
fn exclude_test_exact_leaves_out_only_the_test_named() {
    let d = tempfile::tempdir().unwrap();
    let app = mixed_app(d.path());
    let a = app.to_str().unwrap();
    let total = |extra: &[&str]| {
        let mut args = vec!["test", a, "--no-download", "--output-json"];
        args.extend_from_slice(extra);
        json_of(&alrunner(&args))["total"].as_u64().unwrap()
    };
    // The substring form: `Passes` is also in `AlsoPasses`.
    assert_eq!(total(&["--exclude-test", "Passes"]), 2);
    // The exact form: the method name, in any case, or the whole qualified name.
    assert_eq!(total(&["--exclude-test-exact", "Passes"]), 3);
    assert_eq!(total(&["--exclude-test-exact", "passes"]), 3);
    assert_eq!(total(&["--exclude-test-exact", "codeunit50100.passes"]), 3);
    // A part of a name matches nothing; the form is repeatable.
    assert_eq!(total(&["--exclude-test-exact", "Pass"]), 4);
    assert_eq!(
        total(&["--exclude-test-exact", "Passes", "--exclude-test-exact", "Fails"]),
        2
    );
    // It wins over a selecting option, as `--exclude-test` does.
    assert_eq!(
        code(&alrunner(&[
            "test",
            a,
            "--no-download",
            "--test-exact",
            "Codeunit50100.Passes",
            "--exclude-test-exact",
            "Codeunit50100.Passes"
        ])),
        6
    );
}

const ISO: &str = r#"
table 50300 "Iso Row" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
codeunit 50300 "Iso Tests"
{
    Subtype = Test;

    [Test]
    procedure A_Inserts()
    var
        R: Record "Iso Row";
    begin
        R.Id := 1;
        R.Insert();
    end;

    [Test]
    procedure B_SeesTheRow()
    var
        R: Record "Iso Row";
    begin
        if R.Count() <> 0 then
            Error('kept');
    end;
}
"#;

#[test]
fn isolation_decides_whether_the_database_is_rolled_back_between_the_tests_of_a_codeunit() {
    let d = tempfile::tempdir().unwrap();
    let app = d.path().join("iso");
    write(
        &app,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000000003", "Iso", &[]),
    );
    write(&app, "T.al", ISO);
    let a = app.to_str().unwrap();
    let run = |extra: &[&str]| {
        let mut args = vec!["test", a, "--no-download", "--no-test-data", "--output-json"];
        args.extend_from_slice(extra);
        alrunner(&args)
    };
    // The default, Codeunit isolation: the second test sees the first one's row.
    let o = run(&[]);
    assert_eq!(code(&o), 1, "{}", text(&o));
    assert_eq!(row(&json_of(&o), "Codeunit50300.B_SeesTheRow")["message"], "kept");
    // test (and its v2 and BC spellings): the database goes back after every test.
    for mode in ["test", "function", "method"] {
        let o = run(&["--isolation", mode]);
        assert_eq!(code(&o), 0, "{mode}: {}", text(&o));
        assert_eq!(json_of(&o)["passed"], 2);
    }
    // disabled: the passing test's row stays for the next test, as under a runner with TestIsolation = Disabled
    // (corpus PR 735, IsolProbeWriter.Codeunit.al W3 under runner 61304).
    let o = run(&["--isolation", "disabled"]);
    assert_eq!(code(&o), 1, "{}", text(&o));
    assert_eq!(row(&json_of(&o), "Codeunit50300.B_SeesTheRow")["message"], "kept");
    assert_eq!(row(&json_of(&o), "Codeunit50300.A_Inserts")["status"], "pass");
    assert_eq!(code(&run(&["--isolation", "nope"])), 2);
}

/// A test that reports the time of day it reads, the way `Any.SetDefaultSeed` and `LibraryRandom.Init` seed the random
/// generator from it (`Randomize(Time - 000000T)`).
const CLOCK: &str = r#"
codeunit 50310 "Clock Tests"
{
    Subtype = Test;

    [Test]
    procedure ReportsTheTime()
    begin
        Error('%1', Time - 000000T);
    end;
}
"#;

/// Two runs that start at different moments read the same time of day: the run clock starts at 12:34:56.789 UTC of the
/// day (ADR-045 amendments of 2026-10-19 and 2026-11-15), so an outcome that depends on `Time` does not depend on when the run, or the run that kept its
/// install baseline, began. Before, the clock started at the wall time of the first read: `Job Posting.
/// PurchaseOrderFCYWithJob` (Tests-Job, codeunit 136309) seeds `Random` from `Time` in an earlier test of its codeunit
/// and passed or failed depending on which other codeunits were selected (ADR-043 condition 1).
#[test]
fn the_run_clock_starts_at_the_same_time_of_day_in_every_run() {
    let d = tempfile::tempdir().unwrap();
    let app = d.path().join("clock");
    write(
        &app,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000000031", "Clock", &[]),
    );
    write(&app, "T.al", CLOCK);
    let a = app.to_str().unwrap();
    let time = || {
        let o = alrunner(&["test", a, "--no-download", "--no-test-data", "--output-json"]);
        assert_eq!(code(&o), 1, "{}", text(&o));
        row(&json_of(&o), "Codeunit50310.ReportsTheTime")["message"]
            .as_str()
            .expect("a message")
            .to_string()
    };
    let first = time();
    std::thread::sleep(std::time::Duration::from_millis(5));
    let second = time();
    assert_eq!(
        first, second,
        "the time of day a test reads depends on when its run began"
    );
    // The first read of a session is the run clock's start: 12:34:56.789 (in ms after midnight).
    assert_eq!(first.replace(',', ""), "45296789");
}

#[test]
fn define_adds_a_preprocessor_symbol_and_the_v2_flags_are_accepted() {
    let d = tempfile::tempdir().unwrap();
    let app = d.path().join("defs");
    write(
        &app,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000000004", "Defs", &[]),
    );
    write(
        &app,
        "T.al",
        "codeunit 50400 \"Defs\" { Subtype = Test; [Test] procedure Symbol() begin\n#if LETHAL_MUTANT\n Error('mutant');\n#endif\n end; }",
    );
    let a = app.to_str().unwrap();
    assert_eq!(code(&alrunner(&["test", a, "--no-download", "--no-test-data"])), 0);
    let o = alrunner(&[
        "test",
        a,
        "--no-download",
        "--no-test-data",
        "--define",
        "LETHAL_MUTANT",
        "--auto-provision",
        "--test-timeout",
        "30",
    ]);
    assert_eq!(code(&o), 1, "{}", text(&o));
    assert!(text(&o).contains("mutant"), "{}", text(&o));
    // The v2 variable is read; a value that is no number is an error.
    let o = Command::new(env!("CARGO_BIN_EXE_al-runner"))
        .env("ALRUNNER_NO_PATH_NOTE", "1")
        .env("AL_RUNNER_TEST_TIMEOUT_SEC", "soon")
        .args(["test", a, "--no-download", "--no-test-data"])
        .output()
        .unwrap();
    assert_eq!(code(&o), 2, "{}", text(&o));
    assert!(text(&o).contains("AL_RUNNER_TEST_TIMEOUT_SEC"), "{}", text(&o));
}

/// Al-runner issue 5605: `Sleep` does not wait, but the time it asks for, summed over the test, counts toward
/// `--test-timeout`. A test whose Sleeps go past the limit gets the row of a test the CPU limit stopped
/// (`Test exceeded <N>s timeout.`, `notRun: true`, exit code 7); Sleeps that stay under it pass.
#[test]
fn sleep_time_past_the_test_timeout_is_reported_as_a_timeout() {
    let d = tempfile::tempdir().unwrap();
    let app = d.path().join("sleepy");
    write(
        &app,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000000041", "Sleepy", &[]),
    );
    write(
        &app,
        "T.al",
        "codeunit 50410 \"Sleepy\" { Subtype = Test;
            [Test] procedure PollsForEver() var Done: Boolean; begin repeat Sleep(500); until Done; end;
            [Test] procedure LongSleep() begin Sleep(600000); Error('after the sleep'); end;
            [Test] procedure UnderTheLimit() begin Sleep(2000); Sleep(999); end; }",
    );
    let a = app.to_str().unwrap();
    let o = alrunner(&[
        "test",
        a,
        "--no-download",
        "--no-test-data",
        "--test-timeout",
        "3",
        "--output-json",
    ]);
    assert_eq!(code(&o), 7, "{}", text(&o));
    let j = json_of(&o);
    for t in ["PollsForEver", "LongSleep"] {
        let r = row(&j, &format!("Codeunit50410.{t}"));
        assert_eq!(r["message"], "Test exceeded 3s timeout.", "{r}");
        assert_eq!(r["notRun"], true, "{r}");
        // Issue 5793: the Sleep time stopped it, not the real clock. The row says so, and `durationMs` stays the real
        // time the test took (far below the 3 s it names).
        assert_eq!(r["clock"], "virtual", "{r}");
        assert!(r.get("durationMs").map_or(0, |d| d.as_u64().unwrap()) < 3000, "{r}");
    }
    let under = row(&j, "Codeunit50410.UnderTheLimit");
    assert_eq!(under["status"], "pass");
    assert!(under.get("clock").is_none(), "only a stopped test has `clock`: {under}");
    // Sleep does not wait: the real time of the test stays below the 2999 ms its Sleeps ask for. The runner's own time
    // of the test, not the time of the whole process (its compile slows down on a busy machine; issue 9761).
    assert!(under["durationMs"].as_u64().unwrap() < 2999, "Sleep waited: {under}");
}

/// LethAL asked for the summed `Sleep` time of a test as its own field: `sleptMs` on the row of `--output-json` is the
/// time the test's `Sleep` calls asked for (they return at once, so `durationMs` does not hold it). A test without a
/// `Sleep` has no `sleptMs`; a test the Sleep time stopped has the sum that stopped it.
#[test]
fn output_json_has_the_slept_time_of_each_test() {
    let d = tempfile::tempdir().unwrap();
    let app = d.path().join("sleeps");
    write(
        &app,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000000042", "Sleeps", &[]),
    );
    write(
        &app,
        "T.al",
        "codeunit 50411 \"Sleeps\" { Subtype = Test;
            [Test] procedure Twice() begin Sleep(2000); Sleep(999); end;
            [Test] procedure NoSleep() begin end;
            [Test] procedure SleepsThenFails() begin Sleep(40); Error('after the sleep'); end;
            [Test] procedure PastTheLimit() begin Sleep(2500); Sleep(2500); end; }",
    );
    let a = app.to_str().unwrap();
    let o = alrunner(&[
        "test",
        a,
        "--no-download",
        "--no-test-data",
        "--test-timeout",
        "3",
        "--output-json",
    ]);
    let j = json_of(&o);
    assert_eq!(row(&j, "Codeunit50411.Twice")["sleptMs"], 2999, "{j}");
    assert!(row(&j, "Codeunit50411.NoSleep").get("sleptMs").is_none(), "{j}");
    assert_eq!(row(&j, "Codeunit50411.SleepsThenFails")["sleptMs"], 40, "{j}");
    assert_eq!(row(&j, "Codeunit50411.PastTheLimit")["sleptMs"], 5000, "{j}");
}

/// Al-runner issue 9971: a test refused while it ran has `raisedIn` on its `--output-json` row, the stack `--explain`
/// prints (the refusal of `Date2DMY` of an undefined date is pinned in `al-test-cli` `explain_site.rs`); a passing row has none.
#[test]
fn output_json_names_where_a_refused_test_was_refused() {
    let d = tempfile::tempdir().unwrap();
    let dir = d.path().join("refsite");
    write(
        &dir,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000009971", "RefSite", &[]),
    );
    write(
        &dir,
        "src/t.al",
        "codeunit 63100 T\n{\n    Subtype = Test;\n\n    [Test]\n    procedure Passes()\n    begin\n    end;\n\n    [Test]\n    procedure ReadsTheUndefinedDate()\n    var\n        a: Integer; d: Date;\n    begin\n        a := Date2DMY(d, 6);\n    end;\n}\n",
    );
    let o = alrunner(&["test", dir.to_str().unwrap(), "--no-download", "--output-json"]);
    let v = json_of(&o);
    let refused = row(&v, "Codeunit63100.ReadsTheUndefinedDate");
    assert_eq!(refused["notRun"], true, "{v}");
    let raised = refused["raisedIn"]
        .as_array()
        .unwrap_or_else(|| panic!("no raisedIn: {v}"));
    assert_eq!(raised.len(), 1, "{v}");
    assert_eq!(raised[0]["who"], "codeunit 63100 \"T\".ReadsTheUndefinedDate");
    // App name and a path relative to the app: no host path.
    assert_eq!(raised[0]["at"], "RefSite: src/t.al:15:9", "{v}");
    assert!(refused.get("refusedIn").is_none(), "{v}");
    assert!(row(&v, "Codeunit63100.Passes").get("raisedIn").is_none());
}

/// Al-runner issue 9971: a test refused before the run (a lowering reason) has `refusedIn`, the statement the reason came
/// from, and no `raisedIn` (pinned for `--explain` in `al-test-cli` `explain_site.rs`).
#[test]
fn output_json_names_the_routine_a_test_was_refused_in_before_the_run() {
    let d = tempfile::tempdir().unwrap();
    let dir = d.path().join("refsite2");
    write(
        &dir,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000009972", "RefSite", &[]),
    );
    write(
        &dir,
        "src/t.al",
        "codeunit 63101 T\n{\n    Subtype = Test;\n\n    [Test]\n    procedure NeedsAnUnimplementedBuiltin()\n    var\n        v: Text;\n    begin\n        v := Debugger.GetLastErrorText();\n    end;\n}\n",
    );
    let o = alrunner(&["test", dir.to_str().unwrap(), "--no-download", "--output-json"]);
    let v = json_of(&o);
    let refused = row(&v, "Codeunit63101.NeedsAnUnimplementedBuiltin");
    assert_eq!(refused["notRun"], true, "{v}");
    assert_eq!(
        refused["refusedIn"]["who"], "codeunit 63101 \"T\".NeedsAnUnimplementedBuiltin",
        "{v}"
    );
    assert_eq!(
        refused["refusedIn"]["at"], "RefSite: src/t.al:10:9 (the statement the refusal came from)",
        "{v}"
    );
    assert!(refused.get("raisedIn").is_none(), "{v}");
}

/// Al-runner issue 10150 (ADR-083 decision 5): a test that ran after a refused test of its codeunit and failed carries
/// the reporter line in `ranAfterRefused` and the JUnit property `ran_after_refused`, as a pass does, and keeps it as the
/// last line of its message. Only the pass is `flagged`. The issue's invented repro: the first test is refused because
/// nothing answers its HTTP request.
#[test]
fn a_failure_after_a_refused_test_names_the_step_in_json_and_junit_as_a_pass_does() {
    let d = tempfile::tempdir().unwrap();
    let dir = d.path().join("refthenfails");
    write(
        &dir,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000010150", "RefusedThenFails", &[]),
    );
    write(
        &dir,
        "src/t.al",
        "codeunit 91570 \"PFR Refused Then Fails\"\n{\n    Subtype = Test;\n\n    [Test]\n    procedure HttpGetPublic()\n    var\n        Client: HttpClient;\n        Response: HttpResponseMessage;\n    begin\n        Client.Get('http://example.com/x', Response);\n    end;\n\n    [Test]\n    procedure LaterFails()\n    begin\n        Error('later');\n    end;\n\n    [Test]\n    procedure LaterPasses()\n    begin\n    end;\n}\n",
    );
    let junit = d.path().join("r.xml");
    let o = alrunner(&[
        "test",
        dir.to_str().unwrap(),
        "--no-download",
        "--output-json",
        "--junit",
        junit.to_str().unwrap(),
    ]);
    let v = json_of(&o);
    assert_eq!(row(&v, "Codeunit91570.HttpGetPublic")["notRun"], true, "{v}");
    assert!(
        row(&v, "Codeunit91570.HttpGetPublic").get("ranAfterRefused").is_none(),
        "{v}"
    );
    let passes = row(&v, "Codeunit91570.LaterPasses");
    let line = passes["ranAfterRefused"]
        .as_str()
        .unwrap_or_else(|| panic!("no line on the pass: {v}"));
    assert!(line.starts_with("ran after refused test HttpGetPublic ("), "{v}");
    assert_eq!(passes["flagged"], true, "{v}");
    let fails = row(&v, "Codeunit91570.LaterFails");
    assert_eq!(fails["status"], "fail", "{v}");
    assert_eq!(fails["ranAfterRefused"], line, "{v}");
    assert_eq!(fails["message"], format!("later\n{line}"), "{v}");
    assert!(fails.get("flagged").is_none(), "only a pass is flagged: {v}");
    let x = std::fs::read_to_string(&junit).unwrap();
    let case = |name: &str| -> String {
        let at = x
            .find(&format!("name=\"{name}\""))
            .unwrap_or_else(|| panic!("no case {name}: {x}"));
        x[at..at + x[at..].find("</testcase>").unwrap_or(x.len() - at)].to_string()
    };
    assert!(
        case("LaterFails").contains("<property name=\"ran_after_refused\""),
        "{x}"
    );
    assert!(
        case("LaterPasses").contains("<property name=\"ran_after_refused\""),
        "{x}"
    );
    assert_eq!(x.matches("name=\"ran_after_refused\"").count(), 2, "{x}");
}
