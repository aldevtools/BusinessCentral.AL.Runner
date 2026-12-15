//! `--awaiting-assumptions`: an assumption that waits for a corpus pin fails the check once the pin is in the
//! pinned corpus. These tests are the mechanics, on entries injected through `AL_AWAITING_EXTRA` (which replaces the
//! registry); the check over the real registry and pin is `tests/awaiting_registry.rs`. An awaited
//! case is a pending citation (`corpus-pr<N>:"<codeunit>"[/<test>]`) or `must-not-compile:<stem>`, found by name at
//! the pin, wherever its file sits. The tests that run a codeunit use a small fixture root of their own
//! (`tests/fixtures/awaiting-root`), so they do not depend on what the corpus holds at a pin; the others read the real
//! corpus for its names and must-not-compile cases.

use std::path::{Path, PathBuf};
use std::process::Command;

/// The repository, or the checkout named by `AL_AWAITING_ROOT` (to time the suite at another corpus pin, for
/// example a bump's worktree).
fn root() -> PathBuf {
    std::env::var_os("AL_AWAITING_ROOT").map_or_else(
        || {
            Path::new(env!("CARGO_MANIFEST_DIR"))
                .join("../..")
                .canonicalize()
                .unwrap()
        },
        PathBuf::from,
    )
}

