//! A landed assumption whose pin shows a wrong value that main already gives (ADR-081 amendment 2, point 3): the three
//! conditions under which the bump check still fails, each on its own. (a) A pass of the old pin is lost, also a flagged
//! one; (b) a contradicted case is on no not-passing list; (c) the assumption has no open `wrong-result` issue: its row
//! and number are checked by `al-test-cli --awaiting-assumptions`, the issue itself by
//! `tools/contradicted_assumptions.py` (run here with a fake `gh`). The fixture is that of `awaiting_assumptions.rs`.

use super::awaiting_assumptions::{FX_NOT_RUN, FX_PRESENT, Fixture, cli_pending, pin};
use al_test_cli::awaiting_pending::Pending;
use std::path::Path;
use std::process::Command;

const ID: &str = "write-text-accent-bytes";
/// The not-passing list line of the contradicted case.
const LISTED: &str = "50100 Fixture_AlsoPasses\n";

/// A fixture whose `Fixture_AlsoPasses` writes U+0301 with WriteText (assumption `write-text-accent-bytes`) and then
/// fails, while the oracle says that it passes on real BC. The lists of the BC `majors` name it.
fn contradicted(majors: &[u32]) -> Fixture {
    let fx = Fixture::new();
    let al = fx.root().join("corpus/tests/al-language/Fixture.al");
    let text = std::fs::read_to_string(&al).unwrap();
    let (vars, body) = ("        Text: Text;\n", "        if Text <> 'ab' then\n");
    assert!(text.contains(vars) && text.contains(body));
    let text = text
        .replace(
            vars,
            "        Text: Text;\n        Holder: Record \"Awaiting Fixture Blob\" temporary;\n        OutS: OutStream;\n",
        )
        .replace(
            body,
            "        Text[1] := 769;\n        Holder.Data.CreateOutStream(OutS);\n        OutS.WriteText(Text);\n        if Text <> 'ab' then\n",
        );
    let table = "\ntable 50100 \"Awaiting Fixture Blob\"\n{\n    fields\n    {\n        field(1; Id; Integer) { }\n        \
                 field(2; Data; Blob) { }\n    }\n    keys\n    {\n        key(PK; Id) { }\n    }\n}\n";
    std::fs::write(&al, text + table).unwrap();
    for major in majors {
        std::fs::write(fx.root().join(format!("metrics/{major}/not-passing.txt")), LISTED).unwrap();
    }
    fx
}

/// `al-test-cli --awaiting-assumptions ARGS` with the one entry, on the list file `pending`.
fn awaiting(fx: &Fixture, args: &[&str], pending: &Path) -> (i32, String) {
    awaiting_of(FX_PRESENT, fx, args, pending)
}

/// `awaiting` with an entry that waits for `awaited`.
fn awaiting_of(awaited: &str, fx: &Fixture, args: &[&str], pending: &Path) -> (i32, String) {
    let extra = format!("{ID};5806;2026-12-18;{awaited}");
    let args = [&["--awaiting-assumptions"], args].concat();
    let (code, out, err) = cli_pending(fx.root(), &args, Some(&extra), Some(pending));
    (code, out + &err)
}

/// `awaiting` on a list file at the fixture's pin with `row`.
fn awaiting_with(fx: &Fixture, row: &str) -> (i32, String) {
    let dir = tempfile::tempdir().unwrap();
    let file = dir.path().join("awaiting-pending.txt");
    std::fs::write(&file, format!("corpus {}\n{row}", pin(fx.root()))).unwrap();
    awaiting(fx, &[], &file)
}

/// The rows of the assumption with `issue` and its case on the BC `majors`.
fn rows(issue: &str, majors: &[u32]) -> String {
    let cases: String = majors
        .iter()
        .map(|m| format!("{ID} contradicted-case {m} - 50100 Fixture_AlsoPasses\n"))
        .collect();
    format!("{ID} contradicted {issue}\n{cases}")
}

const ALL: [u32; 3] = [27, 28, 29];
const UNLISTED: &str = "on no not-passing list";
const NO_ROW: &str = "has no `write-text-accent-bytes contradicted";
const NO_ISSUE: &str = "names no issue";

