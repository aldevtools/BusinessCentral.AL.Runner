//! `--awaiting-assumptions`: an assumption that waits for a corpus pin fails the check once the pin is in the
//! pinned corpus. These tests check the mechanism: each runs on a fixture registry (`AL_AWAITING_FIXTURE`) and a
//! fixture `metrics/awaiting-pending.txt` (`AL_AWAITING_PENDING_FILE`), so the real entries a corpus bump lands never
//! reach them. One test only, `the_real_registry_matches_the_real_pending_file`, reads the real registry and the real
//! pending file; a bump updates the data it checks. An awaited case is a pending citation
//! (`corpus-pr<N>:"<codeunit>"[/<test>]`) or `must-not-compile:<stem>`, found by name at the pin, wherever its file
//! sits.

use std::path::{Path, PathBuf};
use std::process::Command;

fn root() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR"))
        .join("../..")
        .canonicalize()
        .unwrap()
}

/// A small test codeunit (60184) that needs no Microsoft app, and one that does not exist, as awaited cases.
const PRESENT: &str = concat!("corpus", r#"-pr1:"Test Duration Contracts""#);
const MISSING: &str = concat!("corpus", r#"-pr1:"No Such Awaited Codeunit""#);
/// The file of `PRESENT`, for the precondition only.
const PRESENT_FILE: &str = "tests/al-language/types/TestDurationContracts.al";

/// `al-test-cli --no-deps <args>` on the fixture registry `fixture` and a pending file at the pin that lists no id.
fn cli(args: &[&str], fixture: &str) -> (i32, String, String) {
    let dir = tempfile::tempdir().unwrap();
    let file = dir.path().join("awaiting-pending.txt");
    std::fs::write(&file, format!("corpus {}\n", pin())).unwrap();
    cli_pending(args, fixture, &file)
}

/// `cli` with the pending file `pending`.
fn cli_pending(args: &[&str], fixture: &str, pending: &Path) -> (i32, String, String) {
    let mut cmd = command(args);
    cmd.env("AL_AWAITING_FIXTURE", fixture)
        .env("AL_AWAITING_PENDING_FILE", pending);
    output(cmd)
}

fn command(args: &[&str]) -> Command {
    assert!(
        root().join("corpus").join(PRESENT_FILE).exists(),
        "corpus submodule not checked out: run `git submodule update --init`"
    );
    let mut cmd = Command::new(env!("CARGO_BIN_EXE_al-test-cli"));
    cmd.arg("--root").arg(root()).arg("--no-deps").args(args);
    cmd.env_remove("AL_AWAITING_FIXTURE")
        .env_remove("AL_AWAITING_PENDING_FILE");
    cmd
}

fn output(mut cmd: Command) -> (i32, String, String) {
    let out = cmd.output().unwrap();
    (
        out.status.code().unwrap_or(-1),
        String::from_utf8_lossy(&out.stdout).into(),
        String::from_utf8_lossy(&out.stderr).into(),
    )
}

/// The real data: the real registry against the pinned corpus and the real `metrics/awaiting-pending.txt`, with the
/// flags of the `test` job (`--no-deps`). No assumption may outlive the corpus pin that replaces it. The one test a
/// corpus bump updates: its entries and pending file change with the pin.
#[test]
fn the_real_registry_matches_the_real_pending_file() {
    let (code, out, err) = output(command(&["--awaiting-assumptions"]));
    assert_eq!(code, 0, "{out}{err}");
}

#[test]
fn a_landed_pin_that_passes_says_remove_the_assumption() {
    let extra = format!("code-coverage-snapshot-while-logging;5806;2026-10-20;{PRESENT}");
    let (code, out, err) = cli(&["--awaiting-assumptions"], &extra);
    assert_eq!(code, 1, "{out}{err}");
    assert!(
        out.contains("assumption `code-coverage-snapshot-while-logging` (al-runner #5806, waiting since 2026-10-20): the pin landed: remove the assumption and cite the pin"),
        "{out}{err}"
    );
    // ADR-081 decision 3: the check prints the edits the bump pull request applies.
    assert!(
        out.contains(
            "  edit: delete crates/al-builtins/src/assumptions/code-coverage-snapshot-while-logging.rs (registry variant "
        ),
        "{out}{err}"
    );
    let cite = concat!("  edit: cite `", "corpus", r#":"Test Duration Contracts"` where"#);
    assert!(out.contains(cite), "{out}{err}");
}

/// ADR-081 decision 3: `--apply-removals` removes nothing for an entry that does not declare `awaited_cover_gates`; the
/// check prints why and fails.
#[test]
fn a_removal_the_tool_cannot_do_alone_fails_with_its_reasons() {
    let extra = format!("code-coverage-snapshot-while-logging;5806;2026-10-20;{PRESENT}");
    let (code, out, err) = cli(&["--awaiting-assumptions", "--apply-removals"], &extra);
    assert_eq!(code, 1, "{out}{err}");
    assert!(
        out.contains("  the bump tool cannot remove it by itself; apply the edits by hand:"),
        "{out}{err}"
    );
    assert!(
        out.contains(
            "  cannot: code-coverage-snapshot-while-logging: the entry does not set `awaited_cover_gates: true`"
        ),
        "{out}{err}"
    );
    assert!(!out.contains("  applied: "), "{out}{err}");
    let entry = root().join("crates/al-builtins/src/assumptions/code-coverage-snapshot-while-logging.rs");
    assert!(entry.is_file(), "the entry file was deleted");
}

/// A test codeunit that needs Microsoft's apps, so `--no-deps` does not run it.
const NOT_RUN: &str = concat!("corpus", r#"-pr1:"LT U Moved Tests""#);

/// The corpus pin of `oracle/oracle.toml`.
fn pin() -> String {
    let toml = std::fs::read_to_string(root().join("oracle/oracle.toml")).unwrap();
    let line = toml.lines().find(|l| l.starts_with("corpus_commit")).unwrap();
    line.split('"').nth(1).unwrap().to_string()
}

/// ADR-081 decision 2: awaited tests that do not run are serving pending, listed per area; they fail the check only
/// while `metrics/awaiting-pending.txt` does not list the entry, and only a new pin adds it.
#[test]
fn awaited_tests_not_run_are_serving_pending_and_only_a_bump_lists_them() {
    let extra = format!("code-coverage-snapshot-while-logging;5806;2020-01-02;{NOT_RUN}");
    let dir = tempfile::tempdir().unwrap();
    let file = dir.path().join("awaiting-pending.txt");
    std::fs::write(&file, format!("corpus {}\n", pin())).unwrap();
    let (code, out, err) = cli_pending(&["--awaiting-assumptions"], &extra, &file);
    assert_eq!(code, 1, "{out}{err}");
    assert!(
        out.contains("serving pending: 3 awaited test(s) do not run yet"),
        "{out}{err}"
    );
    let line = concat!("\npending-serve record: ", "corpus", r#":"LT U Moved Tests"/"#);
    assert!(out.contains(line), "{out}{err}");
    assert!(
        out.contains("does not list it: only a corpus bump adds an entry"),
        "{out}{err}"
    );
    // At the same pin the update may not add it.
    let update = ["--awaiting-assumptions", "--update-awaiting-pending"];
    let (code, out, err) = cli_pending(&update, &extra, &file);
    assert_ne!(code, 0, "{out}{err}");
    assert!(
        err.contains("the corpus pin did not move, so no entry may be added"),
        "{out}{err}"
    );
    // At a new pin (a bump) it adds it, and the check then passes.
    std::fs::write(&file, "corpus 0000000\n").unwrap();
    let (code, out, err) = cli_pending(&update, &extra, &file);
    assert_eq!(code, 0, "{out}{err}");
    assert_eq!(
        std::fs::read_to_string(&file).unwrap(),
        format!("corpus {}\ncode-coverage-snapshot-while-logging\n", pin())
    );
    let (code, out, err) = cli_pending(&["--awaiting-assumptions"], &extra, &file);
    assert_eq!(code, 0, "{out}{err}");
    let (code, out, err) = cli_pending(&["--awaiting-assumptions", "--summary"], &extra, &file);
    assert_eq!(code, 0, "{out}{err}");
    assert!(
        out.contains("since 2020-01-02, pin landed, serving pending)"),
        "{out}{err}"
    );
}

#[test]
fn a_partly_landed_pin_is_a_warning() {
    let extra = format!("code-coverage-snapshot-while-logging;5806;2026-10-20;{PRESENT},{MISSING}");
    let (code, out, err) = cli(&["--awaiting-assumptions"], &extra);
    assert_eq!(code, 0, "{out}{err}");
    assert!(
        err.contains("warning: assumption `code-coverage-snapshot-while-logging`"),
        "{out}{err}"
    );
    assert!(err.contains(&format!("still missing: {MISSING}")), "{out}{err}");
}

#[test]
fn the_summary_is_one_line_oldest_first() {
    let extra = format!(
        "code-coverage-snapshot-while-logging;5806;2020-01-02;{MISSING}|query-closed-after-last-row;5807;2020-01-01;{PRESENT}"
    );
    let (code, out, err) = cli(&["--awaiting-assumptions", "--summary"], &extra);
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
    let extra = format!("code-coverage-snapshot-while-logging;5806;2020-01-02;{PRESENT}/Duration_NoSuchAwaitedTest");
    let (code, out, err) = cli(&["--awaiting-assumptions", "--summary"], &extra);
    assert_eq!(code, 0, "{out}{err}");
    assert!(
        out.contains("code-coverage-snapshot-while-logging (al-runner #5806, since 2020-01-02, waiting)"),
        "{out}{err}"
    );
    let extra = format!("code-coverage-snapshot-while-logging;5806;2020-01-02;{PRESENT}/duration_oneDayIs86400000Ms");
    let (code, out, err) = cli(&["--awaiting-assumptions"], &extra);
    assert_eq!(code, 1, "{out}{err}");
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
    let (code, out, err) = cli(&["--awaiting-assumptions", "--summary"], &extra);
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
    let (code, out, err) = cli(&["--awaiting-assumptions", "--summary"], extra);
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
    let (code, out, err) = cli(&["--awaiting-assumptions", "--summary"], &extra);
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
    let (code, out, err) = cli(&["--awaiting-assumptions"], extra);
    assert_eq!(code, 1, "{out}{err}");
    assert!(
        out.contains("assumption `code-coverage-snapshot-while-logging` (al-runner #5806, waiting since 2020-01-02): the pin landed: remove the assumption and cite the pin"),
        "{out}{err}"
    );
    // `29 0453-tableconnectiontype-query` is in tests/must-not-compile-known-gaps.txt.
    let extra = "code-coverage-snapshot-while-logging;5806;2020-01-02;must-not-compile:0453-tableconnectiontype-query";
    let (code, out, err) = cli(&["--awaiting-assumptions"], extra);
    assert_eq!(code, 1, "{out}{err}");
    assert!(
        out.contains("the pin contradicts the assumption: fix the code")
            && out.contains("must-not-compile:0453-tableconnectiontype-query on BC ")
            && out.contains(" (expected [AL0132], got [])"),
        "{out}{err}"
    );
}

/// A landed test codeunit that only the BC 28 oracle records (the isolation-probe suites have no BC 29 file) is
/// checked on BC 28: the check fails with a verdict instead of warning that the newest oracle lacks it (review r1 of
/// PR 9637, HIGH 1). Its tests are not run at this pin (the discovery pass changes SingleInstance globals of the XApp A
/// app that they read; owner decision 2026-11-29, runner issue 9639), so the verdict is the BC 28 pending list.
#[test]
fn a_pin_recorded_on_another_version_is_checked_there() {
    let extra = concat!(
        "code-coverage-snapshot-while-logging;5806;2020-01-02;corpus",
        r#"-pr1:"Isol Probe Fixture""#
    );
    let (code, out, err) = cli(&["--awaiting-assumptions"], extra);
    assert_eq!(code, 1, "{out}{err}");
    assert!(
        out.contains("assumption `code-coverage-snapshot-while-logging` (al-runner #5806, waiting since 2020-01-02): "),
        "{out}{err}"
    );
    assert!(
        out.contains("serving pending: 22 awaited test(s) do not run yet")
            && out.contains(r#"corpus:"Isol Probe Fixture"/T1_SetsGlobalCounterSingleInstanceAndRow on BC 28.5"#),
        "{out}{err}"
    );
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
    let listed = format!("corpus {}\ncode-coverage-snapshot-while-logging\n", pin());
    std::fs::write(&file, &listed).unwrap();
    // Neighbor: with every version the listed id that is not pending is a stale line.
    let (code, out, err) = cli_pending(&["--awaiting-assumptions"], "", &file);
    assert_eq!(code, 1, "{out}{err}");
    // Only BC 29 ran: the id may be pending on BC 28 only, so the file is not judged.
    let (code, out, err) = cli_pending(&["--awaiting-assumptions", "--bc-version", "29"], "", &file);
    assert_eq!(code, 0, "{out}{err}");
    // The rewrite is refused, and the file stays as it was.
    let update = [
        "--awaiting-assumptions",
        "--update-awaiting-pending",
        "--bc-version",
        "29",
    ];
    let (code, out, err) = cli_pending(&update, "", &file);
    assert_ne!(code, 0, "{out}{err}");
    assert!(
        err.contains("--update-awaiting-pending needs every configured BC version"),
        "{out}{err}"
    );
    assert_eq!(std::fs::read_to_string(&file).unwrap(), listed);
}