/// A small test codeunit (60184) that needs no Microsoft app, and one that does not exist, as awaited cases. Names
/// only: the tests that run a codeunit use `FX_PRESENT` of the fixture root.
const PRESENT: &str = concat!("corpus", r#"-pr1:"Test Duration Contracts""#);
const MISSING: &str = concat!("corpus", r#"-pr1:"No Such Awaited Codeunit""#);
/// The file of `PRESENT`, for the precondition only.
const PRESENT_FILE: &str = "tests/al-language/types/TestDurationContracts.al";

/// The fixture root (`tests/fixtures/awaiting-root`): a test codeunit that runs on the platform layer only (two
/// tests), one that needs Base Application and so does not run under `--no-deps` (three tests), and a codeunit of a
/// suite recorded on BC 28 only (two tests).
const FX_PRESENT: &str = concat!("corpus", r#"-pr1:"Awaiting Fixture Tests""#);
const FX_NOT_RUN: &str = concat!("corpus", r#"-pr1:"Awaiting Fixture Needs App""#);
const MISSING_FX: &str = concat!("corpus", r#"-pr1:"No Such Awaited Codeunit""#);
const FX_BC28_ONLY: &str = concat!("corpus", r#"-pr1:"Awaiting Fixture Isolation""#);

/// A copy of the fixture root in a temporary folder, its `corpus` a git checkout whose commit is the oracle's pin.
struct Fixture {
    dir: tempfile::TempDir,
}

impl Fixture {
    fn new() -> Fixture {
        let dir = tempfile::tempdir().unwrap();
        let from = Path::new(env!("CARGO_MANIFEST_DIR")).join("tests/fixtures/awaiting-root");
        copy_tree(&from, dir.path());
        let git = |args: &[&str]| {
            let out = Command::new("git")
                .arg("-C")
                .arg(dir.path().join("corpus"))
                .args(["-c", "user.name=fixture", "-c", "user.email=fixture@example.com"])
                .args(["-c", "commit.gpgsign=false"])
                .args(args)
                .output()
                .unwrap();
            assert!(
                out.status.success(),
                "git {args:?}: {}",
                String::from_utf8_lossy(&out.stderr)
            );
            String::from_utf8(out.stdout).unwrap()
        };
        git(&["init", "-q"]);
        git(&["add", "."]);
        git(&["commit", "-q", "-m", "fixture"]);
        let commit = git(&["rev-parse", "HEAD"]);
        let toml = dir.path().join("oracle/oracle.toml");
        let text = std::fs::read_to_string(&toml)
            .unwrap()
            .replace("FIXTURE_COMMIT", commit.trim());
        std::fs::write(toml, text).unwrap();
        Fixture { dir }
    }

    fn root(&self) -> &Path {
        self.dir.path()
    }
}

fn copy_tree(from: &Path, to: &Path) {
    for entry in std::fs::read_dir(from).unwrap() {
        let entry = entry.unwrap();
        let target = to.join(entry.file_name());
        if entry.file_type().unwrap().is_dir() {
            std::fs::create_dir_all(&target).unwrap();
            copy_tree(&entry.path(), &target);
        } else {
            std::fs::copy(entry.path(), target).unwrap();
        }
    }
}

fn cli(args: &[&str], extra: Option<&str>) -> (i32, String, String) {
    cli_pending(&root(), args, extra, None)
}

/// `cli` on the fixture root `fx`.
fn cli_fx(fx: &Fixture, args: &[&str], extra: Option<&str>) -> (i32, String, String) {
    cli_pending(fx.root(), args, extra, None)
}

/// `cli` with `metrics/awaiting-pending.txt` replaced by `pending` (`AL_AWAITING_PENDING_FILE`); with `None`, by a
/// file that lists no id at this pin, because the real file lists the real registry's pending ids, which an injecting
/// call does not have (they would be stale lines).
fn cli_pending(root: &Path, args: &[&str], extra: Option<&str>, pending: Option<&Path>) -> (i32, String, String) {
    let empty = tempfile::tempdir().unwrap();
    let pending = pending.map_or_else(
        || {
            let file = empty.path().join("awaiting-pending.txt");
            std::fs::write(&file, format!("corpus {}\n", pin(root))).unwrap();
            file
        },
        Path::to_path_buf,
    );
    assert!(
        root.join("corpus").join("tests/al-language").is_dir(),
        "corpus not checked out: run `git submodule update --init`"
    );
    let mut cmd = Command::new(env!("CARGO_BIN_EXE_al-test-cli"));
    cmd.arg("--root").arg(root).arg("--no-deps").args(args);
    match extra {
        Some(e) => cmd.env("AL_AWAITING_EXTRA", e),
        None => cmd.env_remove("AL_AWAITING_EXTRA"),
    };
    cmd.env("AL_AWAITING_PENDING_FILE", pending);
    let out = cmd.output().unwrap();
    (
        out.status.code().unwrap_or(-1),
        String::from_utf8_lossy(&out.stdout).into(),
        String::from_utf8_lossy(&out.stderr).into(),
    )
}

/// The mechanics below run on injected entries only: `AL_AWAITING_EXTRA` replaces the registry, so a call costs the
/// same at every corpus pin and the real registry's landed entries are not run again per test. The check over the real
/// registry is `tests/awaiting_registry.rs`, once, against the release binary.
#[test]
fn injected_entries_replace_the_registry() {
    let extra = format!("code-coverage-snapshot-while-logging;5806;2020-01-02;{MISSING}");
    let (code, out, err) = cli(&["--awaiting-assumptions"], Some(&extra));
    assert_eq!(code, 0, "{out}{err}");
    assert!(
        out.contains("awaiting assumptions: 1, none with its corpus pin landed"),
        "{out}{err}"
    );
    // An empty value injects none.
    let (code, out, err) = cli(&["--awaiting-assumptions"], Some(""));
    assert_eq!(code, 0, "{out}{err}");
    assert!(
        out.contains("awaiting assumptions: 0, none with its corpus pin landed"),
        "{out}{err}"
    );
}

/// Marks `Fixture_AlsoPasses` in the oracle of BC `major` of the fixture as `result` (a JUnit child element).
fn mark_oracle_case(fx: &Fixture, major: u32, result: &str) {
    let path = fx.root().join(format!("oracle/{major}/junit.xml"));
    let xml = std::fs::read_to_string(&path).unwrap();
    let from = r#"<testcase classname="Codeunit 50100" name="Fixture_AlsoPasses" time="0.1" />"#;
    assert!(xml.contains(from));
    let to =
        format!(r#"<testcase classname="Codeunit 50100" name="Fixture_AlsoPasses" time="0.1"><{result} /></testcase>"#);
    std::fs::write(path, xml.replace(from, &to)).unwrap();
}

/// A test that real BC skipped on a version (oracle/27/junit.xml:18671: the BC 27.5 CI never ran codeunit 97185) is not
/// measured there: the runtime passing it is no contradiction, and the versions whose oracle has a result decide. Where
/// the oracle has a failure the same pass still contradicts the assumption.
#[test]
fn a_test_real_bc_skipped_is_not_measured_on_that_version() {
    let extra = format!("code-coverage-snapshot-while-logging;5806;2026-10-20;{FX_PRESENT}");
    let fx = Fixture::new();
    mark_oracle_case(&fx, 27, "skipped");
    let (code, out, err) = cli_fx(&fx, &["--awaiting-assumptions"], Some(&extra));
    assert_eq!(code, 0, "{out}{err}");
    assert!(!out.contains("contradicts"), "{out}{err}");
    assert!(out.contains("the pin landed: remove the assumption"), "{out}{err}");
    // Neighbor: an oracle failure on BC 27.5 (not a skip) is a result, and the runtime passing the test contradicts it.
    let fx = Fixture::new();
    mark_oracle_case(&fx, 27, r#"failure message="x""#);
    let (code, out, err) = cli_fx(&fx, &["--awaiting-assumptions"], Some(&extra));
    assert_eq!(code, 1, "{out}{err}");
    assert!(
        out.contains("Awaited test(s) that end otherwise than on real BC: ")
            && out.contains("Fixture_AlsoPasses on BC 27.5"),
        "{out}{err}"
    );
}

/// ADR-081 amendment 2, condition 1: a failing awaited test that the run decided without marks is a known-empty set: it
/// ran through no assumption, so it is pending serving, not a block. (A case with no record at all blocks:
/// `awaiting.rs` `a_failure_that_never_ran_through_the_assumption_is_not_a_block`; the record itself:
/// `al-testrun` `recorded_assumptions_in`.)
#[test]
fn a_failure_the_run_decided_without_marks_is_pending_serving() {
    let extra = format!("code-coverage-snapshot-while-logging;5806;2026-10-20;{FX_PRESENT}");
    let fx = Fixture::new();
    let al = fx.root().join("corpus/tests/al-language/Fixture.al");
    let text = std::fs::read_to_string(&al).unwrap();
    assert!(text.contains("Text <> 'ab'"));
    std::fs::write(&al, text.replace("Text <> 'ab'", "Text <> 'ac'")).unwrap();
    let (code, out, err) = cli_fx(&fx, &["--awaiting-assumptions"], Some(&extra));
    // Pending serving, which only a bump may list: the plain check fails for that, not for a contradiction.
    assert_eq!(code, 1, "{out}{err}");
    assert!(
        out.contains("Fixture_AlsoPasses on BC 29") && out.contains("fails without running through the assumption"),
        "{out}{err}"
    );
    assert!(out.contains("does not list it"), "{out}{err}");
    assert!(!out.contains("contradicts"), "{out}{err}");
}

/// The entry file of the removal tests: the registry variant file the tool deletes.
fn entry_file(fx: &Fixture) -> PathBuf {
    fx.root()
        .join("crates/al-builtins/src/assumptions/code-coverage-snapshot-while-logging.rs")
}

/// A list file in a fresh folder with `text`.
fn list_file(dir: &tempfile::TempDir, text: &str) -> PathBuf {
    let file = dir.path().join("awaiting-pending.txt");
    std::fs::write(&file, text).unwrap();
    file
}

const OLD_PIN: &str = "corpus 0000000000000000000000000000000000000000\n";

/// ADR-081 decision 3 (amended 2026-12-13): a landed entry whose tests pass and whose removal the tool cannot do
/// alone (no `awaited_cover_gates`) does not fail the check: the check prints the edits and a `pending-remove` line per
/// area, and `--update-awaiting-pending` lists it in `metrics/awaiting-pending.txt` with the area and the pin.
#[test]
fn a_removal_the_tool_cannot_do_alone_is_listed_and_does_not_fail() {
    let fx = Fixture::new();
    let extra = format!("code-coverage-snapshot-while-logging;5806;2026-10-20;{FX_PRESENT}");
    let dir = tempfile::tempdir().unwrap();
    let same_pin = format!("corpus {}\n", pin(fx.root()));
    let file = list_file(&dir, &same_pin);
    let args = [
        "--awaiting-assumptions",
        "--update-awaiting-pending",
        "--apply-removals",
    ];
    // The corpus pin did not move since the list was written: a bump may add. At the same pin it may not (ADR-081).
    let (code, out, err) = cli_pending(fx.root(), &args, Some(&extra), Some(&file));
    assert_ne!(code, 0, "{out}{err}");
    assert!(
        out.contains("no entry may be added") || err.contains("no entry may be added"),
        "{out}{err}"
    );
    assert_eq!(
        std::fs::read_to_string(&file).unwrap(),
        same_pin,
        "the list was written"
    );
    std::fs::write(&file, OLD_PIN).unwrap();
    let (code, out, err) = cli_pending(fx.root(), &args, Some(&extra), Some(&file));
    assert_eq!(code, 0, "{out}{err}");
    assert!(
        out.contains("assumption `code-coverage-snapshot-while-logging` (al-runner #5806, waiting since 2026-10-20): the pin landed: remove the assumption and cite the pin"),
        "{out}{err}"
    );
    // The check prints the edits the person applies, and why the tool does not.
    assert!(
        out.contains(
            "  edit: delete crates/al-builtins/src/assumptions/code-coverage-snapshot-while-logging.rs (registry variant "
        ),
        "{out}{err}"
    );
    let cite = concat!("  edit: cite `", "corpus", r#":"Awaiting Fixture Tests"` where"#);
    assert!(out.contains(cite), "{out}{err}");
    assert!(
        out.contains(
            "  cannot: code-coverage-snapshot-while-logging: the entry does not set `awaited_cover_gates: true`"
        ),
        "{out}{err}"
    );
    assert!(!out.contains("  applied: "), "{out}{err}");
    assert!(entry_file(&fx).is_file(), "the entry file was deleted");
    // The entry is listed once per area (id, area, corpus pin, issue not linked yet), and the area line names it.
    let listed = std::fs::read_to_string(&file).unwrap();
    let want = format!("code-coverage-snapshot-while-logging (root) {} -\n", pin(fx.root()));
    assert!(listed.starts_with(&same_pin) && listed.ends_with(&want), "{listed}");
    assert!(
        out.contains("\npending-remove (root): ")
            && out.contains("(assumption `code-coverage-snapshot-while-logging`)"),
        "{out}{err}"
    );
    // The listed entry passes the plain check too; the list keeps its pin and issue link at the next bump.
    let linked = listed.replace(" -\n", " 77\n");
    std::fs::write(&file, &linked).unwrap();
    let (code, out, err) = cli_pending(fx.root(), &args, Some(&extra), Some(&file));
    assert_eq!(code, 0, "{out}{err}");
    assert_eq!(std::fs::read_to_string(&file).unwrap(), linked);
    let (code, out, err) = cli_pending(fx.root(), &["--awaiting-assumptions"], Some(&extra), Some(&file));
    assert_eq!(code, 0, "{out}{err}");
    // Removed by a person: its row is stale until it is deleted.
    let (code, out, err) = cli_pending(fx.root(), &["--awaiting-assumptions"], Some(""), Some(&file));
    assert_eq!(code, 1, "{out}{err}");
    assert!(
        out.contains("is listed in metrics/awaiting-pending.txt as a pending removal but"),
        "{out}{err}"
    );
    let update = ["--awaiting-assumptions", "--update-awaiting-pending"];
    let (code, _, _) = cli_pending(fx.root(), &update, Some(""), Some(&file));
    assert_eq!(code, 0);
    assert!(!std::fs::read_to_string(&file).unwrap().contains("code-coverage"));
}

/// ADR-081 decision 3: a removal the tool can do alone (the injected entry sets `awaited_cover_gates` with a fifth field
/// `cover-gates`) is still applied by `--apply-removals`: the entry file goes and nothing is listed. Without the flag
/// the run is a dry run that names it and fails, as before.
#[test]
fn an_automatic_removal_is_applied_and_not_listed() {
    let fx = Fixture::new();
    let extra = format!("code-coverage-snapshot-while-logging;5806;2026-10-20;{FX_PRESENT};cover-gates");
    let entry = entry_file(&fx);
    let (code, out, err) = cli_fx(&fx, &["--awaiting-assumptions"], Some(&extra));
    assert_eq!(code, 1, "{out}{err}");
    assert!(out.contains("run with --apply-removals"), "{out}{err}");
    assert!(entry.is_file(), "a dry run deleted the entry file");
    let args = [
        "--awaiting-assumptions",
        "--update-awaiting-pending",
        "--apply-removals",
    ];
    let (code, out, err) = cli_fx(&fx, &args, Some(&extra));
    assert_eq!(code, 0, "{out}{err}");
    assert!(out.contains("removed by the bump tool (ADR-081)"), "{out}{err}");
    assert!(out.contains("  applied: "), "{out}{err}");
    assert!(!entry.exists(), "the entry file stayed");
    assert!(!out.contains("pending-remove "), "{out}{err}");
}

/// Review of PR 10785 round 7, HIGH 1: the combined command decides first whether the run may publish the new pin. A
/// partial run (one test of two awaited by the manual entry) may not, so the automatic removal of the other entry edits
/// no file either: the registry file and the list stay, and the complete retry applies the removal and adds the manual
/// row.
#[test]
fn a_refused_pin_update_applies_no_automatic_removal_and_the_retry_does() {
    let fx = Fixture::new();
    let auto = format!("code-coverage-snapshot-while-logging;5806;2026-10-20;{FX_PRESENT}/Fixture_Passes;cover-gates");
    let manual = format!("manual-entry-of-round-7;5806;2026-10-21;{FX_PRESENT}");
    let extra = format!("{auto}|{manual}");
    let dir = tempfile::tempdir().unwrap();
    let file = list_file(&dir, OLD_PIN);
    let flags = [
        "--awaiting-assumptions",
        "--update-awaiting-pending",
        "--apply-removals",
    ];
    let mut partial = flags.to_vec();
    partial.extend(["--explain", "Fixture_Passes"]);
    let (code, out, err) = cli_pending(fx.root(), &partial, Some(&extra), Some(&file));
    assert_ne!(code, 0, "{out}{err}");
    assert!(err.contains("no new pin is published"), "{out}{err}");
    assert!(!out.contains("  applied: "), "{out}{err}");
    assert!(entry_file(&fx).is_file(), "the entry file was deleted: {out}{err}");
    assert_eq!(std::fs::read_to_string(&file).unwrap(), OLD_PIN, "{out}{err}");
    let (code, out, err) = cli_pending(fx.root(), &flags, Some(&extra), Some(&file));
    assert_eq!(code, 0, "{out}{err}");
    assert!(out.contains("  applied: "), "{out}{err}");
    assert!(!entry_file(&fx).exists(), "the entry file stayed");
    let want = format!("manual-entry-of-round-7 (root) {} -\n", pin(fx.root()));
    assert!(std::fs::read_to_string(&file).unwrap().ends_with(&want), "{out}{err}");
}

/// Review of PR 10785 round 9 (rounds 6 to 8 each found one more write point): the combined command writes the list,
/// the files an automatic removal rewrites and the entry files. A write that fails at any of them must leave a state
/// that the complete retry with the same binary finishes. The table puts a read-only target at each write point in
/// turn: the folder of the list (round 8's case), the folder of a rewritten source file (its own mode does not matter: the file is replaced by a rename), the folder of the entry file.
#[test]
fn a_failed_write_at_any_step_of_the_combined_command_is_finished_by_the_retry() {
    const MARK: &str = "crates/mark.rs";
    // The target made read-only, relative to the fixture root or the list folder (`None`: the list folder).
    for target in [None, Some("crates"), Some("crates/al-builtins/src/assumptions")] {
        run_failed_write_case(target, false);
    }
    // A write that fails while the source is replaced (round 9, HIGH 1): the temporary file of the source cannot be
    // created, as if the disk ran out after the target existed. The source stays whole and the retry finishes.
    run_failed_write_case(Some(MARK), true);
}

/// One row of the table above. With `blocked_temp` the temporary file of `target` is a folder, so the write fails.
fn run_failed_write_case(target: Option<&str>, blocked_temp: bool) {
    const MARK: &str = "crates/mark.rs";
    let variant = "CodeCoverageSnapshotWhileLogging";
    let source = format!(
        "fn f() {{\n    let x = 1;\n    crate::assumptions::assume(crate::assumptions::Assumption::{variant});\n    g(x)\n}}\n"
    );
    let flags = [
        "--awaiting-assumptions",
        "--update-awaiting-pending",
        "--apply-removals",
    ];
    {
        let fx = Fixture::new();
        std::fs::write(fx.root().join(MARK), &source).unwrap();
        let auto = format!("code-coverage-snapshot-while-logging;5806;2026-10-20;{FX_PRESENT};cover-gates");
        let manual = format!("manual-entry-of-round-9;5806;2026-10-21;{FX_PRESENT}");
        let extra = format!("{auto}|{manual}");
        let dir = tempfile::tempdir().unwrap();
        let sub = dir.path().join("list");
        std::fs::create_dir(&sub).unwrap();
        let file = sub.join("awaiting-pending.txt");
        std::fs::write(&file, OLD_PIN).unwrap();
        let locked = target.map_or(sub.clone(), |t| fx.root().join(t));
        let set = |readonly: bool| {
            let mut perm = std::fs::metadata(&locked).unwrap().permissions();
            #[allow(clippy::permissions_set_readonly_false)]
            perm.set_readonly(readonly);
            std::fs::set_permissions(&locked, perm).unwrap();
        };
        let temp = fx.root().join("crates/.mark.rs.tmp");
        if blocked_temp {
            std::fs::create_dir(&temp).unwrap();
        } else {
            set(true);
        }
        let (code, out, err) = cli_pending(fx.root(), &flags, Some(&extra), Some(&file));
        if blocked_temp {
            assert_eq!(
                std::fs::read_to_string(fx.root().join(MARK)).unwrap(),
                source,
                "{out}{err}"
            );
            std::fs::remove_dir(&temp).unwrap();
        } else {
            set(false);
        }
        let step = format!("read-only {target:?} (blocked temp {blocked_temp}): {out}{err}");
        assert_ne!(code, 0, "{step}");
        let (code, out, err) = cli_pending(fx.root(), &flags, Some(&extra), Some(&file));
        assert_eq!(code, 0, "retry after {step} -> {out}{err}");
        assert!(!entry_file(&fx).exists(), "entry file stayed after {step}");
        let left = std::fs::read_to_string(fx.root().join(MARK)).unwrap();
        assert!(!left.contains("Assumption::"), "mark stayed after {step}: {left}");
        let list = std::fs::read_to_string(&file).unwrap();
        let want = format!("manual-entry-of-round-9 (root) {} -\n", pin(fx.root()));
        assert!(
            list.starts_with(&format!("corpus {}\n", pin(fx.root()))),
            "{step}: {list}"
        );
        assert!(list.ends_with(&want), "{step}: {list}");
    }
}

/// Round 8's second case: at the current pin the list may not gain the manual entry's row. The list update refuses
/// before any file changes, so the automatic removal has deleted nothing and the run can be repeated after the cause is fixed.
#[test]
fn a_refused_list_update_at_the_current_pin_deletes_no_entry_file() {
    let fx = Fixture::new();
    let auto = format!("code-coverage-snapshot-while-logging;5806;2026-10-20;{FX_PRESENT};cover-gates");
    let manual = format!("manual-entry-of-round-9;5806;2026-10-21;{FX_PRESENT}");
    let extra = format!("{auto}|{manual}");
    let dir = tempfile::tempdir().unwrap();
    let same = format!("corpus {}\n", pin(fx.root()));
    let file = list_file(&dir, &same);
    let flags = [
        "--awaiting-assumptions",
        "--update-awaiting-pending",
        "--apply-removals",
    ];
    let (code, out, err) = cli_pending(fx.root(), &flags, Some(&extra), Some(&file));
    assert_ne!(code, 0, "{out}{err}");
    assert!(
        err.contains("no entry may be added") || out.contains("no entry may be added"),
        "{out}{err}"
    );
    assert!(entry_file(&fx).is_file(), "the entry file was deleted: {out}{err}");
    assert_eq!(std::fs::read_to_string(&file).unwrap(), same);
}

/// ADR-081 amendment 2 (review of PR 10785, HIGH 2): an otherwise automatic removal whose awaited test real BC skipped
/// on BC 27.5 is not applied by itself: the version has no pin for the shape. It is listed as a manual removal.
#[test]
fn an_automatic_removal_with_a_skipped_version_is_left_to_a_person() {
    let fx = Fixture::new();
    mark_oracle_case(&fx, 27, "skipped");
    let extra = format!("code-coverage-snapshot-while-logging;5806;2026-10-20;{FX_PRESENT};cover-gates");
    let dir = tempfile::tempdir().unwrap();
    let file = list_file(&dir, OLD_PIN);
    let args = [
        "--awaiting-assumptions",
        "--update-awaiting-pending",
        "--apply-removals",
    ];
    let (code, out, err) = cli_pending(fx.root(), &args, Some(&extra), Some(&file));
    assert_eq!(code, 0, "{out}{err}");
    assert!(!out.contains("  applied: "), "{out}{err}");
    assert!(
        out.contains("  cannot: code-coverage-snapshot-while-logging: real BC skipped awaited test(s) on a version")
            && out.contains("Fixture_AlsoPasses on BC 27.5"),
        "{out}{err}"
    );
    assert!(entry_file(&fx).is_file(), "the entry file was deleted");
    assert!(
        std::fs::read_to_string(&file)
            .unwrap()
            .contains("code-coverage-snapshot-while-logging (root) "),
        "not listed"
    );
}

/// Review of PR 10785 round 2, HIGH 3: a run of one BC version never supplies the skipped row of another, so
/// `--apply-removals` needs every configured version: the entry file and the list stay as they were.
#[test]
fn applying_removals_needs_every_configured_version() {
    let fx = Fixture::new();
    mark_oracle_case(&fx, 27, "skipped");
    let extra = format!("code-coverage-snapshot-while-logging;5806;2026-10-20;{FX_PRESENT};cover-gates");
    let dir = tempfile::tempdir().unwrap();
    let before = format!("corpus {}\n", pin(fx.root()));
    let file = list_file(&dir, &before);
    let args = ["--awaiting-assumptions", "--bc-version", "29", "--apply-removals"];
    let (code, out, err) = cli_pending(fx.root(), &args, Some(&extra), Some(&file));
    assert_ne!(code, 0, "{out}{err}");
    assert!(
        err.contains("--apply-removals needs every configured BC version"),
        "{out}{err}"
    );
    assert!(entry_file(&fx).is_file(), "the entry file was deleted");
    assert_eq!(std::fs::read_to_string(&file).unwrap(), before);
}

/// A list at the pin of `fx` with the linked row (first pin the same, issue 77) of the injected entry.
fn linked_list(fx: &Fixture) -> String {
    format!(
        "corpus {0}\n{1}code-coverage-snapshot-while-logging (root) {0} 77\n",
        pin(fx.root()),
        al_test_cli::awaiting_pending_removal::HEADER
    )
}

/// Review of PR 10785 rounds 4 to 6: the rows of a list are dropped or changed only when the run compared the awaited
/// tests of their entry on every configured version, whatever flag made it stop early. The linked row (first pin and
/// issue 77) of an entry stays when the run stops before it ran a test (`--explain`, `--fetch-deps`), and
/// `--apply-removals` removes nothing then. The control, a whole run, keeps the row too (the entry still has a
/// manual removal) and applies an automatic removal.
#[test]
fn a_run_that_compared_no_awaited_test_keeps_the_linked_rows() {
    let early: [&[&str]; 4] = [
        &["--explain", "Fixture_AlsoPasses"],
        &["--fetch-deps"],
        &["--explain", "Fixture_Passes", "--apply-removals"],
        &["--fetch-deps", "--apply-removals"],
    ];
    for gates in ["", ";cover-gates"] {
        for flags in early {
            let fx = Fixture::new();
            let extra = format!("code-coverage-snapshot-while-logging;5806;2026-10-20;{FX_PRESENT}{gates}");
            let dir = tempfile::tempdir().unwrap();
            let text = linked_list(&fx);
            let file = list_file(&dir, &text);
            let mut args = vec!["--awaiting-assumptions", "--update-awaiting-pending"];
            args.extend(flags);
            let (code, out, err) = cli_pending(fx.root(), &args, Some(&extra), Some(&file));
            assert_eq!(code, 0, "{flags:?}: {out}{err}");
            assert_eq!(std::fs::read_to_string(&file).unwrap(), text, "{flags:?}: {out}{err}");
            assert!(entry_file(&fx).is_file(), "{flags:?}: the entry file was deleted");
            // The plain check does not call the unjudged row stale.
            let (code, out, err) = cli_pending(
                fx.root(),
                &["--awaiting-assumptions", "--fetch-deps"],
                Some(&extra),
                Some(&file),
            );
            assert_eq!(code, 0, "{flags:?}: {out}{err}");
        }
    }
    // The control: a whole run on the same list keeps the row with its pin and issue link.
    let fx = Fixture::new();
    let extra = format!("code-coverage-snapshot-while-logging;5806;2026-10-20;{FX_PRESENT}");
    let dir = tempfile::tempdir().unwrap();
    let text = linked_list(&fx);
    let file = list_file(&dir, &text);
    let args = ["--awaiting-assumptions", "--update-awaiting-pending"];
    let (code, out, err) = cli_pending(fx.root(), &args, Some(&extra), Some(&file));
    assert_eq!(code, 0, "{out}{err}");
    assert_eq!(std::fs::read_to_string(&file).unwrap(), text);
}

/// Review of PR 10785 round 6, HIGH 1: a run that compared no awaited test (a dependency fetch, `--explain`) publishes
/// no new pin, because the new pin closes the window in which a bump adds rows. The old list stays whole, and the
/// complete retry at the same old pin adds the row of the manual removal.
#[test]
fn an_early_run_at_a_new_pin_publishes_nothing_and_the_retry_adds_the_row() {
    let early: [&[&str]; 2] = [&["--fetch-deps"], &["--explain", "Fixture_AlsoPasses"]];
    for flags in early {
        let fx = Fixture::new();
        let extra = format!("code-coverage-snapshot-while-logging;5806;2026-10-20;{FX_PRESENT}");
        let dir = tempfile::tempdir().unwrap();
        let file = list_file(&dir, OLD_PIN);
        let mut args = vec!["--awaiting-assumptions", "--update-awaiting-pending"];
        args.extend(flags);
        let (code, out, err) = cli_pending(fx.root(), &args, Some(&extra), Some(&file));
        assert_ne!(code, 0, "{flags:?}: {out}{err}");
        assert!(err.contains("no new pin is published"), "{flags:?}: {out}{err}");
        assert_eq!(
            std::fs::read_to_string(&file).unwrap(),
            OLD_PIN,
            "{flags:?}: {out}{err}"
        );
        let whole = ["--awaiting-assumptions", "--update-awaiting-pending"];
        let (code, out, err) = cli_pending(fx.root(), &whole, Some(&extra), Some(&file));
        assert_eq!(code, 0, "{flags:?}: {out}{err}");
        let want = format!("code-coverage-snapshot-while-logging (root) {} -\n", pin(fx.root()));
        assert!(
            std::fs::read_to_string(&file).unwrap().ends_with(&want),
            "{flags:?}: {out}{err}"
        );
    }
}

/// Review of PR 10785 round 6, HIGH 2: only a test that ran records a serving-pending id. A failing test of a partial
/// run (`--explain` of one test of the awaited codeunit) is no evidence for the entry: no id, no `pending-serve` line;
/// the complete run lists it.
#[test]
fn a_partial_run_records_no_serving_pending_id() {
    let fx = Fixture::new();
    let extra = format!("code-coverage-snapshot-while-logging;5806;2026-10-20;{FX_PRESENT}");
    let al = fx.root().join("corpus/tests/al-language/Fixture.al");
    let text = std::fs::read_to_string(&al).unwrap();
    std::fs::write(&al, text.replace("Text <> 'ab'", "Text <> 'ac'")).unwrap();
    let dir = tempfile::tempdir().unwrap();
    let same_pin = format!("corpus {}\n", pin(fx.root()));
    let file = list_file(&dir, &same_pin);
    // The same pin: the check and the update see no evidence, so neither adds nor rejects an id.
    for args in [
        &["--awaiting-assumptions", "--explain", "Fixture_AlsoPasses"][..],
        &[
            "--awaiting-assumptions",
            "--update-awaiting-pending",
            "--explain",
            "Fixture_AlsoPasses",
        ][..],
    ] {
        let (code, out, err) = cli_pending(fx.root(), args, Some(&extra), Some(&file));
        assert_eq!(code, 0, "{args:?}: {out}{err}");
        assert!(!out.contains("pending-serve"), "{args:?}: {out}{err}");
        assert_eq!(std::fs::read_to_string(&file).unwrap(), same_pin);
    }
    // The new pin: a partial run publishes nothing.
    std::fs::write(&file, OLD_PIN).unwrap();
    let args = [
        "--awaiting-assumptions",
        "--update-awaiting-pending",
        "--explain",
        "Fixture_AlsoPasses",
    ];
    let (code, out, err) = cli_pending(fx.root(), &args, Some(&extra), Some(&file));
    assert_ne!(code, 0, "{out}{err}");
    assert_eq!(std::fs::read_to_string(&file).unwrap(), OLD_PIN);
    // The complete run lists it.
    let (code, out, err) = cli_pending(
        fx.root(),
        &["--awaiting-assumptions"],
        Some(&extra),
        Some(&list_file(&tempfile::tempdir().unwrap(), &same_pin)),
    );
    assert_eq!(code, 1, "{out}{err}");
    assert!(out.contains("pending-serve"), "{out}{err}");
    let (code, out, err) = cli_pending(fx.root(), &args[..2], Some(&extra), Some(&file));
    assert_eq!(code, 0, "{out}{err}");
    assert!(
        std::fs::read_to_string(&file)
            .unwrap()
            .contains("\ncode-coverage-snapshot-while-logging\n")
    );
}

/// Review of PR 10785 round 5, MED 1 (and round 4): the serving ids, the removal rows and the pin are one file replaced
/// by one rename, so a write that fails leaves the old file, its pin and its rows, whole. A folder that cannot take the
/// temporary file fails the run; the retry with the folder writable lists the entry.
#[test]
fn a_failed_list_write_leaves_the_old_list_whole() {
    for landed in [FX_PRESENT, MISSING_FX] {
        let fx = Fixture::new();
        let extra = format!("code-coverage-snapshot-while-logging;5806;2026-10-20;{landed}");
        let dir = tempfile::tempdir().unwrap();
        let sub = dir.path().join("list");
        std::fs::create_dir(&sub).unwrap();
        let old = format!("{OLD_PIN}gone\ngone-too x 0000 9\n");
        let file = sub.join("awaiting-pending.txt");
        std::fs::write(&file, &old).unwrap();
        let mut perm = std::fs::metadata(&sub).unwrap().permissions();
        perm.set_readonly(true);
        std::fs::set_permissions(&sub, perm.clone()).unwrap();
        let args = ["--awaiting-assumptions", "--update-awaiting-pending"];
        let (code, out, err) = cli_pending(fx.root(), &args, Some(&extra), Some(&file));
        #[allow(clippy::permissions_set_readonly_false)]
        perm.set_readonly(false);
        std::fs::set_permissions(&sub, perm).unwrap();
        assert_ne!(code, 0, "{out}{err}");
        assert_eq!(std::fs::read_to_string(&file).unwrap(), old, "{out}{err}");
        assert_eq!(std::fs::read_dir(&sub).unwrap().count(), 1, "a temporary file stayed");
        let (code, out, err) = cli_pending(fx.root(), &args, Some(&extra), Some(&file));
        assert_eq!(code, 0, "{out}{err}");
        assert!(
            std::fs::read_to_string(&file)
                .unwrap()
                .starts_with(&format!("corpus {}", pin(fx.root())))
        );
    }
}

/// The corpus pin of `oracle/oracle.toml` of the root.
fn pin(root: &Path) -> String {
    let toml = std::fs::read_to_string(root.join("oracle/oracle.toml")).unwrap();
    let line = toml.lines().find(|l| l.starts_with("corpus_commit")).unwrap();
    line.split('"').nth(1).unwrap().to_string()
}

/// ADR-081 decision 2: awaited tests that do not run are serving pending, listed per area; they fail the check only
/// while `metrics/awaiting-pending.txt` does not list the entry, and only a new pin adds it.
#[test]
fn awaited_tests_not_run_are_serving_pending_and_only_a_bump_lists_them() {
    let fx = Fixture::new();
    let root = fx.root();
    let extra = format!("code-coverage-snapshot-while-logging;5806;2020-01-02;{FX_NOT_RUN}");
    let dir = tempfile::tempdir().unwrap();
    let file = dir.path().join("awaiting-pending.txt");
    std::fs::write(&file, format!("corpus {}\n", pin(root))).unwrap();
    let (code, out, err) = cli_pending(root, &["--awaiting-assumptions"], Some(&extra), Some(&file));
    assert_eq!(code, 1, "{out}{err}");
    assert!(
        out.contains("serving pending: 3 awaited test(s) do not run yet"),
        "{out}{err}"
    );
    let line = concat!(
        "\npending-serve record: ",
        "corpus",
        r#":"Awaiting Fixture Needs App"/"#
    );
    assert!(out.contains(line), "{out}{err}");
    assert!(
        out.contains("does not list it: only a corpus bump adds an entry"),
        "{out}{err}"
    );
    // At the same pin the update may not add it.
    let update = ["--awaiting-assumptions", "--update-awaiting-pending"];
    let (code, out, err) = cli_pending(root, &update, Some(&extra), Some(&file));
    assert_ne!(code, 0, "{out}{err}");
    assert!(
        err.contains("the corpus pin did not move, so no entry may be added"),
        "{out}{err}"
    );
    // At a new pin (a bump) it adds it, and the check then passes.
    std::fs::write(&file, "corpus 0000000\n").unwrap();
    let (code, out, err) = cli_pending(root, &update, Some(&extra), Some(&file));
    assert_eq!(code, 0, "{out}{err}");
    assert_eq!(
        std::fs::read_to_string(&file).unwrap(),
        format!("corpus {}\ncode-coverage-snapshot-while-logging\n", pin(root))
    );
    let (code, out, err) = cli_pending(root, &["--awaiting-assumptions"], Some(&extra), Some(&file));
    assert_eq!(code, 0, "{out}{err}");
    let (code, out, err) = cli_pending(
        root,
        &["--awaiting-assumptions", "--summary"],
        Some(&extra),
        Some(&file),
    );
    assert_eq!(code, 0, "{out}{err}");
    assert!(
        out.contains("since 2020-01-02, pin landed, serving pending)"),
        "{out}{err}"
    );
}

#[test]
fn a_partly_landed_pin_is_a_warning() {
    let extra = format!("code-coverage-snapshot-while-logging;5806;2026-10-20;{PRESENT},{MISSING}");
    let (code, out, err) = cli(&["--awaiting-assumptions"], Some(&extra));
    assert_eq!(code, 0, "{out}{err}");
    assert!(
        err.contains("warning: assumption `code-coverage-snapshot-while-logging`"),
        "{out}{err}"
    );
    assert!(err.contains(&format!("still missing: {MISSING}")), "{out}{err}");
}

#[test]
fn the_summary_is_one_line_oldest_first() {
    // Dates older than any real entry, so that real entries do not come between them.
    let extra = format!(
        "code-coverage-snapshot-while-logging;5806;2020-01-02;{MISSING}|query-closed-after-last-row;5807;2020-01-01;{PRESENT}"
    );
    let (code, out, err) = cli(&["--awaiting-assumptions", "--summary"], Some(&extra));
    assert_eq!(code, 0, "{out}{err}");
    let line = out
        .lines()
        .find(|l| l.starts_with("awaiting assumptions: "))
        .unwrap_or_default();
    assert!(
        line.contains("oldest first: query-closed-after-last-row (al-runner #5807, since 2020-01-01, pin landed, act now); code-coverage-snapshot-while-logging (al-runner #5806, since 2020-01-02, waiting)"),
        "{out}{err}"
    );
}

/// An awaited test of a codeunit that is already in the corpus (`"<codeunit>"/<test>`): the pin lands when the test
/// is there (al-runner issue 5788, whose pin adds tests to an existing isolation probe file).
#[test]
fn an_awaited_test_of_a_present_file_waits_until_the_test_is_there() {
    let fx = Fixture::new();
    let extra = format!("code-coverage-snapshot-while-logging;5806;2020-01-02;{FX_PRESENT}/Fixture_NoSuchAwaitedTest");
    let (code, out, err) = cli_fx(&fx, &["--awaiting-assumptions", "--summary"], Some(&extra));
    assert_eq!(code, 0, "{out}{err}");
    assert!(
        out.contains("code-coverage-snapshot-while-logging (al-runner #5806, since 2020-01-02, waiting)"),
        "{out}{err}"
    );
    let extra = format!("code-coverage-snapshot-while-logging;5806;2020-01-02;{FX_PRESENT}/fixture_passes");
    let (code, out, err) = cli_fx(&fx, &["--awaiting-assumptions"], Some(&extra));
    assert_eq!(code, 0, "{out}{err}");
    assert!(
        out.contains("assumption `code-coverage-snapshot-while-logging` (al-runner #5806, waiting since 2020-01-02): the pin landed: remove the assumption and cite the pin"),
        "{out}{err}"
    );
    assert!(out.contains("1 awaited test(s) pass as on real BC"), "{out}{err}");
}

/// An awaited case is found by its codeunit's name, not by a path: a file that moved to another folder keeps its
/// entry landed instead of waiting for a path that will never exist.
#[test]
fn an_awaited_codeunit_is_found_by_name_wherever_its_file_is() {
    let extra = format!("code-coverage-snapshot-while-logging;5806;2020-01-02;{PRESENT}");
    let (code, out, err) = cli(&["--awaiting-assumptions", "--summary"], Some(&extra));
    assert_eq!(code, 0, "{out}{err}");
    assert!(
        out.contains("code-coverage-snapshot-while-logging (al-runner #5806, since 2020-01-02, pin landed, act now)"),
        "{out}{err}"
    );
}

/// A must-not-compile case is awaited by its stem (`mnc.rs`): present when `cases/<stem>.al` is in the corpus.
#[test]
fn an_awaited_must_not_compile_case_is_found_by_its_stem() {
    let extra = "code-coverage-snapshot-while-logging;5806;2020-01-02;must-not-compile:0001-pageext-nonprotected-base-var,must-not-compile:9999-no-such-case";
    let (code, out, err) = cli(&["--awaiting-assumptions", "--summary"], Some(extra));
    assert_eq!(code, 0, "{out}{err}");
    assert!(
        out.contains("code-coverage-snapshot-while-logging (al-runner #5806, since 2020-01-02, 1 of 2 cases landed)"),
        "{out}{err}"
    );
}

/// An awaited case that is neither form is an error, not an entry that waits forever.
#[test]
fn an_awaited_path_is_refused_with_the_forms() {
    let extra = format!("code-coverage-snapshot-while-logging;5806;2020-01-02;{PRESENT_FILE}");
    let (code, out, err) = cli(&["--awaiting-assumptions", "--summary"], Some(&extra));
    assert_ne!(code, 0, "{out}{err}");
    assert!(
        err.contains("is not a pending corpus citation") && err.contains("must-not-compile:<stem>"),
        "{out}{err}"
    );
}

/// A landed must-not-compile case is compiled and gets a verdict (issue 9622): a case the front end rejects with the
/// expected codes says remove the assumption; a listed known gap (other codes on BC 29) says fix the code, and names
/// each version.
#[test]
fn a_landed_must_not_compile_case_is_compiled_for_its_verdict() {
    let extra =
        "code-coverage-snapshot-while-logging;5806;2020-01-02;must-not-compile:0001-pageext-nonprotected-base-var";
    let (code, out, err) = cli(&["--awaiting-assumptions"], Some(extra));
    assert_eq!(code, 0, "{out}{err}");
    assert!(
        out.contains("assumption `code-coverage-snapshot-while-logging` (al-runner #5806, waiting since 2020-01-02): the pin landed: remove the assumption and cite the pin"),
        "{out}{err}"
    );
    // `29 0453-tableconnectiontype-query` is in tests/must-not-compile-known-gaps.txt.
    let extra = "code-coverage-snapshot-while-logging;5806;2020-01-02;must-not-compile:0453-tableconnectiontype-query";
    let (code, out, err) = cli(&["--awaiting-assumptions"], Some(extra));
    assert_eq!(code, 1, "{out}{err}");
    assert!(
        out.contains("the pin contradicts the assumption: fix the code")
            && out.contains("must-not-compile:0453-tableconnectiontype-query on BC ")
            && out.contains(" (expected [AL0132], got [])"),
        "{out}{err}"
    );
}

/// A landed test codeunit that only the BC 28 oracle records (the isolation-probe suites have no BC 29 file) is
/// checked on BC 28: the check gives a verdict instead of warning that the newest oracle lacks it (review r1 of
/// PR 9637, HIGH 1).
#[test]
fn a_pin_recorded_on_another_version_is_checked_there() {
    let fx = Fixture::new();
    let extra = format!("code-coverage-snapshot-while-logging;5806;2020-01-02;{FX_BC28_ONLY}");
    let (code, out, err) = cli_fx(&fx, &["--awaiting-assumptions"], Some(&extra));
    assert_eq!(code, 0, "{out}{err}");
    assert!(
        out.contains("assumption `code-coverage-snapshot-while-logging` (al-runner #5806, waiting since 2020-01-02): "),
        "{out}{err}"
    );
    assert!(out.contains("2 awaited test(s) pass as on real BC"), "{out}{err}");
    assert!(
        !err.contains("`code-coverage-snapshot-while-logging` (al-runner #5806): the pin landed"),
        "{out}{err}"
    );
}

/// ADR-081 decision 2: the pending set of a run on some BC versions is partial (an entry may be pending on the other
/// majors only), so such a run neither checks nor rewrites the global `metrics/awaiting-pending.txt`.
#[test]
fn a_partial_version_selection_leaves_the_pending_file_alone() {
    let dir = tempfile::tempdir().unwrap();
    let file = dir.path().join("awaiting-pending.txt");
    let listed = format!("corpus {}\ncode-coverage-snapshot-while-logging\n", pin(&root()));
    std::fs::write(&file, &listed).unwrap();
    // Neighbor: with every version the listed id that is not pending is a stale line.
    let (code, out, err) = cli_pending(&root(), &["--awaiting-assumptions"], Some(""), Some(&file));
    assert_eq!(code, 1, "{out}{err}");
    // Only BC 29 ran: the id may be pending on BC 28 only, so the file is not judged.
    let (code, out, err) = cli_pending(
        &root(),
        &["--awaiting-assumptions", "--bc-version", "29"],
        Some(""),
        Some(&file),
    );
    assert_eq!(code, 0, "{out}{err}");
    // The rewrite is refused, and the file stays as it was.
    let update = [
        "--awaiting-assumptions",
        "--update-awaiting-pending",
        "--bc-version",
        "29",
    ];
    let (code, out, err) = cli_pending(&root(), &update, Some(""), Some(&file));
    assert_ne!(code, 0, "{out}{err}");
    assert!(
        err.contains("--update-awaiting-pending needs every configured BC version"),
        "{out}{err}"
    );
    assert_eq!(std::fs::read_to_string(&file).unwrap(), listed);
}