#[test]
fn a_listed_and_linked_contradicted_assumption_is_a_warning() {
    let (code, out) = awaiting_with(&contradicted(&ALL), &rows("7", &ALL));
    assert_eq!(code, 0, "{out}");
    // Still printed, for the warning of the job summary.
    assert!(out.contains(&format!("\ncontradicted-by-pin {ID}: ")), "{out}");
    assert!(out.contains("Fixture_AlsoPasses on BC 29"), "{out}");
    for no in [UNLISTED, NO_ROW, NO_ISSUE] {
        assert!(!out.contains(no), "{no}: {out}");
    }
}

/// Condition (b), with the row and its issue in place: one version without the line is enough.
#[test]
fn a_contradicted_case_on_no_not_passing_list_fails() {
    for listed in [&[][..], &[27, 28][..]] {
        let (code, out) = awaiting_with(&contradicted(listed), &rows("7", &ALL));
        assert_eq!(code, 1, "{out}");
        let line = out
            .lines()
            .find(|l| l.contains(UNLISTED))
            .unwrap_or_else(|| panic!("{out}"));
        assert!(line.contains("on BC 29"), "{line}");
        assert_eq!(line.contains("on BC 27"), listed.is_empty(), "{line}");
        assert!(!out.contains(NO_ROW) && !out.contains(NO_ISSUE), "{out}");
    }
}

/// Condition (c), the part without the network, with every list line in place.
#[test]
fn a_contradicted_assumption_without_a_row_or_an_issue_number_fails() {
    let fx = contradicted(&ALL);
    for (row, why) in [(String::new(), NO_ROW), (rows("-", &ALL), NO_ISSUE)] {
        let (code, out) = awaiting_with(&fx, &row);
        assert_eq!(code, 1, "{out}");
        assert!(out.contains(why) && !out.contains(UNLISTED), "{out}");
    }
}

/// A change of the runtime cannot record a wrong value that it introduces: the row comes only with a new pin.
#[test]
fn only_a_new_pin_records_a_contradicted_assumption() {
    let fx = contradicted(&ALL);
    let dir = tempfile::tempdir().unwrap();
    let file = dir.path().join("awaiting-pending.txt");
    let same_pin = format!("corpus {}\n", pin(fx.root()));
    std::fs::write(&file, &same_pin).unwrap();
    let (code, out) = awaiting(&fx, &["--update-awaiting-pending"], &file);
    assert_ne!(code, 0, "{out}");
    assert!(out.contains("no contradicted assumption or case may be added"), "{out}");
    assert_eq!(std::fs::read_to_string(&file).unwrap(), same_pin);
    std::fs::write(&file, "corpus 0000000\n").unwrap();
    awaiting(&fx, &["--update-awaiting-pending"], &file);
    let written = std::fs::read_to_string(&file).unwrap();
    assert!(written.ends_with(&rows("-", &ALL)), "{written}");
}

/// A wrong value does not hide the awaited tests that do not run: the entry is listed as serving pending too, with its
/// `pending-serve` line.
#[test]
fn a_contradicted_assumption_with_a_test_that_does_not_run_is_serving_pending_too() {
    let dir = tempfile::tempdir().unwrap();
    let file = dir.path().join("awaiting-pending.txt");
    std::fs::write(&file, "corpus 0000000\n").unwrap();
    let both = format!("{FX_PRESENT},{FX_NOT_RUN}");
    let (_, out) = awaiting_of(&both, &contradicted(&ALL), &["--update-awaiting-pending"], &file);
    assert!(out.contains("\npending-serve "), "{out}");
    let written = std::fs::read_to_string(&file).unwrap();
    assert!(written.contains(&format!("\n{ID}\n")), "{written}");
    assert!(written.ends_with(&rows("-", &ALL)), "{written}");
}

/// A partial run (one test per version) shows a wrong value, but is no evidence for a serving-pending row: no
/// `pending-serve` line for the test of BC 28, which fails without running through the assumption.
#[test]
fn a_partial_run_of_a_contradicted_assumption_lists_nothing_as_serving_pending() {
    let dir = tempfile::tempdir().unwrap();
    let file = dir.path().join("awaiting-pending.txt");
    let fx = contradicted(&ALL);
    let replace = |path: &str, from: &str, to: &str| {
        let path = fx.root().join(path);
        let text = std::fs::read_to_string(&path).unwrap();
        assert!(text.contains(from), "{text}");
        std::fs::write(&path, text.replace(from, to)).unwrap();
    };
    replace("oracle/28/junit.xml", "Fixture_AlsoPasses", "Fixture_Fails_AlsoPasses");
    replace(
        "corpus/tests/al-language/Fixture.al",
        "    [Test]\n    procedure Fixture_Passes()",
        "    [Test]\n    procedure Fixture_Fails_AlsoPasses()\n    begin\n        Error('no mark');\n    end;\n\n    \
         [Test]\n    procedure Fixture_Passes()",
    );
    std::fs::write(&file, format!("corpus {}\n{}", pin(fx.root()), rows("7", &[27, 29]))).unwrap();
    let (_, out) = awaiting(&fx, &["--explain", "_AlsoPasses"], &file);
    assert!(out.contains("Fixture_Fails_AlsoPasses"), "{out}");
    assert!(out.contains(&format!("\ncontradicted-by-pin {ID}: ")), "{out}");
    assert!(!out.contains("\npending-serve "), "{out}");
}

