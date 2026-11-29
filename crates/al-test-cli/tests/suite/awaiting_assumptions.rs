//! `--awaiting-assumptions`: an assumption that waits for a corpus pin fails the check once the pin is in the
//! pinned corpus. The first test is the check itself over the real registry and the pinned corpus (cheap while no
//! awaited case has landed: nothing is compiled); the others inject an entry through `AL_AWAITING_EXTRA`. An awaited
//! case is a pending citation (`corpus-pr<N>:"<codeunit>"[/<test>]`) or `must-not-compile:<stem>`, found by name at
//! the pin, wherever its file sits.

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

fn cli(args: &[&str], extra: Option<&str>) -> (i32, String, String) {
    assert!(
        root().join("corpus").join(PRESENT_FILE).exists(),
        "corpus submodule not checked out: run `git submodule update --init`"
    );
    let mut cmd = Command::new(env!("CARGO_BIN_EXE_al-test-cli"));
    cmd.arg("--root").arg(root()).arg("--no-deps").args(args);
    match extra {
        Some(e) => cmd.env("AL_AWAITING_EXTRA", e),
        None => cmd.env_remove("AL_AWAITING_EXTRA"),
    };
    let out = cmd.output().unwrap();
    (
        out.status.code().unwrap_or(-1),
        String::from_utf8_lossy(&out.stdout).into(),
        String::from_utf8_lossy(&out.stderr).into(),
    )
}

/// The check over the real registry: no assumption may outlive the corpus pin that replaces it.
#[test]
fn no_assumption_outlives_its_corpus_pin() {
    let (code, out, err) = cli(&["--awaiting-assumptions"], None);
    assert_eq!(code, 0, "{out}{err}");
}

#[test]
fn a_landed_pin_that_passes_says_remove_the_assumption() {
    let extra = format!("code-coverage-snapshot-while-logging;5806;2026-10-20;{PRESENT}");
    let (code, out, err) = cli(&["--awaiting-assumptions"], Some(&extra));
    assert_eq!(code, 1, "{out}{err}");
    assert!(
        out.contains("assumption `code-coverage-snapshot-while-logging` (al-runner #5806, waiting since 2026-10-20): the pin landed: remove the assumption and cite the pin"),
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
    let extra = format!("code-coverage-snapshot-while-logging;5806;2020-01-02;{PRESENT}/Duration_NoSuchAwaitedTest");
    let (code, out, err) = cli(&["--awaiting-assumptions", "--summary"], Some(&extra));
    assert_eq!(code, 0, "{out}{err}");
    assert!(
        out.contains("code-coverage-snapshot-while-logging (al-runner #5806, since 2020-01-02, waiting)"),
        "{out}{err}"
    );
    let extra = format!("code-coverage-snapshot-while-logging;5806;2020-01-02;{PRESENT}/duration_oneDayIs86400000Ms");
    let (code, out, err) = cli(&["--awaiting-assumptions"], Some(&extra));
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
    assert_eq!(code, 1, "{out}{err}");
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
/// checked on BC 28: the check fails with a verdict instead of warning that the newest oracle lacks it (review r1 of
/// PR 9637, HIGH 1).
#[test]
fn a_pin_recorded_on_another_version_is_checked_there() {
    let extra = concat!(
        "code-coverage-snapshot-while-logging;5806;2020-01-02;corpus",
        r#"-pr1:"Isol Probe Fixture""#
    );
    let (code, out, err) = cli(&["--awaiting-assumptions"], Some(extra));
    assert_eq!(code, 1, "{out}{err}");
    assert!(
        out.contains("assumption `code-coverage-snapshot-while-logging` (al-runner #5806, waiting since 2020-01-02): "),
        "{out}{err}"
    );
    assert!(out.contains("11 awaited test(s) pass as on real BC"), "{out}{err}");
    assert!(
        !err.contains("`code-coverage-snapshot-while-logging` (al-runner #5806): the pin landed"),
        "{out}{err}"
    );
}
