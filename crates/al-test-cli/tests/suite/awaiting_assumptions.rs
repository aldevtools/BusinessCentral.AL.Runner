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
    cli_with(root, args, extra, pending, None)
}

/// `cli_pending` with `metrics/awaiting-pending-removal.txt` replaced by `removal` (`AL_AWAITING_REMOVAL_FILE`); with
/// `None`, by a file that lists nothing.
fn cli_with(
    root: &Path,
    args: &[&str],
    extra: Option<&str>,
    pending: Option<&Path>,
    removal: Option<&Path>,
) -> (i32, String, String) {
    let empty = tempfile::tempdir().unwrap();
    let removal = removal.map_or_else(
        || {
            let file = empty.path().join("awaiting-pending-removal.txt");
            std::fs::write(&file, "# no pending removal\n").unwrap();
            file
        },
        Path::to_path_buf,
    );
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
    cmd.env("AL_AWAITING_REMOVAL_FILE", removal);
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

/// ADR-081 decision 3 (amended 2026-12-13): a landed entry whose tests pass and whose removal the tool cannot do
/// alone (no `awaited_cover_gates`) does not fail the check: the check prints the edits and a `pending-remove` line per
/// area, and `--update-awaiting-pending` lists it in `metrics/awaiting-pending-removal.txt` with the area and the pin.
#[test]
fn a_removal_the_tool_cannot_do_alone_is_listed_and_does_not_fail() {
    let fx = Fixture::new();
    let extra = format!("code-coverage-snapshot-while-logging;5806;2026-10-20;{FX_PRESENT}");
    let dir = tempfile::tempdir().unwrap();
    let file = dir.path().join("awaiting-pending-removal.txt");
    std::fs::write(&file, "# nothing yet\n").unwrap();
    let args = [
        "--awaiting-assumptions",
        "--update-awaiting-pending",
        "--apply-removals",
    ];
    // The corpus pin moved since the lists were written: a bump may add. At the same pin it may not (ADR-081).
    let (code, out, err) = cli_with(fx.root(), &args, Some(&extra), None, Some(&file));
    assert_ne!(code, 0, "{out}{err}");
    assert!(
        out.contains("no entry may be added") || err.contains("no entry may be added"),
        "{out}{err}"
    );
    assert_eq!(
        std::fs::read_to_string(&file).unwrap(),
        "# nothing yet\n",
        "the list was written"
    );
    let older = dir.path().join("awaiting-pending.txt");
    std::fs::write(&older, "corpus 0000000000000000000000000000000000000000\n").unwrap();
    let (code, out, err) = cli_with(fx.root(), &args, Some(&extra), Some(&older), Some(&file));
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
    let entry = fx
        .root()
        .join("crates/al-builtins/src/assumptions/code-coverage-snapshot-while-logging.rs");
    assert!(entry.is_file(), "the entry file was deleted");
    // The entry is listed once per area (id, area, corpus pin, issue not linked yet), and the area line names it.
    let listed = std::fs::read_to_string(&file).unwrap();
    let want = format!("code-coverage-snapshot-while-logging (root) {} -\n", pin(fx.root()));
    assert!(listed.ends_with(&want), "{listed}");
    assert!(
        out.contains("\npending-remove (root): ")
            && out.contains("(assumption `code-coverage-snapshot-while-logging`)"),
        "{out}{err}"
    );
    // The listed entry passes the plain check too; the file keeps its pin and issue link at the next bump.
    let linked = listed.replace(" -\n", " 77\n");
    std::fs::write(&file, &linked).unwrap();
    let (code, out, err) = cli_with(fx.root(), &args, Some(&extra), None, Some(&file));
    assert_eq!(code, 0, "{out}{err}");
    assert_eq!(std::fs::read_to_string(&file).unwrap(), linked);
    // A deletion at the same pin works too.
    let (code, out, err) = cli_with(fx.root(), &["--awaiting-assumptions"], Some(&extra), None, Some(&file));
    assert_eq!(code, 0, "{out}{err}");
    // Removed by a person: its line is stale until it is deleted.
    let (code, out, err) = cli_with(fx.root(), &["--awaiting-assumptions"], Some(""), None, Some(&file));
    assert_eq!(code, 1, "{out}{err}");
    assert!(
        out.contains("is listed in metrics/awaiting-pending-removal.txt but"),
        "{out}{err}"
    );
    let (code, _, _) = cli_with(
        fx.root(),
        &["--awaiting-assumptions", "--update-awaiting-pending"],
        Some(""),
        None,
        Some(&file),
    );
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
    let dir = tempfile::tempdir().unwrap();
    let file = dir.path().join("awaiting-pending-removal.txt");
    std::fs::write(&file, "# nothing yet\n").unwrap();
    let entry = fx
        .root()
        .join("crates/al-builtins/src/assumptions/code-coverage-snapshot-while-logging.rs");
    let (code, out, err) = cli_with(fx.root(), &["--awaiting-assumptions"], Some(&extra), None, Some(&file));
    assert_eq!(code, 1, "{out}{err}");
    assert!(out.contains("run with --apply-removals"), "{out}{err}");
    assert!(entry.is_file(), "a dry run deleted the entry file");
    let args = [
        "--awaiting-assumptions",
        "--update-awaiting-pending",
        "--apply-removals",
    ];
    let (code, out, err) = cli_with(fx.root(), &args, Some(&extra), None, Some(&file));
    assert_eq!(code, 0, "{out}{err}");
    assert!(out.contains("removed by the bump tool (ADR-081)"), "{out}{err}");
    assert!(out.contains("  applied: "), "{out}{err}");
    assert!(!entry.exists(), "the entry file stayed");
    assert!(!out.contains("pending-remove "), "{out}{err}");
    assert!(!std::fs::read_to_string(&file).unwrap().contains("code-coverage"));
}

/// ADR-081 amendment 2 (review of PR 10785, HIGH 2): an otherwise automatic removal whose awaited test real BC skipped
/// on BC 27.5 is not applied by itself: the version has no pin for the shape. It is listed as a manual removal.
#[test]
fn an_automatic_removal_with_a_skipped_version_is_left_to_a_person() {
    let fx = Fixture::new();
    mark_oracle_case(&fx, 27, "skipped");
    let extra = format!("code-coverage-snapshot-while-logging;5806;2026-10-20;{FX_PRESENT};cover-gates");
    let dir = tempfile::tempdir().unwrap();
    let file = dir.path().join("awaiting-pending-removal.txt");
    std::fs::write(&file, "# nothing yet\n").unwrap();
    let older = dir.path().join("awaiting-pending.txt");
    std::fs::write(&older, "corpus 0000000000000000000000000000000000000000\n").unwrap();
    let args = [
        "--awaiting-assumptions",
        "--update-awaiting-pending",
        "--apply-removals",
    ];
    let (code, out, err) = cli_with(fx.root(), &args, Some(&extra), Some(&older), Some(&file));
    assert_eq!(code, 0, "{out}{err}");
    assert!(!out.contains("  applied: "), "{out}{err}");
    assert!(
        out.contains("  cannot: code-coverage-snapshot-while-logging: real BC skipped awaited test(s) on a version")
            && out.contains("Fixture_AlsoPasses on BC 27.5"),
        "{out}{err}"
    );
    let entry = fx
        .root()
        .join("crates/al-builtins/src/assumptions/code-coverage-snapshot-while-logging.rs");
    assert!(entry.is_file(), "the entry file was deleted");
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
    let file = dir.path().join("awaiting-pending-removal.txt");
    std::fs::write(&file, "# nothing yet\n").unwrap();
    let args = ["--awaiting-assumptions", "--bc-version", "29", "--apply-removals"];
    let (code, out, err) = cli_with(fx.root(), &args, Some(&extra), None, Some(&file));
    assert_ne!(code, 0, "{out}{err}");
    assert!(err.contains("--apply-removals needs a whole run"), "{out}{err}");
    let entry = fx
        .root()
        .join("crates/al-builtins/src/assumptions/code-coverage-snapshot-while-logging.rs");
    assert!(entry.is_file(), "the entry file was deleted");
    assert_eq!(std::fs::read_to_string(&file).unwrap(), "# nothing yet\n");
}

/// Review of PR 10785 round 4, HIGH 1: a selector hides the awaited row real BC skipped, so no selector may apply a
/// removal. The skipped BC 27 row and `--explain Fixture_Passes` keep the entry file and the list.
#[test]
fn applying_removals_needs_no_test_selector() {
    let selectors: [&[&str]; 5] = [
        &["--explain", "Fixture_Passes"],
        &["--test", "Fixture_Passes"],
        &["--codeunit", "50100"],
        &["--area", "anything"],
        &["--file", "anything.al"],
    ];
    for selector in selectors {
        let fx = Fixture::new();
        mark_oracle_case(&fx, 27, "skipped");
        let extra = format!("code-coverage-snapshot-while-logging;5806;2026-10-20;{FX_PRESENT};cover-gates");
        let dir = tempfile::tempdir().unwrap();
        let file = dir.path().join("awaiting-pending-removal.txt");
        std::fs::write(&file, "# nothing yet\n").unwrap();
        let mut args = vec!["--awaiting-assumptions", "--apply-removals"];
        args.extend(selector);
        let (code, out, err) = cli_with(fx.root(), &args, Some(&extra), None, Some(&file));
        assert_ne!(code, 0, "{selector:?}: {out}{err}");
        assert!(
            err.contains("--apply-removals needs a whole run"),
            "{selector:?}: {out}{err}"
        );
        let entry = fx
            .root()
            .join("crates/al-builtins/src/assumptions/code-coverage-snapshot-while-logging.rs");
        assert!(entry.is_file(), "{selector:?}: the entry file was deleted");
        assert_eq!(std::fs::read_to_string(&file).unwrap(), "# nothing yet\n");
    }
}

/// Review of PR 10785 round 2, MED 1: the two list writes share one pin. A removal list that cannot be written leaves
/// the serving list at its old pin, so the retry with the corpus unchanged still adds the same lines.
#[test]
fn a_failed_removal_list_write_keeps_the_pin_for_the_retry() {
    let fx = Fixture::new();
    let extra = format!("code-coverage-snapshot-while-logging;5806;2026-10-20;{FX_PRESENT}");
    let dir = tempfile::tempdir().unwrap();
    let older = dir.path().join("awaiting-pending.txt");
    let old = "corpus 0000000000000000000000000000000000000000\n";
    std::fs::write(&older, old).unwrap();
    // A read-only folder makes the write of the removal list fail; the list itself stays writable, so only a write
    // into a temporary file next to it (not into the list) can fail. Round 4, MED 1: the list is then as it was.
    let sub = dir.path().join("removal");
    std::fs::create_dir(&sub).unwrap();
    let file = sub.join("awaiting-pending-removal.txt");
    let rows = "# nothing yet\n";
    std::fs::write(&file, rows).unwrap();
    let mut perm = std::fs::metadata(&sub).unwrap().permissions();
    perm.set_readonly(true);
    std::fs::set_permissions(&sub, perm.clone()).unwrap();
    let args = ["--awaiting-assumptions", "--update-awaiting-pending"];
    let (code, out, err) = cli_with(fx.root(), &args, Some(&extra), Some(&older), Some(&file));
    assert_ne!(code, 0, "{out}{err}");
    assert_eq!(
        std::fs::read_to_string(&older).unwrap(),
        old,
        "the pin moved: {out}{err}"
    );
    assert_eq!(
        std::fs::read_to_string(&file).unwrap(),
        rows,
        "the list changed: {out}{err}"
    );
    #[allow(clippy::permissions_set_readonly_false)]
    perm.set_readonly(false);
    std::fs::set_permissions(&sub, perm).unwrap();
    let (code, out, err) = cli_with(fx.root(), &args, Some(&extra), Some(&older), Some(&file));
    assert_eq!(code, 0, "{out}{err}");
    assert!(
        std::fs::read_to_string(&file)
            .unwrap()
            .contains("code-coverage-snapshot-while-logging (root) ")
    );
    assert!(
        std::fs::read_to_string(&older)
            .unwrap()
            .starts_with(&format!("corpus {}", pin(fx.root())))
    );
}

/// Review of PR 10785 round 5, HIGH 1: every mode that rewrites the lists needs complete evidence. `--explain` (or any
/// selector) with `--update-awaiting-pending` would drop the pending-removal row of an entry whose awaited test the run
/// left out; both lists stay as they were, and the whole run keeps the linked row.
#[test]
fn updating_the_lists_needs_no_test_selector() {
    let selectors: [&[&str]; 5] = [
        &["--explain", "Fixture_AlsoPasses"],
        &["--test", "Fixture_AlsoPasses"],
        &["--codeunit", "50100"],
        &["--area", "anything"],
        &["--file", "anything.al"],
    ];
    for selector in selectors {
        let fx = Fixture::new();
        let extra = format!("code-coverage-snapshot-while-logging;5806;2026-10-20;{FX_PRESENT}");
        let dir = tempfile::tempdir().unwrap();
        let removal = dir.path().join("awaiting-pending-removal.txt");
        let row = format!("code-coverage-snapshot-while-logging (root) {} 77\n", pin(fx.root()));
        std::fs::write(&removal, &row).unwrap();
        let serving = dir.path().join("awaiting-pending.txt");
        let serving_text = format!("corpus {}\n", pin(fx.root()));
        std::fs::write(&serving, &serving_text).unwrap();
        let mut args = vec!["--awaiting-assumptions", "--update-awaiting-pending"];
        args.extend(selector);
        let (code, out, err) = cli_with(fx.root(), &args, Some(&extra), Some(&serving), Some(&removal));
        assert_ne!(code, 0, "{selector:?}: {out}{err}");
        assert!(
            err.contains("--update-awaiting-pending needs a whole run"),
            "{selector:?}: {out}{err}"
        );
        assert_eq!(std::fs::read_to_string(&removal).unwrap(), row, "{selector:?}");
        assert_eq!(std::fs::read_to_string(&serving).unwrap(), serving_text, "{selector:?}");
    }
    // The whole run keeps the row with its pin and issue link.
    let fx = Fixture::new();
    let extra = format!("code-coverage-snapshot-while-logging;5806;2026-10-20;{FX_PRESENT}");
    let dir = tempfile::tempdir().unwrap();
    let removal = dir.path().join("awaiting-pending-removal.txt");
    let row = format!("code-coverage-snapshot-while-logging (root) {} 77\n", pin(fx.root()));
    std::fs::write(&removal, &row).unwrap();
    let serving = dir.path().join("awaiting-pending.txt");
    std::fs::write(&serving, format!("corpus {}\n", pin(fx.root()))).unwrap();
    let args = ["--awaiting-assumptions", "--update-awaiting-pending"];
    let (code, out, err) = cli_with(fx.root(), &args, Some(&extra), Some(&serving), Some(&removal));
    assert_eq!(code, 0, "{out}{err}");
    assert!(std::fs::read_to_string(&removal).unwrap().ends_with(&row));
}

/// Review of PR 10785 round 5, MED 1: with no landed entry the two lists are published as with landed ones (both
/// temporary files first, the removal list renamed before the serving list that carries the pin). A removal list that
/// cannot be written leaves the old pin in the serving list.
#[test]
fn a_failed_removal_list_write_keeps_the_pin_with_no_landed_entry() {
    let fx = Fixture::new();
    let extra = format!("code-coverage-snapshot-while-logging;5806;2026-10-20;{MISSING_FX}");
    let dir = tempfile::tempdir().unwrap();
    let older = dir.path().join("awaiting-pending.txt");
    let old = "corpus 0000000000000000000000000000000000000000\n";
    std::fs::write(&older, old).unwrap();
    let sub = dir.path().join("removal");
    std::fs::create_dir(&sub).unwrap();
    let file = sub.join("awaiting-pending-removal.txt");
    let rows = "# nothing yet\n";
    std::fs::write(&file, rows).unwrap();
    let mut perm = std::fs::metadata(&sub).unwrap().permissions();
    perm.set_readonly(true);
    std::fs::set_permissions(&sub, perm.clone()).unwrap();
    let args = ["--awaiting-assumptions", "--update-awaiting-pending"];
    let (code, out, err) = cli_with(fx.root(), &args, Some(&extra), Some(&older), Some(&file));
    #[allow(clippy::permissions_set_readonly_false)]
    perm.set_readonly(false);
    std::fs::set_permissions(&sub, perm).unwrap();
    assert_ne!(code, 0, "{out}{err}");
    assert_eq!(
        std::fs::read_to_string(&older).unwrap(),
        old,
        "the pin moved: {out}{err}"
    );
    assert_eq!(std::fs::read_to_string(&file).unwrap(), rows, "{out}{err}");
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