/// A listed assumption does not carry a new wrong case in at the same pin: a case that did not run on one version when
/// the bump wrote the rows and is wrong there now fails the check, and the update refuses it.
#[test]
fn a_new_wrong_case_of_a_listed_assumption_fails_at_the_same_pin() {
    let fx = contradicted(&ALL);
    let case = format!("{ID} contradicted-case 28 - 50100 Fixture_AlsoPasses");
    let (code, out) = awaiting_with(&fx, &rows("7", &[27, 29]));
    assert_eq!(code, 1, "{out}");
    assert!(out.contains(&format!("has no row `{case}`")), "{out}");
    assert!(!out.contains(UNLISTED) && !out.contains(NO_ISSUE), "{out}");
    let dir = tempfile::tempdir().unwrap();
    let file = dir.path().join("awaiting-pending.txt");
    let text = format!("corpus {}\n{}", pin(fx.root()), rows("7", &[27, 29]));
    std::fs::write(&file, &text).unwrap();
    let (code, out) = awaiting(&fx, &["--update-awaiting-pending"], &file);
    assert_ne!(code, 0, "{out}");
    assert!(out.contains(&format!("may be added (ADR-081): {case}")), "{out}");
    assert_eq!(std::fs::read_to_string(&file).unwrap(), text);
}

/// `al-test-cli --baseline-diff` of BC 29 on `fx`, with the old pin's report in which the case was a flagged pass.
fn baseline_diff(fx: &Fixture, report: &Path) -> (i32, String) {
    let before = tempfile::tempdir().unwrap();
    std::fs::write(
        before.path().join("pass-rate-29.json"),
        format!(
            r#"{{"flagged_passes": [{{"codeunit": 50100, "test": "Fixture_AlsoPasses", "assumptions": ["{ID}"]}}], "suites": []}}"#
        ),
    )
    .unwrap();
    let out = Command::new(env!("CARGO_BIN_EXE_al-test-cli"))
        .arg("--root")
        .arg(fx.root())
        .args([
            "--no-deps",
            "--bc-version",
            "29",
            "--baseline-diff",
            // The regression check does not fail the run: exit 1 comes from the pass-loss table alone.
            "--no-ratchet",
            "--pass-loss-before",
        ])
        .arg(before.path().join("pass-rate.json"))
        .arg("--json")
        .arg(report)
        .output()
        .unwrap();
    (
        out.status.code().unwrap_or(-1),
        format!(
            "{}{}",
            String::from_utf8_lossy(&out.stdout),
            String::from_utf8_lossy(&out.stderr)
        ),
    )
}

/// Condition (a): the case passed through the assumption at the old pin and fails now. The contradiction does not
/// excuse the loss.
#[test]
fn a_lost_flagged_pass_of_a_contradicted_assumption_blocks() {
    let fx = contradicted(&[27, 28]);
    // The fixture's case that needs Base Application never passed: only the contradicted case is lost.
    std::fs::write(fx.root().join("metrics/29/not-passing.txt"), "50101 NeedsApp_One\n").unwrap();
    let dir = tempfile::tempdir().unwrap();
    let (code, out) = baseline_diff(&fx, &dir.path().join("report.json"));
    assert_eq!(code, 1, "{out}");
    assert!(
        out.contains("1 blocking (0 true pass(es), 1 flagged pass(es); must be 0)"),
        "{out}"
    );
    assert!(out.contains(&format!("| flagged pass: {ID} |")), "{out}");
}

/// The contradicted case counts as a failure, listed or not: never as a pass or a flagged pass.
#[test]
fn a_contradicted_case_never_counts_as_a_pass() {
    let fx = contradicted(&ALL);
    let dir = tempfile::tempdir().unwrap();
    let report = dir.path().join("report.json");
    let (code, out) = baseline_diff(&fx, &report);
    // Listed at the old pin, so it was no pass and nothing is lost.
    assert_eq!(code, 1, "the other case, NeedsApp_One, is not listed: {out}");
    assert!(out.contains("1 blocking (1 true pass(es), 0 flagged pass(es)"), "{out}");
    let v: serde_json::Value = serde_json::from_str(&std::fs::read_to_string(&report).unwrap()).unwrap();
    let count = |k: &str| v["overall"][k].as_u64();
    assert_eq!(
        (count("pass"), count("fail"), count("flagged")),
        (Some(1), Some(1), Some(0)),
        "{} {out}",
        v["overall"]
    );
}

/// `tools/contradicted_assumptions.py` on the list `rows` with a fake `gh` that answers `issue` (`None`: it fails).
/// Returns the exit code, its output, the job summary and the calls of `gh`.
fn script(rows: &str, awaiting: Option<&str>, issue: Option<&str>) -> (i32, String, String, String) {
    let dir = tempfile::tempdir().unwrap();
    let at = |name: &str| dir.path().join(name);
    std::fs::write(
        at("list"),
        format!("corpus 0123\n# a comment contradicted 1\nserving\n{rows}"),
    )
    .unwrap();
    if let Some(text) = awaiting {
        std::fs::write(at("awaiting"), text).unwrap();
    }
    let answer = match issue {
        Some(json) => {
            std::fs::write(at("issue"), json).unwrap();
            format!("cat {}", at("issue").display())
        }
        None => "echo 'HTTP 403: no access' >&2; exit 1".to_string(),
    };
    let gh = format!("#!/bin/sh\necho \"$*\" >> {}\n{answer}\n", at("calls").display());
    std::fs::write(at("gh"), gh).unwrap();
    assert!(
        Command::new("chmod")
            .arg("+x")
            .arg(at("gh"))
            .status()
            .unwrap()
            .success()
    );
    let out = Command::new("python3")
        .arg("-I")
        .arg(Path::new(env!("CARGO_MANIFEST_DIR")).join("../../tools/contradicted_assumptions.py"))
        .arg(at("list"))
        .arg(at("awaiting"))
        .env("CORPUS_BUMP_GH", at("gh"))
        .env("GITHUB_STEP_SUMMARY", at("summary"))
        .output()
        .unwrap();
    let read = |name: &str| std::fs::read_to_string(at(name)).unwrap_or_default();
    (
        out.status.code().unwrap_or(-1),
        format!(
            "{}{}",
            String::from_utf8_lossy(&out.stdout),
            String::from_utf8_lossy(&out.stderr)
        ),
        read("summary"),
        read("calls"),
    )
}

/// `tools/contradicted_assumptions.py --added` for a base list with the case of BC 27 and a list with the cases of `ALL`,
/// at the pin `pin` (the base list's is `0`). `main`: the output of main's check and its exit code. Returns the exit code,
/// the output and the job summary.
fn added(pin: &str, main: Option<(&str, &str)>) -> (i32, String, String) {
    let dir = tempfile::tempdir().unwrap();
    let at = |name: &str| dir.path().join(name);
    std::fs::write(at("base"), format!("corpus 0\n{}", rows("7", &[27]))).unwrap();
    std::fs::write(at("head"), format!("corpus {pin}\n{}", rows("7", &ALL))).unwrap();
    let mut run = Command::new("python3");
    run.arg("-I")
        .arg(Path::new(env!("CARGO_MANIFEST_DIR")).join("../../tools/contradicted_assumptions.py"))
        .arg("--added")
        .args([at("base"), at("head")])
        .env("GITHUB_STEP_SUMMARY", at("summary"));
    if let Some((output, exit)) = main {
        std::fs::write(at("main"), output).unwrap();
        run.arg(at("main")).arg(exit);
    }
    let out = run.output().unwrap();
    (
        out.status.code().unwrap_or(-1),
        String::from_utf8_lossy(&out.stdout).into_owned() + &String::from_utf8_lossy(&out.stderr),
        std::fs::read_to_string(at("summary")).unwrap_or_default(),
    )
}

fn case_row(major: u32) -> String {
    format!("{ID} contradicted-case {major} - 50100 Fixture_AlsoPasses\n")
}

/// The pass lines of a run with the Microsoft apps, as `al-test-cli` prints them.
const WITH_APPS: &str = "BC 27.5: 7/9 pass (77.7%), 2 fail, 0 not run\nBC 28.5: 7/9 pass (77.7%), 2 fail, 0 not run\n\
                         BC 29.0: 7/9 pass (77.7%), 2 fail, 0 not run\n";

/// A case row comes in, at a new pin and at the same one, only for a wrong value that the base branch's binary gives on
/// the same tree (run by CI); the job summary shows how many came in.
#[test]
fn an_added_case_row_needs_the_same_row_in_the_output_of_main() {
    let all = WITH_APPS.to_string() + &case_row(27) + &case_row(28) + &case_row(29);
    for pin in ["0", "1"] {
        assert_eq!(
            added(pin, None),
            (0, case_row(28) + &case_row(29), String::new()),
            "pin {pin}"
        );
        // Main's check fails on a contradicted assumption that its list does not have: exit 1 is a whole run.
        for exit in ["0", "1"] {
            let (code, out, summary) = added(pin, Some((&all, exit)));
            assert_eq!(code, 0, "pin {pin}: {out}");
            let at_pin = if pin == "0" {
                "the same corpus pin"
            } else {
                "a new corpus pin"
            };
            let line = format!("2 contradicted case row(s) came in at {at_pin}");
            assert!(summary.contains(&line), "{summary}");
        }
        let (code, out, summary) = added(pin, Some((&all.replace(&case_row(29), ""), "1")));
        assert_eq!(code, 1, "pin {pin}: {out}");
        assert!(
            out.contains(case_row(29).trim_end()) && !out.contains(case_row(28).trim_end()),
            "{out}"
        );
        assert_eq!(summary, "");
    }
}

/// The two readers of the list, `Pending::parse` and the script, accept the same lines: a line that only one of them reads
/// would be a case that is never compared with main, or an issue that is never looked up.
#[test]
fn both_readers_of_the_list_refuse_every_other_form() {
    let dir = tempfile::tempdir().unwrap();
    let at = |name: &str| dir.path().join(name);
    std::fs::write(at("base"), "corpus 0\n").unwrap();
    std::fs::write(at("output"), "").unwrap();
    let script = |args: &[&str]| {
        let out = Command::new("python3")
            .arg("-I")
            .arg(Path::new(env!("CARGO_MANIFEST_DIR")).join("../../tools/contradicted_assumptions.py"))
            .args(args)
            .current_dir(dir.path())
            .env("CORPUS_BUMP_GH", "false")
            .env_remove("GITHUB_STEP_SUMMARY")
            .output()
            .unwrap();
        (out.status.code(), String::from_utf8_lossy(&out.stderr).into_owned())
    };
    let refused = "is not a line of this list";
    for good in [
        "corpus 0",
        "corpus 0\n",
        "corpus 0\n# a comment, contradicted 7\nid\na area 0 7\nb area 0 -\n",
        "corpus 0\nc contradicted-case 29 Suite 1 T  with \u{a0} spaces\nc contradicted-case 28 - 1 T\nc contradicted -\n",
    ] {
        std::fs::write(at("list"), good).unwrap();
        assert!(Pending::parse(good).is_ok(), "{good:?}: {:?}", Pending::parse(good));
        let (code, err) = script(&["--added", "base", "list"]);
        assert_eq!((code, err.as_str()), (Some(0), ""), "{good:?}");
        assert!(!script(&["list", "output"]).1.contains(refused), "{good:?}");
    }
    let bad_rows = [
        " c contradicted-case 29 - 1 T",
        "c contradicted-case 29 - 1 T ",
        "c contradicted-case 29 - 1  T",
        "c  contradicted-case 29 - 1 T",
        "c\tcontradicted-case 29 - 1 T",
        "c contradicted-case 29 - 1 T\t",
        "c contradicted-case 29 - 1 T\r",
        "c contradicted-case 29 - 1 T\u{a0}",
        "c contradicted-case 29 - 1 T\u{b}x",
        "c contradicted-case +29 - 1 T",
        "c contradicted-case 029 - 1 T",
        "c contradicted-case \u{662} - 1 T",
        "c contradicted-case 29 - +1 T",
        "c contradicted-case 29 - 1",
        "c contradicted-case",
        " d contradicted 7",
        "d contradicted 7 ",
        "d  contradicted 7",
        "d contradicted  7",
        "d\tcontradicted\t7",
        "d contradicted 7\r",
        "d contradicted +7",
        "d contradicted 07",
        "d contradicted x",
        "d contradicted",
        "d contradicted 0 7",
        "d area 0 07",
        " id",
        "id ",
        "id\r",
        " # comment",
        "",
        " ",
    ];
    // A line that stands twice, and a first line that names no pin.
    let twice = ["id", "a area 0 7", "c contradicted 7", "c contradicted-case 28 - 1 T"];
    let whole = [
        "",
        "id\n",
        " corpus 0\n",
        "corpus 0 \n",
        "corpus 0\r\n",
        "corpus  0\n",
        "\ncorpus 0\n",
        "\u{feff}corpus 0\n",
    ];
    let texts =
        bad_rows
            .iter()
            .map(|row| format!("corpus 0\nc contradicted 7\n{row}\nz\n"))
            .chain(twice.iter().map(|row| {
                format!("corpus 0\nid\na area 0 7\nc contradicted 7\nc contradicted-case 28 - 1 T\n{row}\n")
            }))
            .chain(whole.iter().map(|text| text.to_string()));
    for text in texts {
        std::fs::write(at("list"), &text).unwrap();
        assert!(Pending::parse(&text).is_err(), "{text:?}");
        // On stderr: the CI step captures stdout.
        for args in [&["--added", "base", "list"][..], &["list", "output"]] {
            let (code, err) = script(args);
            assert_eq!(
                (code, err.contains(refused)),
                (Some(1), true),
                "{args:?} {text:?}: {err}"
            );
        }
    }
}

/// An assumption that the check names as contradicted needs a row the script has read: without one no issue is looked up.
#[test]
fn a_contradicted_id_without_a_row_fails() {
    let good = issue("OPEN", "wrong-result", COUNT, "issues");
    for output in [BY_PIN.replace("pin a:", "pin b:"), BY_PIN.replace("pin a: ", "pin a ")] {
        let (code, out, _, _) = script(ROW, Some(&output), Some(&good));
        assert_eq!((code, out.matches("::error::").count()), (1, 1), "{out}");
    }
}

/// Main's run reads main's own list: a base branch from before a change of the form cannot read the one of the pull
/// request, and then its run proves nothing. The step has written that list from the base commit before.
#[test]
fn main_runs_with_the_list_of_the_base_commit() {
    let ci = include_str!("../../../../.github/workflows/ci.yml");
    let step = &ci[ci.find("name: Main gives the added contradicted cases too").unwrap()..];
    let step = &step[..step.find("\n\n").unwrap()];
    let list = step
        .find("git show \"$base:metrics/awaiting-pending.txt\" > \"$RUNNER_TEMP/base-pending.txt\"")
        .unwrap();
    let run = step.find("--awaiting-assumptions").unwrap();
    assert!(list < run, "{step}");
    let line = step.lines().find(|l| l.contains("--awaiting-assumptions")).unwrap();
    assert!(
        line.trim_start()
            .starts_with("AL_AWAITING_PENDING_FILE=\"$RUNNER_TEMP/base-pending.txt\" "),
        "{line}"
    );
}

/// Main's run takes no input that the pull request built: its .NET sidecar is published from the base commit. A publish
/// that fails ends the step red (the default shell stops at the first failed command), so no row is accepted.
#[test]
fn main_runs_with_the_sidecar_of_the_base_commit() {
    let ci = include_str!("../../../../.github/workflows/ci.yml");
    let step = &ci[ci.find("name: Main gives the added contradicted cases too").unwrap()..];
    let step = &step[..step.find("\n\n").unwrap()];
    let line = |what: &str| {
        step.lines()
            .position(|l| l.contains(what))
            .unwrap_or_else(|| panic!("no `{what}` in {step}"))
    };
    let publish = line("dotnet publish \"$RUNNER_TEMP/base/tools/dotnet-sidecar\"");
    assert!(
        step.lines()
            .nth(publish)
            .unwrap()
            .contains("-o \"$RUNNER_TEMP/base-sidecar\""),
        "{step}"
    );
    let run = line("--awaiting-assumptions");
    assert!(publish < run, "{step}");
    let run = step.lines().nth(run).unwrap();
    assert!(
        run.contains("ALRT_DOTNET_SIDECAR=\"$RUNNER_TEMP/base-sidecar/AlDotNetSidecar.dll\" timeout "),
        "{run}"
    );
    assert!(!step.contains("set +e") && !step.contains("shell:"), "{step}");
}

/// Fail closed: what main's check printed is no proof when its run broke, timed out or had no Microsoft apps.
#[test]
fn a_broken_run_of_main_refuses_every_added_case_row() {
    let cases = case_row(27) + &case_row(28) + &case_row(29);
    let good = WITH_APPS.to_string() + &cases;
    let without_apps = good.replace("BC 29.0: 7/9", "BC 29.0: 0/9");
    let one_major_missing = good.replace("BC 28.5: 7/9", "28.5");
    for (output, exit) in [
        (good.as_str(), "2"),
        (&good, "124"),
        (&good, "137"),
        (&without_apps, "1"),
        (&one_major_missing, "1"),
        (&cases, "1"),
        ("", "1"),
    ] {
        let (code, out, summary) = added("0", Some((output, exit)));
        assert_eq!((code, summary.as_str()), (1, ""), "exit {exit}: {out}");
        for major in [28, 29] {
            assert!(out.contains(case_row(major).trim_end()), "exit {exit}: {out}");
        }
    }
    // The step ends red before the script when the build of main fails or its run is cut: no `|| true`, a time limit.
    let ci = include_str!("../../../../.github/workflows/ci.yml");
    let step = &ci[ci.find("name: Main gives the added contradicted cases too").unwrap()..];
    let step = &step[..step.find("\n\n").unwrap()];
    assert!(
        !step.contains("|| true") && !step.contains("continue-on-error"),
        "{step}"
    );
    assert!(
        step.contains("timeout ") && step.contains("|| code=$?") && step.contains("\"$code\""),
        "{step}"
    );
}

/// A base branch from before the case rows names the cases in one line: the rows count when that line has every case that
/// this tree's check names, and none counts when it misses one.
#[test]
fn the_old_output_of_main_counts_when_it_names_every_case() {
    let dir = tempfile::tempdir().unwrap();
    let at = |name: &str| dir.path().join(name);
    let cases = "corpus:\"X\"/A on BC 28.5, corpus:\"X\"/A on BC 29.0";
    std::fs::write(at("base"), "corpus 0\n").unwrap();
    std::fs::write(at("list"), format!("corpus 0\n{}", rows("7", &[28, 29]))).unwrap();
    let own = format!("contradicted-by-pin {ID}: {cases}\n{}{}", case_row(28), case_row(29));
    std::fs::write(at("own"), own).unwrap();
    for (named, code) in [(cases, 0), ("corpus:\"X\"/A on BC 28.5", 1)] {
        let old = format!(
            "{WITH_APPS}assumption `{ID}`: fix the code. Awaited test(s) that end otherwise than on real BC: {named}.\ncontradicted-by-pin {ID}\n"
        );
        std::fs::write(at("main"), old).unwrap();
        let out = Command::new("python3")
            .arg("-I")
            .arg(Path::new(env!("CARGO_MANIFEST_DIR")).join("../../tools/contradicted_assumptions.py"))
            .arg("--added")
            .args([at("base"), at("list"), at("main"), "1".into(), at("own")])
            .env_remove("GITHUB_STEP_SUMMARY")
            .output()
            .unwrap();
        assert_eq!(out.status.code(), Some(code), "{out:?}");
    }
}

/// Without the Microsoft apps a corpus app does not compile (`System Initialization`), so the check runs no corpus test and
/// sees no wrong value: both awaiting checks of CI load them.
#[test]
fn both_awaiting_checks_of_ci_run_with_the_microsoft_apps() {
    let ci = include_str!("../../../../.github/workflows/ci.yml");
    for (name, text) in [
        ("awaiting_registry.rs", include_str!("../awaiting_registry.rs")),
        ("ci.yml", ci),
    ] {
        let runs: Vec<&str> = text
            .lines()
            .filter(|l| !l.trim_start().starts_with(['#', '/']) && l.contains("--awaiting-assumptions"))
            .collect();
        assert_eq!(runs.len(), 1, "{name}: {runs:?}");
        assert!(!runs[0].contains("--no-deps"), "{name}: {}", runs[0]);
    }
    let job = &ci[ci.find("\n  cli-end-to-end:").unwrap()..];
    let apps = job.find("uses: ./.github/actions/bc-artifacts").unwrap();
    assert!(apps < job.find("name: Run ${{ matrix.binary }}").unwrap());
}

/// An issue as `gh issue view --json state,labels,body,url` prints it.
fn issue(state: &str, label: &str, body: &str, kind: &str) -> String {
    serde_json::json!({
        "state": state,
        "labels": [{"name": "bug"}, {"name": label}],
        "body": body,
        "url": format!("https://github.com/x/y/{kind}/7"),
    })
    .to_string()
}

const ROW: &str = "a contradicted 7\n";
const BY_PIN: &str =
    "assumption `a` (al-runner #1): the pin contradicts it\ncontradicted-by-pin a: corpus:\"X\"/One on BC 29.1\n";
const COUNT: &str = "Text\r\nPasses that rest on `a`: 224 (BC 27.5: 224, BC 28.5: 206)\r\n";

#[test]
fn an_open_labelled_issue_with_the_count_passes_and_the_summary_warns() {
    let good = issue("OPEN", "wrong-result", COUNT, "issues");
    let (code, out, summary, calls) = script(ROW, Some(BY_PIN), Some(&good));
    assert_eq!(code, 0, "{out}");
    assert!(summary.starts_with("> [!WARNING]\n"), "{summary}");
    assert!(
        summary.contains(
            "- `a`: issue #7, 0 wrong case(s), 224 suspect pass(es). Wrong cases: corpus:\"X\"/One on BC 29.1"
        ),
        "{summary}"
    );
    assert_eq!(calls.lines().count(), 1, "{calls}");
    // The check broke before it wrote its output: the rows are still checked and shown.
    let (code, out, summary, _) = script(ROW, None, Some(&good));
    assert_eq!(code, 0, "{out}");
    assert!(summary.contains("- `a`: issue #7"), "{summary}");
}

/// The summary counts the wrong cases the check printed, one row each: per assumption and in total.
#[test]
fn the_summary_counts_the_wrong_cases_per_assumption_and_in_total() {
    let rows = "a contradicted 7\nb contradicted 7\n";
    let printed = "contradicted-by-pin a: x, y\na contradicted-case 28 main 1 One\na contradicted-case 29 main 1 One\n\
                   contradicted-by-pin b: z\nb contradicted-case 29 main 2 Two\n";
    let count = "Passes that rest on `a`: 2\r\nPasses that rest on `b`: 3\r\n";
    let good = issue("OPEN", "wrong-result", count, "issues");
    let (code, out, summary, _) = script(rows, Some(printed), Some(&good));
    assert_eq!(code, 0, "{out}");
    assert!(
        summary.contains("contradicts 2 assumption(s), 3 wrong case(s):"),
        "{summary}"
    );
    assert!(summary.contains("as not passing, and the passes"), "{summary}");
    assert!(
        summary.contains("- `a`: issue #7, 2 wrong case(s), 2 suspect pass(es)."),
        "{summary}"
    );
    assert!(
        summary.contains("- `b`: issue #7, 1 wrong case(s), 3 suspect pass(es)."),
        "{summary}"
    );
}

/// Condition (c), the part that needs the network: each missing property of the issue fails on its own.
#[test]
fn an_issue_that_is_closed_unlabelled_uncounted_or_unreadable_fails() {
    let other_count = COUNT.replace("`a`", "`ab`");
    let cases = [
        (
            Some(issue("CLOSED", "wrong-result", COUNT, "issues")),
            "issue #7 is not open",
        ),
        (
            Some(issue("OPEN", "wrong", COUNT, "issues")),
            "has no label `wrong-result`",
        ),
        (Some(issue("OPEN", "wrong-result", "Text", "issues")), "has no line"),
        (
            Some(issue("OPEN", "wrong-result", &other_count, "issues")),
            "has no line",
        ),
        (Some(issue("OPEN", "wrong-result", COUNT, "pull")), "is a pull request"),
        (None, "cannot be read: HTTP 403: no access"),
    ];
    for (answer, why) in cases {
        let (code, out, summary, _) = script(ROW, Some(BY_PIN), answer.as_deref());
        assert_eq!(code, 1, "{why}: {out}");
        assert_eq!(out.matches("::error::").count(), 1, "{why}: {out}");
        assert!(out.contains(why), "{why}: {out}");
        assert!(summary.contains("- `a`: issue #7"), "{summary}");
    }
    let (code, out, _, calls) = script("a contradicted -\n", Some(BY_PIN), None);
    assert_eq!((code, calls.as_str()), (1, ""), "{out}");
}

#[test]
fn without_a_contradicted_assumption_no_issue_is_read_and_nothing_is_shown() {
    let (code, out, summary, calls) = script("", Some("awaiting assumptions: 1\n"), None);
    assert_eq!((code, summary.as_str(), calls.as_str()), (0, "", ""), "{out}");
}
