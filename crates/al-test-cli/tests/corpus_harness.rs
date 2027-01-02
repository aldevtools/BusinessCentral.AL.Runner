//! End-to-end: the CLI against the real, pinned corpus and the real oracle.
//! These need the `corpus` submodule; a missing checkout fails loudly rather
//! than skipping, because a skipped harness test reads as a green one.

use al_test_cli::config::{OracleFile, OracleFormat, SuiteEntry, VersionEntry};
use al_test_cli::drift;
use al_test_cli::oracle::{CaseId, OracleCase};
use std::collections::{BTreeMap, BTreeSet};
use std::path::{Path, PathBuf};
use std::process::Command;
use std::sync::OnceLock;

fn root() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR"))
        .join("../..")
        .canonicalize()
        .unwrap()
}

fn require_corpus() {
    assert!(
        root().join("corpus/tests/al-language/app.json").exists(),
        "corpus submodule not checked out: run `git submodule update --init`"
    );
}

/// Runs the CLI over the corpus with the app layers (not `--no-deps`): the main corpus app subscribes to the company open
/// and calls "System Initialization" (corpus tests/al-language/events/platform-triggers/SiInitEventObjects.al, codeunit
/// "LT IE9 Static Subs"), which a `--no-deps` run cannot give (ADR-084), so it would refuse every main test. The tests
/// that check the no-deps layering itself pass `--no-deps` in their own fixtures. No list check unless the test brings
/// a list: the real lists assume the dependency apps.
fn cli(args: &[&str]) -> (i32, String, String) {
    let mut cmd = Command::new(env!("CARGO_BIN_EXE_al-test-cli"));
    cmd.arg("--root").arg(root());
    if !args.contains(&"--baseline") {
        cmd.arg("--no-ratchet");
    }
    let out = cmd.args(args).output().unwrap();
    (
        out.status.code().unwrap_or(-1),
        String::from_utf8_lossy(&out.stdout).into(),
        String::from_utf8_lossy(&out.stderr).into(),
    )
}

/// A test codeunit with a handful of tests that does not need the Microsoft apps. Runs that only
/// check how a flag is handled select it: a run costs a fixed compile whatever it selects, but
/// only the selected cases are run.
const SMALL_CU: &str = "60184";

/// A test codeunit of the OnPrem app (`corpus/tests/al-language-onprem`), whose cases need the
/// Microsoft apps; the harness runs with the app layers now, so they run (their lists are the ones to check).
const ONPREM_CU: &str = "61200";

/// `oracle/oracle.toml` of this repository.
fn oracle_file() -> OracleFile {
    OracleFile::parse(&std::fs::read_to_string(root().join("oracle/oracle.toml")).unwrap()).unwrap()
}

fn version(major: u16) -> VersionEntry {
    oracle_file()
        .versions
        .into_iter()
        .find(|v| v.major == major)
        .unwrap_or_else(|| panic!("no oracle for BC {major}"))
}

/// The line that names the target of a run over `v`.
fn target_line(v: &VersionEntry) -> String {
    format!(
        "target: BC {}, runtime {}",
        v.bc_build.as_deref().unwrap(),
        v.app_runtime.as_deref().unwrap()
    )
}

/// The cases of one oracle file (a path below `oracle/`).
fn oracle_cases(file: &str, format: OracleFormat) -> Vec<OracleCase> {
    let text = std::fs::read_to_string(root().join("oracle").join(file)).unwrap();
    match format {
        OracleFormat::Junit => al_test_cli::oracle::parse_junit(&text).unwrap(),
        OracleFormat::Xunit => al_test_cli::oracle::parse_xunit(&text)
            .unwrap()
            .into_iter()
            .map(|c| c.case)
            .collect(),
    }
}

/// The id of every codeunit declared in one `.al` file.
fn codeunit_ids(file: &Path) -> Vec<u32> {
    std::fs::read_to_string(file)
        .unwrap()
        .lines()
        .filter_map(|l| l.trim_start_matches('\u{feff}').strip_prefix("codeunit "))
        .filter_map(|l| l.split_whitespace().next()?.parse().ok())
        .collect()
}

/// Codeunit id -> the first folder below its app (one of `apps`) of the file that declares it. A scan of this test's
/// own, so that the area attribution of `al_test_cli::corpus` is checked against something else.
fn declared_areas(apps: &[String]) -> BTreeMap<u32, String> {
    fn walk(app: &Path, dir: &Path, out: &mut BTreeMap<u32, String>) {
        for e in std::fs::read_dir(dir).unwrap() {
            let p = e.unwrap().path();
            if p.is_dir() {
                walk(app, &p, out);
            } else if p.extension().is_some_and(|x| x.eq_ignore_ascii_case("al")) {
                let rel = p.strip_prefix(app).unwrap();
                let area = match rel.components().count() {
                    1 => String::new(),
                    _ => rel
                        .components()
                        .next()
                        .unwrap()
                        .as_os_str()
                        .to_string_lossy()
                        .into_owned(),
                };
                out.extend(codeunit_ids(&p).into_iter().map(|id| (id, area.clone())));
            }
        }
    }
    let mut out = BTreeMap::new();
    for app in apps {
        let app = root().join(app);
        walk(&app, &app, &mut out);
    }
    out
}

/// The cases of a suite's oracle that the report counts: without those of its files that only read.
fn suite_cases(s: &SuiteEntry) -> Vec<OracleCase> {
    let skip: BTreeSet<u32> = s
        .readings_only_files
        .iter()
        .flat_map(|f| codeunit_ids(&root().join(&s.app).join(f)))
        .collect();
    let mut cases = oracle_cases(&s.oracle, s.format);
    cases.retain(|c| !skip.contains(&c.id.codeunit));
    cases
}

/// Per version: the cases of the main app that real BC passed.
fn main_passed_by_bc(versions: &[VersionEntry]) -> Vec<(String, BTreeSet<CaseId>)> {
    versions
        .iter()
        .map(|v| {
            let ids = oracle_cases(&v.junit, OracleFormat::Junit)
                .into_iter()
                .filter(|c| !c.bc_failed)
                .map(|c| c.id)
                .collect();
            (v.major.to_string(), ids)
        })
        .collect()
}

/// The test codeunits the shared run selects, computed from the oracle files and the not-passing lists of the pin, so
/// that no corpus bump has to edit a list here: one of every suite of the main pass and of the first pass with an
/// environment of its own, all of the isolation probe (its failures are compared as a whole, in a pass of its own), one
/// of the `json` and of the `record` area, one whose cases differ between the oracles, and three that the lists say the
/// runtime passes on some versions only. A further pass compiles its apps once more for each version and adds no code
/// path of the report; the CI jobs `corpus run BC 27/28/29` run every pass.
fn selection() -> BTreeSet<u32> {
    let cfg = oracle_file();
    let versions = &cfg.versions;
    let mut out = BTreeSet::new();
    for v in versions {
        for (i, (view, _)) in al_test_cli::pass::passes(v).into_iter().enumerate() {
            for s in view.suites {
                let cases = suite_cases(&s).into_iter().map(|c| c.id.codeunit);
                if s.format == OracleFormat::Xunit {
                    out.extend(cases);
                } else if i < 2 {
                    out.extend(cases.min());
                }
            }
        }
    }
    let passed_by_bc = main_passed_by_bc(versions);
    let areas = declared_areas(cfg.main_apps());
    let common = drift::common(&passed_by_bc);
    for area in ["json", "record"] {
        let first = common.iter().find(|c| areas[&c.codeunit] == area);
        out.insert(first.unwrap_or_else(|| panic!("no case in area {area}")).codeunit);
    }
    out.extend(drift::differences(&passed_by_bc).first().map(|d| d.0.codeunit));
    let listed_passes: Vec<_> = versions
        .iter()
        .zip(&passed_by_bc)
        .map(|(v, (major, cases))| {
            let text = std::fs::read_to_string(root().join(&v.baseline)).unwrap();
            let listed = al_test_cli::not_passing::parse(&text).unwrap();
            (major.clone(), cases.difference(&listed).cloned().collect())
        })
        .collect();
    let differ: BTreeSet<u32> = drift::differences(&drift::restrict(&listed_passes, &common))
        .into_iter()
        .map(|d| d.0.codeunit)
        .collect();
    out.extend(differ.into_iter().take(3));
    out
}

/// The one run over every oracle version that most tests below read their numbers from: `--all-versions` with the
/// three reports written, as CI runs it, over the codeunits of [`selection`]. The whole corpus is run by the CI jobs
/// `corpus run BC 27/28/29`, with the not-passing lists.
struct AllVersions {
    dir: PathBuf,
    selected: BTreeSet<u32>,
    code: i32,
    out: String,
    err: String,
}

fn all_versions() -> &'static AllVersions {
    static RUN: OnceLock<AllVersions> = OnceLock::new();
    RUN.get_or_init(|| {
        require_corpus();
        let dir = Path::new(env!("CARGO_TARGET_TMPDIR")).join("corpus_harness_all_versions");
        let _ = std::fs::remove_dir_all(&dir);
        std::fs::create_dir_all(&dir).unwrap();
        let path = |f: &str| dir.join(f).to_str().unwrap().to_string();
        let (json, md, junit) = (path("pass-rate.json"), path("pass-rate.md"), path("runtime-junit.xml"));
        let selected = selection();
        let ids: Vec<String> = selected.iter().map(u32::to_string).collect();
        let mut args = vec!["--all-versions", "--json", &json, "--markdown", &md, "--junit", &junit];
        for id in &ids {
            args.extend(["--codeunit", id]);
        }
        let (code, out, err) = cli(&args);
        AllVersions {
            dir,
            selected,
            code,
            out,
            err,
        }
    })
}

impl AllVersions {
    fn file(&self, stem: &str, major: u16, ext: &str) -> PathBuf {
        self.dir.join(format!("{stem}-{major}.{ext}"))
    }

    /// The report of one version.
    fn json(&self, major: u16) -> serde_json::Value {
        assert_eq!(self.code, 0, "BC {major}: {}", self.err);
        let f = self.file("pass-rate", major, "json");
        let text =
            std::fs::read_to_string(&f).unwrap_or_else(|_| panic!("no report for BC {major}; stdout:\n{}", self.out));
        serde_json::from_str(&text).unwrap()
    }

    fn selected_of(&self, mut cases: Vec<OracleCase>) -> Vec<OracleCase> {
        cases.retain(|c| self.selected.contains(&c.id.codeunit));
        cases
    }
}

/// A run of one small codeunit with no `--bc-version`, shared by the tests of the flags that such a run shows.
/// `--dotnet-sidecar` names no file: without `--require-dotnet` the run still starts.
struct SmallRun {
    code: i32,
    out: String,
    err: String,
    markdown: String,
}

const NO_SIDECAR: &str = "/nonexistent/AlDotNetSidecar.dll";

fn small_run() -> &'static SmallRun {
    static RUN: OnceLock<SmallRun> = OnceLock::new();
    RUN.get_or_init(|| {
        require_corpus();
        let dir = tempfile::tempdir().unwrap();
        let md = dir.path().join("s.md");
        let (code, out, err) = cli(&[
            "--codeunit",
            SMALL_CU,
            "--markdown",
            md.to_str().unwrap(),
            "--dotnet-sidecar",
            NO_SIDECAR,
        ]);
        let markdown = std::fs::read_to_string(md).unwrap_or_default();
        SmallRun {
            code,
            out,
            err,
            markdown,
        }
    })
}

/// `--bc-version 27` with an empty `--baseline` over the OnPrem codeunit, shared by two tests.
fn onprem_27_run() -> &'static (i32, String, String) {
    static RUN: OnceLock<(i32, String, String)> = OnceLock::new();
    RUN.get_or_init(|| {
        require_corpus();
        let dir = tempfile::tempdir().unwrap();
        let base = dir.path().join("not-passing.txt");
        std::fs::write(&base, "").unwrap();
        cli(&[
            "--bc-version",
            "27",
            "--baseline",
            base.to_str().unwrap(),
            "--codeunit",
            ONPREM_CU,
        ])
    })
}

// Every case of every oracle belongs to a codeunit that the corpus index has, in the area of its folder. No run is
// needed: the report attributes its cases with this index.
#[test]
fn every_oracle_codeunit_is_in_the_index_in_the_area_of_its_folder() {
    require_corpus();
    let cfg = oracle_file();
    for v in &cfg.versions {
        let main = al_test_cli::main_apps::MainApps::of(&root(), &cfg).discover();
        let main = (
            cfg.main_apps(),
            main.unwrap(),
            oracle_cases(&v.junit, OracleFormat::Junit),
        );
        let suites = v.suites.iter().map(|s| {
            let index = al_test_cli::corpus::discover(&root().join(&s.app)).unwrap();
            (std::slice::from_ref(&s.app), index, suite_cases(s))
        });
        for (apps, index, cases) in std::iter::once(main).chain(suites) {
            let areas = declared_areas(apps);
            let app = apps.join(", ");
            for c in cases {
                let cu = c.id.codeunit;
                assert_eq!(
                    index.area_of(cu),
                    areas.get(&cu).map(String::as_str),
                    "BC {} {app} codeunit {cu}",
                    v.major
                );
                assert!(index.area_of(cu).is_some(), "BC {} {app} codeunit {cu}", v.major);
            }
        }
    }
}

// The report of every version counts the selected cases of its oracle, each in its area. 28 and 29 come from the
// hybrid runner: its OnRun pseudo-cases must be skipped, or the run stops with exit 2 (ADR-015 1.6).
#[test]
fn every_selected_case_is_reported_in_its_area_on_every_version() {
    let run = all_versions();
    let cfg = oracle_file();
    let areas = declared_areas(cfg.main_apps());
    for v in &cfg.versions {
        let r = run.json(v.major);
        let cases = run.selected_of(oracle_cases(&v.junit, OracleFormat::Junit));
        let mut want: BTreeMap<&str, u64> = BTreeMap::new();
        for c in cases.iter().filter(|c| !c.bc_failed) {
            *want.entry(&areas[&c.id.codeunit]).or_default() += 1;
        }
        assert_eq!(r["overall"]["total"], want.values().sum::<u64>(), "BC {}", v.major);
        assert_eq!(r["unmapped"].as_array().unwrap().len(), 0, "BC {}", v.major);
        let got: BTreeMap<&str, u64> = r["areas"]
            .as_object()
            .unwrap()
            .iter()
            .map(|(a, c)| (a.as_str(), c["total"].as_u64().unwrap()))
            .filter(|(_, n)| *n > 0)
            .collect();
        assert_eq!(got, want, "BC {}", v.major);
    }
}

#[test]
fn oracle_pinned_to_a_different_corpus_commit_is_refused() {
    require_corpus();
    let dir = tempfile::tempdir().unwrap();
    let t = std::fs::read_to_string(root().join("oracle/oracle.toml")).unwrap();
    let bad = dir.path().join("oracle.toml");
    std::fs::write(
        &bad,
        t.replace(
            "600cb7324e0473968dfc2b2ebc419cfde9fd4bcf",
            "0000000000000000000000000000000000000000",
        ),
    )
    .unwrap();
    std::fs::create_dir(dir.path().join("27")).unwrap();
    std::fs::copy(root().join("oracle/27/junit.xml"), dir.path().join("27/junit.xml")).unwrap();
    let (code, _, err) = cli(&["--oracle", bad.to_str().unwrap()]);
    assert_eq!(code, 2, "{err}");
    assert!(err.contains("corpus pin"), "{err}");
}

/// The real oracle with an older corpus commit recorded for BC 29 (every table is on the pin).
fn oracle_with_29_recorded_for(commit: &str) -> (tempfile::TempDir, PathBuf) {
    let dir = tempfile::tempdir().unwrap();
    let t = std::fs::read_to_string(root().join("oracle/oracle.toml")).unwrap();
    let marker = "bc_version = \"29.0\"\n";
    assert!(t.contains(marker), "BC 29 has a table");
    assert!(
        !t.contains("workflow_run = 38306086475"),
        "BC 29 is recorded for the pin"
    );
    let bad = dir.path().join("oracle.toml");
    std::fs::write(
        &bad,
        t.replace(marker, &format!("{marker}corpus_commit = \"{commit}\"\n")),
    )
    .unwrap();
    for v in ["27", "28", "29"] {
        std::fs::create_dir(dir.path().join(v)).unwrap();
        std::fs::copy(
            root().join(format!("oracle/{v}/junit.xml")),
            dir.path().join(format!("{v}/junit.xml")),
        )
        .unwrap();
    }
    (dir, bad)
}

#[test]
fn an_oracle_recorded_for_a_corpus_commit_that_changed_existing_tests_is_refused() {
    require_corpus();
    // 9df7c23 .. pin changes corpus:"Test AutoInc Explicit Key" (ADR-007).
    let (_dir, bad) = oracle_with_29_recorded_for("9df7c23c91095f6747ace1cefaebec7dd882410a");
    let (code, _, err) = cli(&["--bc-version", "29", "--oracle", bad.to_str().unwrap()]);
    assert_eq!(code, 2, "{err}");
    // The list shows the first ten changed files; since corpus bump 28 (25 files) corpus:"Test AutoInc Explicit Key" is past them.
    assert!(
        err.contains("changes or removes existing test files") && err.contains("  M tests/") && err.contains("29"),
        "{err}"
    );
}

#[test]
fn an_oracle_recorded_for_a_commit_missing_from_the_checkout_is_a_setup_error() {
    require_corpus();
    let (_dir, bad) = oracle_with_29_recorded_for("0123456789012345678901234567890123456789");
    let (code, _, err) = cli(&["--bc-version", "29", "--oracle", bad.to_str().unwrap()]);
    assert_eq!(code, 2, "{err}");
    assert!(err.contains("fetch"), "{err}");
}

// ADR-065 section 2 point 3: a listed case that is no longer in the oracle is a stale line, and CI asks for its
// deletion.
#[test]
fn a_listed_case_no_longer_in_the_oracle_asks_for_its_deletion() {
    require_corpus();
    let dir = tempfile::tempdir().unwrap();
    let base = dir.path().join("not-passing.txt");
    std::fs::write(&base, "60002 NoSuchProcedure_UsedByTheStaleLineTest\n").unwrap();
    // The rule checks the cases of the selection, so selecting the codeunit is enough.
    let (code, _, err) = cli(&["--baseline", base.to_str().unwrap(), "--codeunit", "60002"]);
    assert_eq!(code, 1, "{err}");
    assert!(
        err.contains("stale line(s)")
            && err.contains("--prune-not-passing")
            && err.contains("60002 NoSuchProcedure_UsedByTheStaleLineTest  [not in the oracle]"),
        "{err}"
    );
}

/// A repository of its own: a git "corpus" with one test app, and an oracle for BC 27 that says real
/// BC passes both tests of the app. One test passes in the runtime and one fails on purpose, so
/// the run has a failing case whatever the real corpus holds today. The root has the layout the
/// CLI reads (`oracle/oracle.toml`, a git repository for the corpus pin, an app folder).
fn root_with_a_failing_test() -> tempfile::TempDir {
    fake_root(|_| {})
}

/// [`root_with_a_failing_test`], with `extra` called on the corpus folder (`fixture/`) before the corpus commit, to
/// add or overwrite files.
fn fake_root(extra: impl Fn(&Path)) -> tempfile::TempDir {
    let dir = tempfile::tempdir().unwrap();
    let at = |p: &str| dir.path().join(p);
    std::fs::create_dir_all(at("fixture/tests/app")).unwrap();
    std::fs::create_dir_all(at("oracle/27")).unwrap();
    // The CLI always loads the corpus's internals fixture app next to the app under test: an empty one.
    std::fs::create_dir_all(at("fixture/tests/al-language-internals-fixture")).unwrap();
    std::fs::write(
        at("fixture/tests/al-language-internals-fixture/app.json"),
        r#"{
  "id": "0a1b2c3d-0000-4000-8000-000000000002",
  "name": "Harness Internals Fixture",
  "publisher": "Test",
  "version": "1.0.0.0",
  "dependencies": [],
  "runtime": "16.0",
  "target": "Cloud"
}
"#,
    )
    .unwrap();
    std::fs::write(
        at("fixture/tests/app/app.json"),
        r#"{
  "id": "0a1b2c3d-0000-4000-8000-000000000001",
  "name": "Harness Fixture",
  "publisher": "Test",
  "version": "1.0.0.0",
  "platform": "27.0.0.0",
  "application": "27.0.0.0",
  "dependencies": [],
  "idRanges": [{ "from": 60900, "to": 60999 }],
  "runtime": "16.0",
  "target": "Cloud"
}
"#,
    )
    .unwrap();
    std::fs::write(
        at("fixture/tests/app/Fixture.al"),
        r#"codeunit 60900 "Harness Fixture"
{
    Subtype = Test;

    [Test]
    procedure Passes()
    begin
    end;

    [Test]
    procedure FailsOnPurpose()
    begin
        Error('the harness fixture fails on purpose');
    end;
}
"#,
    )
    .unwrap();
    std::fs::write(
        at("oracle/27/junit.xml"),
        r#"<?xml version='1.0' encoding='utf-8'?>
<testsuites name="DEFAULT" tests="2" failures="0" errors="0" skipped="0">
  <testsuite name="Codeunit 60900" tests="2" failures="0" errors="0" skipped="0">
    <testcase classname="Codeunit 60900" name="Passes" time="0.001" />
    <testcase classname="Codeunit 60900" name="FailsOnPurpose" time="0.001" />
  </testsuite>
</testsuites>
"#,
    )
    .unwrap();
    // The corpus pin is the head of the "corpus" repository. Signing is off: the machine's own
    // git configuration may ask for a key.
    let git = |args: &[&str]| {
        let out = Command::new("git")
            .arg("-C")
            .arg(at("fixture"))
            .args([
                "-c",
                "user.name=t",
                "-c",
                "user.email=t@example.com",
                "-c",
                "commit.gpgsign=false",
            ])
            .args(args)
            .output()
            .unwrap();
        assert!(
            out.status.success(),
            "git {args:?}: {}",
            String::from_utf8_lossy(&out.stderr)
        );
        String::from_utf8_lossy(&out.stdout).trim().to_string()
    };
    extra(&at("fixture"));
    git(&["init", "-q"]);
    git(&["add", "-A"]);
    git(&["commit", "-q", "-m", "fixture"]);
    let head = git(&["rev-parse", "HEAD"]);
    std::fs::write(
        at("oracle/oracle.toml"),
        format!(
            r#"corpus_repo = "fixture"
corpus_app = "fixture/tests/app"
corpus_commit = "{head}"

[[version]]
major = 27
bc_version = "27.5"
junit = "27/junit.xml"
baseline = "metrics/27/not-passing.txt"
"#
        ),
    )
    .unwrap();
    dir
}

/// Runs the CLI on a fixture root against the list `list` (written to `<root>/not-passing.txt` first), with `extra`
/// flags. Returns the exit code, the report and standard error.
fn run_fixture(root: &Path, list: &str, extra: &[&str]) -> (i32, serde_json::Value, String) {
    let base = root.join("not-passing.txt");
    std::fs::write(&base, list).unwrap();
    let out = root.join("r.json");
    let o = Command::new(env!("CARGO_BIN_EXE_al-test-cli"))
        .arg("--root")
        .arg(root)
        .args(["--no-deps", "--bc-version", "27", "--baseline"])
        .arg(&base)
        .arg("--json")
        .arg(&out)
        .args(extra)
        .output()
        .unwrap();
    let err = String::from_utf8_lossy(&o.stderr).to_string();
    let report: serde_json::Value = serde_json::from_str(
        &std::fs::read_to_string(&out).unwrap_or_else(|_| panic!("no report written; stderr:\n{err}")),
    )
    .unwrap();
    (o.status.code().unwrap_or(-1), report, err)
}

// ADR-065 section 2 point 1. The run needs a failing case, and the real corpus may have none (the runtime keeps getting
// better), so it runs on a fixture whose second test fails on purpose.
#[test]
fn a_listed_failing_case_passes_the_run_and_an_unlisted_one_is_a_regression() {
    let root = root_with_a_failing_test();
    // The failing case is listed: reported, exit 0.
    let (code, r, err) = run_fixture(root.path(), "60900 FailsOnPurpose\n", &[]);
    assert_eq!(code, 0, "{err}");
    assert_eq!(r["overall"]["total"], 2, "{}", r["overall"]);
    assert_eq!(r["overall"]["pass"], 1, "{}", r["overall"]);
    assert_eq!(r["overall"]["fail"], 1, "{}", r["overall"]);
    // Not listed: a regression, with what it does now.
    let (code, _, err) = run_fixture(root.path(), "", &[]);
    assert_eq!(code, 1, "{err}");
    assert!(
        err.contains("1 regression(s)")
            && err.contains("60900 FailsOnPurpose  [fail: the harness fixture fails on purpose]"),
        "{err}"
    );
}

// ADR-065 section 2 point 2 and owner decision 1: a listed case that passes fails the run until
// `--prune-not-passing` deletes its line; the flag deletes stale lines and adds none.
#[test]
fn a_stale_listed_case_fails_until_prune_not_passing_deletes_it() {
    let root = root_with_a_failing_test();
    let list = "60900 FailsOnPurpose\n60900 Passes\n60900 LeftTheOracle\n";
    let (code, _, err) = run_fixture(root.path(), list, &[]);
    assert_eq!(code, 1, "{err}");
    assert!(
        err.contains("2 stale line(s)")
            && err.contains("60900 Passes  [passes]")
            && err.contains("60900 LeftTheOracle  [not in the oracle]"),
        "{err}"
    );
    let base = root.path().join("not-passing.txt");
    let run_prune = || {
        Command::new(env!("CARGO_BIN_EXE_al-test-cli"))
            .arg("--root")
            .arg(root.path())
            .args(["--no-deps", "--bc-version", "27", "--prune-not-passing", "--baseline"])
            .arg(&base)
            .output()
            .unwrap()
    };
    let o = run_prune();
    assert_eq!(o.status.code(), Some(0), "{}", String::from_utf8_lossy(&o.stderr));
    let now = std::fs::read_to_string(&base).unwrap();
    assert!(now.starts_with("# Corpus cases"), "{now}");
    assert_eq!(
        now.lines().filter(|l| !l.starts_with('#')).collect::<Vec<_>>(),
        ["60900 FailsOnPurpose"]
    );
    // Pruning never adds a line: a regression stays a failure and the list keeps what it had.
    std::fs::write(&base, "").unwrap();
    let o = run_prune();
    assert_eq!(o.status.code(), Some(1), "{}", String::from_utf8_lossy(&o.stderr));
    assert_eq!(std::fs::read_to_string(&base).unwrap(), "");
}

// ADR-065 section 2 point 4: an oracle case the run recorded no outcome for fails the run, listed or not. Here the
// oracle names a procedure the fixture codeunit does not declare, so the runner never runs it.
#[test]
fn an_oracle_case_without_an_outcome_fails_the_run_listed_or_not() {
    let root = root_with_a_failing_test();
    std::fs::write(
        root.path().join("oracle/27/junit.xml"),
        r#"<?xml version='1.0' encoding='utf-8'?>
<testsuites name="DEFAULT" tests="3" failures="0" errors="0" skipped="0">
  <testsuite name="Codeunit 60900" tests="3" failures="0" errors="0" skipped="0">
    <testcase classname="Codeunit 60900" name="Passes" time="0.001" />
    <testcase classname="Codeunit 60900" name="FailsOnPurpose" time="0.001" />
    <testcase classname="Codeunit 60900" name="NeverRuns" time="0.001" />
  </testsuite>
</testsuites>
"#,
    )
    .unwrap();
    for list in ["60900 FailsOnPurpose\n", "60900 FailsOnPurpose\n60900 NeverRuns\n"] {
        let (code, _, err) = run_fixture(root.path(), list, &[]);
        assert_eq!(code, 1, "{list}: {err}");
        assert!(
            err.contains("1 oracle case(s) got no outcome") && err.contains("  60900 NeverRuns"),
            "{list}: {err}"
        );
        assert!(!err.contains("regression"), "{err}");
    }
}

/// Makes `root` a git repository whose one commit holds `oracle/` as it is now (the base branch of
/// `--list-new-cases` and `--list-changes`).
fn commit_oracle(root: &Path) {
    let git = |args: &[&str]| {
        let out = Command::new("git")
            .arg("-C")
            .arg(root)
            .args([
                "-c",
                "user.name=t",
                "-c",
                "user.email=t@example.com",
                "-c",
                "commit.gpgsign=false",
            ])
            .args(args)
            .output()
            .unwrap();
        assert!(
            out.status.success(),
            "git {args:?}: {}",
            String::from_utf8_lossy(&out.stderr)
        );
    };
    git(&["init", "-q"]);
    git(&["add", "oracle"]);
    if root.join("not-passing.txt").exists() {
        git(&["add", "not-passing.txt"]);
    }
    if root.join("metrics").exists() {
        git(&["add", "metrics"]);
    }
    git(&["commit", "-q", "-m", "base"]);
}

const ORACLE_ONLY_PASSES: &str = r#"<?xml version='1.0' encoding='utf-8'?>
<testsuites name="DEFAULT" tests="1" failures="0" errors="0" skipped="0">
  <testsuite name="Codeunit 60900" tests="1" failures="0" errors="0" skipped="0">
    <testcase classname="Codeunit 60900" name="Passes" time="0.001" />
  </testsuite>
</testsuites>
"#;

// ADR-065 section 2 ("New cases from a corpus bump are not regressions"): `--list-new-cases REV` lists a failing case
// that the oracle at REV did not have, and never one REV's oracle had.
#[test]
fn list_new_cases_adds_only_cases_the_base_oracle_lacks() {
    let root = root_with_a_failing_test();
    let junit = root.path().join("oracle/27/junit.xml");
    let bumped = std::fs::read_to_string(&junit).unwrap();
    // The base branch's oracle had only Passes; the bump adds FailsOnPurpose.
    std::fs::write(&junit, ORACLE_ONLY_PASSES).unwrap();
    commit_oracle(root.path());
    std::fs::write(&junit, &bumped).unwrap();
    let (code, _, err) = run_fixture(root.path(), "", &["--list-new-cases", "HEAD"]);
    assert_eq!(code, 0, "{err}");
    let list = std::fs::read_to_string(root.path().join("not-passing.txt")).unwrap();
    assert!(list.lines().any(|l| l == "60900 FailsOnPurpose"), "{list}");
    // The same failure against a base whose oracle already had it is a regression: no line is added.
    let root = root_with_a_failing_test();
    commit_oracle(root.path());
    let (code, _, err) = run_fixture(root.path(), "", &["--list-new-cases", "HEAD"]);
    assert_eq!(code, 1, "{err}");
    assert!(err.contains("60900 FailsOnPurpose"), "{err}");
    assert_eq!(
        std::fs::read_to_string(root.path().join("not-passing.txt")).unwrap(),
        ""
    );
    // A revision that does not exist is a setup error.
    let (code, _, err) = run_fixture(root.path(), "", &["--list-new-cases", "no-such-branch"]);
    assert_eq!(code, 2, "{err}");
    assert!(err.contains("no-such-branch"), "{err}");
}

// ADR-065 owner decision 2: a line added for a case the base oracle had is a regression shown for the owner's review;
// a line for a new case is not.
#[test]
fn list_changes_tells_accepted_regressions_from_new_cases() {
    let root = root_with_a_failing_test();
    let toml = root.path().join("oracle/oracle.toml");
    let t = std::fs::read_to_string(&toml)
        .unwrap()
        .replace("metrics/27/not-passing.txt", "not-passing.txt");
    std::fs::write(&toml, t).unwrap();
    std::fs::write(root.path().join("not-passing.txt"), "").unwrap();
    commit_oracle(root.path());
    let changes = |list: &str| {
        std::fs::write(root.path().join("not-passing.txt"), list).unwrap();
        let o = Command::new(env!("CARGO_BIN_EXE_al-test-cli"))
            .arg("--root")
            .arg(root.path())
            .args(["--list-changes", "HEAD"])
            .output()
            .unwrap();
        (
            o.status.code().unwrap_or(-1),
            String::from_utf8_lossy(&o.stdout).to_string(),
        )
    };
    let (code, md) = changes("60900 FailsOnPurpose\n");
    assert_eq!(code, 1, "{md}");
    assert!(
        md.contains("Regressions accepted by this pull request (1)") && md.contains("60900 FailsOnPurpose"),
        "{md}"
    );
    let (code, md) = changes("");
    assert_eq!(code, 0, "{md}");
    assert!(md.contains("No list changed."), "{md}");
}

// ADR-081 decision 1b: a pull request that moves the corpus pin may add a list line only for a case the base oracle did
// not have. A line for a case it had (a lost pass) exits 6, which PR CI turns into an error; the same line without a
// pin move stays the accepted regression of exit 1.
#[test]
fn list_changes_refuses_a_lost_pass_line_when_the_pin_moves() {
    let root = root_with_a_failing_test();
    let toml = root.path().join("oracle/oracle.toml");
    let t = std::fs::read_to_string(&toml)
        .unwrap()
        .replace("metrics/27/not-passing.txt", "not-passing.txt");
    std::fs::write(&toml, &t).unwrap();
    std::fs::write(root.path().join("not-passing.txt"), "").unwrap();
    commit_oracle(root.path());
    let changes = |toml_text: &str| {
        std::fs::write(&toml, toml_text).unwrap();
        std::fs::write(root.path().join("not-passing.txt"), "60900 FailsOnPurpose\n").unwrap();
        let o = Command::new(env!("CARGO_BIN_EXE_al-test-cli"))
            .arg("--root")
            .arg(root.path())
            .args(["--list-changes", "HEAD"])
            .output()
            .unwrap();
        (
            o.status.code().unwrap_or(-1),
            String::from_utf8_lossy(&o.stdout).to_string(),
        )
    };
    let (code, md) = changes(&t);
    assert_eq!(code, 1, "{md}");
    // The bump: a new pin in oracle.toml.
    let (code, md) = changes(&t.replace("corpus_commit = \"", "corpus_commit = \"1"));
    assert_eq!(code, 6, "{md}");
    assert!(
        md.contains("the corpus pin moves") && md.contains("60900 FailsOnPurpose"),
        "{md}"
    );
}

// ADR-081 decision 2: metrics/awaiting-pending.txt gains an id only at a new pin. An id added at the pin of the base
// file makes `--list-changes` exit 3 (a list that may only shrink grew); a deleted one does not.
#[test]
fn list_changes_refuses_a_pending_id_added_at_the_same_pin() {
    let root = root_with_a_failing_test();
    let pending = root.path().join("metrics/awaiting-pending.txt");
    std::fs::create_dir_all(pending.parent().unwrap()).unwrap();
    std::fs::write(&pending, "corpus abc\nkept\n").unwrap();
    commit_oracle(root.path());
    let changes = |text: &str| {
        std::fs::write(&pending, text).unwrap();
        let o = Command::new(env!("CARGO_BIN_EXE_al-test-cli"))
            .arg("--root")
            .arg(root.path())
            .args(["--list-changes", "HEAD"])
            .output()
            .unwrap();
        (
            o.status.code().unwrap_or(-1),
            String::from_utf8_lossy(&o.stdout).to_string(),
        )
    };
    let (code, md) = changes("corpus abc\nadded\nkept\n");
    assert_eq!(code, 3, "{md}");
    assert!(
        md.contains("metrics/awaiting-pending.txt") && md.contains("added"),
        "{md}"
    );
    assert_eq!(changes("corpus abc\n").0, 0);
    assert_eq!(changes("corpus def\nadded\nkept\n").0, 0);
    // A contradicted case row is the one row that may come in at the same pin: CI runs main's check and refuses the row
    // that main does not give (`tools/contradicted_assumptions.py --added`). Every other row stays refused here.
    let case = "c contradicted-case 29 - 1 T";
    let (code, md) = changes(&format!("corpus abc\nkept\nc contradicted 7\n{case}\n"));
    assert_eq!(code, 0, "{md}");
    assert!(md.contains("1 contradicted case row"), "{md}");
    for other in ["c contradicted 7", "c area abc 7"] {
        let (code, md) = changes(&format!("corpus abc\nkept\n{other}\n"));
        assert_eq!(code, 3, "{other}: {md}");
    }
    let (code, md) = changes(&format!("corpus abc\nadded\nkept\nc contradicted 7\n{case}\n"));
    assert_eq!(code, 3, "{md}");
}

/// The base oracle of the rename-map tests: `FailsOnPurpose` was called `WasFailing` on the old pin.
const ORACLE_OLD_NAME: &str = r#"<?xml version='1.0' encoding='utf-8'?>
<testsuites name="DEFAULT" tests="2" failures="0" errors="0" skipped="0">
  <testsuite name="Codeunit 60900" tests="2" failures="0" errors="0" skipped="0">
    <testcase classname="Codeunit 60900" name="Passes" time="0.001" />
    <testcase classname="Codeunit 60900" name="WasFailing" time="0.001" />
  </testsuite>
</testsuites>
"#;

/// A fixture root after a corpus pin move: the base revision (HEAD) has [`ORACLE_OLD_NAME`] and the list `base_list`,
/// the corpus checkout has the fixture's oracle and a rename map with `map_lines` (none: no map file).
fn renamed_root(map_lines: &[&str], base_list: &str) -> tempfile::TempDir {
    let lines: Vec<String> = map_lines.iter().map(|l| l.to_string()).collect();
    let root = fake_root(move |corpus| {
        if !lines.is_empty() {
            std::fs::write(
                corpus.join("tests/rename-map.tsv"),
                format!("# map\nold_key\tnew_key\n{}\n", lines.join("\n")),
            )
            .unwrap();
        }
    });
    let junit = root.path().join("oracle/27/junit.xml");
    let bumped = std::fs::read_to_string(&junit).unwrap();
    std::fs::write(&junit, ORACLE_OLD_NAME).unwrap();
    std::fs::write(root.path().join("not-passing.txt"), base_list).unwrap();
    commit_oracle(root.path());
    std::fs::write(&junit, bumped).unwrap();
    root
}

const RENAME: &str = "app/60900/WasFailing\tapp/60900/FailsOnPurpose";

// ADR-065 amendment 1 (owner decision 2026-11-28): a case that passed on the old pin and that the rename map sends to a
// new key must pass under it; a bump that would list it is red and names the old key, the new key and the version.
#[test]
fn a_renamed_case_that_passed_and_now_fails_makes_the_bump_red() {
    let root = renamed_root(&[RENAME], "");
    let (code, _, err) = run_fixture(root.path(), "", &["--list-new-cases", "HEAD"]);
    assert_eq!(code, 1, "{err}");
    assert!(
        err.contains("BC 27.5: renamed or moved case lost its pass (ADR-065 amendment 1): old key 60900 WasFailing -> new key 60900 FailsOnPurpose: fail:"),
        "{err}"
    );
    assert_eq!(
        std::fs::read_to_string(root.path().join("not-passing.txt")).unwrap(),
        ""
    );
    // A line to a key no oracle has loses the passing case: red too.
    let root = renamed_root(&["app/60900/WasFailing\tapp/60900/Nowhere"], "");
    let (code, _, err) = run_fixture(root.path(), "", &["--list-new-cases", "HEAD"]);
    assert_eq!(code, 1, "{err}");
    assert!(
        err.contains("the rename map sends the passing case 60900 WasFailing to 60900 Nowhere"),
        "{err}"
    );
    // Neighbor: without a map line the old case was removed and the new one is new (ADR-065 section 3), as before. The
    // run names the removed passing case, as information.
    let root = renamed_root(&[], "");
    let (code, _, err) = run_fixture(root.path(), "", &["--list-new-cases", "HEAD"]);
    assert_eq!(code, 0, "{err}");
    assert!(
        err.contains(
            "note: BC 27.5: 1 passing case(s) removed from the corpus (ADR-065 section 3)\n  60900 WasFailing\n"
        ),
        "{err}"
    );
    assert_eq!(
        std::fs::read_to_string(root.path().join("not-passing.txt"))
            .unwrap()
            .lines()
            .filter(|l| !l.starts_with('#'))
            .collect::<Vec<_>>(),
        ["60900 FailsOnPurpose"]
    );
}

// ADR-065 amendment 1: the line of a listed case the map renames moves to the new key, once.
#[test]
fn a_renamed_listed_case_keeps_its_line_moved_not_duplicated() {
    let root = renamed_root(&[RENAME], "60900 WasFailing\n");
    let (code, _, err) = run_fixture(
        root.path(),
        "60900 WasFailing\n",
        &["--list-new-cases", "HEAD", "--prune-not-passing"],
    );
    assert_eq!(code, 0, "{err}");
    let list = std::fs::read_to_string(root.path().join("not-passing.txt")).unwrap();
    assert_eq!(
        list.lines().filter(|l| !l.starts_with('#')).collect::<Vec<_>>(),
        ["60900 FailsOnPurpose"],
        "{list}"
    );
}

/// `--list-changes HEAD` on a renamed root whose oracle.toml names `not-passing.txt`, with the list `list`.
fn renamed_changes(root: &Path, list: &str) -> (i32, String) {
    std::fs::write(root.join("not-passing.txt"), list).unwrap();
    let o = Command::new(env!("CARGO_BIN_EXE_al-test-cli"))
        .arg("--root")
        .arg(root)
        .args(["--list-changes", "HEAD"])
        .output()
        .unwrap();
    (
        o.status.code().unwrap_or(-1),
        String::from_utf8_lossy(&o.stdout).to_string() + &String::from_utf8_lossy(&o.stderr),
    )
}

fn renamed_root_named_list(base_list: &str, strict: Option<&str>) -> tempfile::TempDir {
    renamed_root_named_list_with(RENAME, base_list, strict)
}

/// [`renamed_root_named_list`] with the map line `map_line`.
fn renamed_root_named_list_with(map_line: &str, base_list: &str, strict: Option<&str>) -> tempfile::TempDir {
    let root = fake_root(|corpus| {
        std::fs::write(
            corpus.join("tests/rename-map.tsv"),
            format!("old_key\tnew_key\n{map_line}\n"),
        )
        .unwrap();
    });
    let toml = root.path().join("oracle/oracle.toml");
    let t = std::fs::read_to_string(&toml)
        .unwrap()
        .replace("metrics/27/not-passing.txt", "not-passing.txt");
    std::fs::write(&toml, t).unwrap();
    if let Some(strict) = strict {
        std::fs::create_dir_all(root.path().join("metrics/27")).unwrap();
        std::fs::write(root.path().join("metrics/27/strict-order-not-run.txt"), strict).unwrap();
    }
    let junit = root.path().join("oracle/27/junit.xml");
    let bumped = std::fs::read_to_string(&junit).unwrap();
    std::fs::write(&junit, ORACLE_OLD_NAME).unwrap();
    std::fs::write(root.path().join("not-passing.txt"), base_list).unwrap();
    commit_oracle(root.path());
    std::fs::write(&junit, bumped).unwrap();
    root
}

// ADR-065 amendment 1 and owner decision 2: against the base, a line for the new key of a renamed case that passed is a
// regression the owner approves; a moved line of a listed case is neither a new case nor a regression.
#[test]
fn list_changes_reads_a_renamed_case_under_its_old_key() {
    let root = renamed_root_named_list("", None);
    let (code, md) = renamed_changes(root.path(), "60900 FailsOnPurpose\n");
    assert_eq!(code, 1, "{md}");
    assert!(md.contains("Regressions accepted by this pull request (1)"), "{md}");
    let root = renamed_root_named_list("60900 WasFailing\n", None);
    let (code, md) = renamed_changes(root.path(), "60900 FailsOnPurpose\n");
    assert_eq!(code, 0, "{md}");
    assert!(
        !md.contains("New cases listed") && md.contains("Lines moved to new keys (1)"),
        "{md}"
    );
}

// ADR-065 amendment 1, item 2: a passing case the map sends to a key no oracle of the version has makes `--list-changes`
// red with its own exit code (4), so PR CI and the bump bot's commit step stop; a listed case sent there does not.
#[test]
fn list_changes_is_red_when_the_map_sends_a_passing_case_nowhere() {
    let root = renamed_root_named_list_with("app/60900/WasFailing\tapp/60900/Nowhere", "", None);
    let (code, md) = renamed_changes(root.path(), "");
    assert_eq!(code, 4, "{md}");
    assert!(
        md.contains("the rename map sends the passing case 60900 WasFailing to 60900 Nowhere"),
        "{md}"
    );
    let root = renamed_root_named_list_with("app/60900/WasFailing\tapp/60900/Nowhere", "60900 WasFailing\n", None);
    let (code, md) = renamed_changes(root.path(), "");
    assert_eq!(code, 0, "{md}");
    assert!(!md.contains("sends the passing case"), "{md}");
}

// ADR-081 amendment 2, points 2 and 7: a case that passed and that real BC skips or fails in the new oracle makes
// `--list-changes` red (4), also when its old pass was flagged. A removed passing case is a note and exit 0 (ADR-065
// section 3).
#[test]
fn list_changes_is_red_when_bc_skips_or_fails_a_passing_case() {
    let changes = |map_line: &str, verdict: &str| {
        let root = renamed_root_named_list_with(map_line, "", None);
        let junit = root.path().join("oracle/27/junit.xml");
        let case = r#"name="FailsOnPurpose" time="0.001" "#;
        let head = std::fs::read_to_string(&junit).unwrap();
        let verdict = format!("{case}>{verdict}</testcase>");
        let head = head.replace(&format!("{case}/>"), &verdict);
        assert!(head.contains(&verdict), "{head}");
        std::fs::write(&junit, head).unwrap();
        // The old pass ran through an assumption.
        std::fs::write(
            root.path().join("before-27.json"),
            r#"{"flagged_passes":[{"codeunit":60900,"test":"WasFailing","assumptions":["x"]}]}"#,
        )
        .unwrap();
        let o = Command::new(env!("CARGO_BIN_EXE_al-test-cli"))
            .arg("--root")
            .arg(root.path())
            .args(["--list-changes", "HEAD", "--pass-loss-before"])
            .arg(root.path().join("before.json"))
            .output()
            .unwrap();
        (
            o.status.code().unwrap_or(-1),
            String::from_utf8_lossy(&o.stdout).to_string(),
        )
    };
    for (verdict, does) in [
        ("<skipped/>", "skips"),
        (r#"<failure message="Wrong">Wrong</failure>"#, "fails"),
    ] {
        let (code, md) = changes(RENAME, verdict);
        assert_eq!(code, 4, "{md}");
        assert!(
            md.contains(&format!("real BC {does} the case 60900 FailsOnPurpose"))
                && md.contains("the old case 60900 WasFailing passed"),
            "{md}"
        );
    }
    // No map line for the old case: it was removed.
    let (code, md) = changes("app/60900/Other\tapp/60900/Passes", "");
    assert_eq!(code, 0, "{md}");
    assert!(
        md.contains("1 passing case(s) removed from the corpus (ADR-065 section 3)\n  60900 WasFailing\n"),
        "{md}"
    );
}

// ADR-065 amendment 1 and ADR-070 decision 5: a bump rewrites a strict-list line the map renames in place, and
// `--list-changes` does not count the moved line as added (that list only shrinks).
#[test]
fn a_bump_moves_a_renamed_strict_list_line_and_list_changes_accepts_it() {
    let strict = "# header\n\n# reason\n60900 WasFailing\n";
    let root = renamed_root_named_list("60900 WasFailing\n", Some(strict));
    let o = Command::new(env!("CARGO_BIN_EXE_al-test-cli"))
        .arg("--root")
        .arg(root.path())
        .args([
            "--no-deps",
            "--bc-version",
            "27",
            "--list-new-cases",
            "HEAD",
            "--prune-not-passing",
        ])
        .output()
        .unwrap();
    let err = String::from_utf8_lossy(&o.stderr).to_string();
    assert_eq!(o.status.code(), Some(0), "{err}");
    assert_eq!(
        std::fs::read_to_string(root.path().join("metrics/27/strict-order-not-run.txt")).unwrap(),
        "# header\n\n# reason\n60900 FailsOnPurpose\n"
    );
    let now = std::fs::read_to_string(root.path().join("not-passing.txt")).unwrap();
    let (code, md) = renamed_changes(root.path(), &now);
    assert_eq!(code, 0, "{md}");
}

/// Runs the CLI on a fixture root in BC's order (`AL_STRICT_ORDER_ALL=1`, ADR-070 decision 5) against the default list
/// `list` and the strict list `strict` (`metrics/27/strict-order-not-run.txt`), with `extra` flags. Returns the exit
/// code and standard error.
fn run_strict(root: &Path, list: &str, strict: &str, extra: &[&str]) -> (i32, String) {
    let base = root.join("not-passing.txt");
    std::fs::write(&base, list).unwrap();
    std::fs::create_dir_all(root.join("metrics/27")).unwrap();
    std::fs::write(root.join("metrics/27/strict-order-not-run.txt"), strict).unwrap();
    let o = Command::new(env!("CARGO_BIN_EXE_al-test-cli"))
        .env("AL_STRICT_ORDER_ALL", "1")
        .arg("--root")
        .arg(root)
        .args(["--no-deps", "--bc-version", "27", "--baseline"])
        .arg(&base)
        .args(extra)
        .output()
        .unwrap();
    (
        o.status.code().unwrap_or(-1),
        String::from_utf8_lossy(&o.stderr).to_string(),
    )
}

// ADR-070 decision 5 (orchestrator decision of 2026-11-23): the whole corpus in BC's order holds the default lists plus
// the strict list. The strict list excuses a case that is not run, never one that fails.
#[test]
fn in_bcs_order_an_unlisted_failure_fails_the_run_and_the_strict_list_does_not_excuse_it() {
    let root = root_with_a_failing_test();
    let (code, err) = run_strict(root.path(), "60900 FailsOnPurpose\n", "", &[]);
    assert_eq!(code, 0, "{err}");
    let (code, err) = run_strict(root.path(), "", "", &[]);
    assert_eq!(code, 1, "{err}");
    assert!(
        err.contains("60900 FailsOnPurpose  [fail: the harness fixture fails on purpose]"),
        "{err}"
    );
    let (code, err) = run_strict(root.path(), "", "# not run: x\n60900 FailsOnPurpose\n", &[]);
    assert_eq!(code, 1, "{err}");
    assert!(
        err.contains("60900 FailsOnPurpose  [fail: the harness fixture fails on purpose]"),
        "{err}"
    );
}

// A default line whose case passes in BC's order belongs to the default run: printed, never stale, never pruned. A strict
// line whose case passes is stale; `--prune-not-passing` deletes it from the strict list alone and keeps the comments.
#[test]
fn in_bcs_order_only_the_strict_list_has_stale_lines_and_pruning_never_writes_a_default_list() {
    let root = root_with_a_failing_test();
    let default = "60900 FailsOnPurpose\n60900 Passes\n";
    let (code, err) = run_strict(root.path(), default, "", &[]);
    assert_eq!(code, 0, "{err}");
    assert!(
        err.contains("of the default not-passing list pass in BC's order") && err.contains("60900 Passes"),
        "{err}"
    );
    let strict = "# header\n\n# not run: a reason\n60900 Passes\n";
    let (code, err) = run_strict(root.path(), "60900 FailsOnPurpose\n", strict, &[]);
    assert_eq!(code, 1, "{err}");
    assert!(
        err.contains("strict-order-not-run.txt") && err.contains("60900 Passes  [passes]"),
        "{err}"
    );
    assert!(err.contains("AL_STRICT_ORDER_ALL=1 al-test-cli"), "{err}");
    let (code, err) = run_strict(root.path(), default, strict, &["--prune-not-passing"]);
    assert_eq!(code, 0, "{err}");
    assert_eq!(
        std::fs::read_to_string(root.path().join("not-passing.txt")).unwrap(),
        default
    );
    assert_eq!(
        std::fs::read_to_string(root.path().join("metrics/27/strict-order-not-run.txt")).unwrap(),
        "# header\n"
    );
    let (code, err) = run_strict(root.path(), default, "", &["--list-new-cases", "HEAD"]);
    assert_eq!(code, 2, "{err}");
    assert!(err.contains("AL_STRICT_ORDER_ALL"), "{err}");
}

// The strict list only shrinks: `--list-changes` exits 3 on a line added against a base branch that has the file, and
// on a seed's line (the base has no file) whose paragraph has no `# not run:` reason naming an issue (al-runner issue
// 8948 item 1).
#[test]
fn list_changes_refuses_a_line_added_to_the_strict_list() {
    let root = root_with_a_failing_test();
    let toml = root.path().join("oracle/oracle.toml");
    let t = std::fs::read_to_string(&toml)
        .unwrap()
        .replace("metrics/27/not-passing.txt", "not-passing.txt");
    std::fs::write(&toml, t).unwrap();
    std::fs::write(root.path().join("not-passing.txt"), "").unwrap();
    let strict = root.path().join("metrics/27/strict-order-not-run.txt");
    std::fs::create_dir_all(strict.parent().unwrap()).unwrap();
    let changes = |text: &str| {
        std::fs::write(&strict, text).unwrap();
        let o = Command::new(env!("CARGO_BIN_EXE_al-test-cli"))
            .arg("--root")
            .arg(root.path())
            .args(["--list-changes", "HEAD"])
            .output()
            .unwrap();
        (
            o.status.code().unwrap_or(-1),
            String::from_utf8_lossy(&o.stdout).to_string(),
        )
    };
    // The base has no strict list yet: a seed line needs its issue.
    let seed = |root: &Path| {
        let _ = std::fs::remove_dir_all(root.join("metrics"));
        commit_oracle(root);
        std::fs::create_dir_all(root.join("metrics/27")).unwrap();
    };
    seed(root.path());
    let (code, md) = changes("# header\n\n60900 FailsOnPurpose\n");
    assert_eq!(code, 3, "{md}");
    assert!(
        md.contains("names `issue <number>`") && md.contains("60900 FailsOnPurpose"),
        "{md}"
    );
    let (code, md) = changes("# header\n\n# not run: a reason (runner issue 1).\n60900 FailsOnPurpose\n");
    assert_eq!(code, 0, "{md}");
    std::fs::remove_dir_all(root.path().join(".git")).unwrap();
    commit_oracle(root.path());
    let (code, md) = changes("60900 FailsOnPurpose\n60900 Passes\n");
    assert_eq!(code, 3, "{md}");
    assert!(
        md.contains("strict-order-not-run.txt") && md.contains("60900 Passes"),
        "{md}"
    );
    let (code, md) = changes("");
    assert_eq!(code, 0, "{md}");
}

// ADR-070 decision 5, second rule (al-runner issue 8943): a listed codeunit whose every case passes in the default order
// and in BC's order fails the run with the line to delete. The CLI wiring is under test: the main pass, the suite mapping
// and the exit code. A run that lists no such codeunit exits 0.
#[test]
fn a_listed_codeunit_that_passes_in_both_orders_fails_the_run_and_says_to_delete_its_line() {
    let root = fake_root(|fixture| {
        std::fs::write(
            fixture.join("tests/app/Only.al"),
            "codeunit 60901 \"Harness Only\"\n{\n    Subtype = Test;\n\n    [Test]\n    procedure AlsoPasses()\n    begin\n    end;\n}\n",
        )
        .unwrap();
    });
    let junit = root.path().join("oracle/27/junit.xml");
    let text = std::fs::read_to_string(&junit).unwrap().replace(
        "</testsuites>",
        "  <testsuite name=\"Codeunit 60901\" tests=\"1\" failures=\"0\" errors=\"0\" skipped=\"0\">\n    <testcase classname=\"Codeunit 60901\" name=\"AlsoPasses\" time=\"0.001\" />\n  </testsuite>\n</testsuites>",
    );
    std::fs::write(&junit, text).unwrap();
    let list = |text: &str| {
        std::fs::create_dir_all(root.path().join("metrics")).unwrap();
        std::fs::write(root.path().join(al_test_cli::strict_order::LIST), text).unwrap();
    };
    // The token is built here, so this file holds no token the citation check reads.
    let only = format!("{}:\"Harness Only\"\n", al_test_cli::citation::PREFIX);
    for (text, code) in [("", 0), (only.as_str(), 1)] {
        list(text);
        let (got, _, err) = run_fixture(root.path(), "60900 FailsOnPurpose\n", &[]);
        assert_eq!(got, code, "{text:?}: {err}");
        assert_eq!(
            err.contains(
                "every case of codeunit \"Harness Only\" passes in the default order and in BC's order; delete its line"
            ),
            code == 1,
            "{text:?}: {err}"
        );
    }
}

/// The corpus app depends on corpus apps next to it (corpus `tests/al-language/app.json`: the internals fixture and the
/// cross-app fixtures A, B, C, where B depends on A). The CLI loads each from source before the app under test, in
/// dependency order, whatever order the app declares them in: here the app declares B before A, and the test passes only
/// when B's codeunit reaches A's.
#[test]
fn the_corpus_apps_the_app_under_test_depends_on_are_loaded_from_source() {
    let root = fake_root(|corpus| {
        let app = |name: &str, json: &str, al: &str| {
            let d = corpus.join("tests").join(name);
            std::fs::create_dir_all(&d).unwrap();
            std::fs::write(d.join("app.json"), json).unwrap();
            std::fs::write(d.join("Objects.al"), al).unwrap();
        };
        let dep =
            |id: &str, name: &str| format!(r#"{{"id":"{id}","name":"{name}","publisher":"Test","version":"1.0.0.0"}}"#);
        let a_id = "0a1b2c3d-0000-4000-8000-00000000000a";
        let b_id = "0a1b2c3d-0000-4000-8000-00000000000b";
        app(
            "dep-a",
            &format!(
                r#"{{"id":"{a_id}","name":"Harness Dep A","publisher":"Test","version":"1.0.0.0","dependencies":[],"idRanges":[{{"from":61900,"to":61909}}],"runtime":"16.0","target":"Cloud"}}"#
            ),
            "codeunit 61900 \"Harness A\" { procedure Value(): Integer begin exit(7); end; }",
        );
        app(
            "dep-b",
            &format!(
                r#"{{"id":"{b_id}","name":"Harness Dep B","publisher":"Test","version":"1.0.0.0","dependencies":[{}],"idRanges":[{{"from":61910,"to":61919}}],"runtime":"16.0","target":"Cloud"}}"#,
                dep(a_id, "Harness Dep A")
            ),
            "codeunit 61910 \"Harness B\" { procedure Value(): Integer var A: Codeunit \"Harness A\"; begin exit(A.Value() * 2); end; }",
        );
        std::fs::write(
            corpus.join("tests/app/app.json"),
            format!(
                r#"{{"id":"0a1b2c3d-0000-4000-8000-000000000001","name":"Harness Fixture","publisher":"Test","version":"1.0.0.0","platform":"27.0.0.0","application":"27.0.0.0","dependencies":[{},{}],"idRanges":[{{"from":60900,"to":60999}}],"runtime":"16.0","target":"Cloud"}}"#,
                dep(b_id, "Harness Dep B"),
                dep(a_id, "Harness Dep A")
            ),
        )
        .unwrap();
        std::fs::write(
            corpus.join("tests/app/Fixture.al"),
            r#"codeunit 60900 "Harness Fixture"
{
    Subtype = Test;

    [Test]
    procedure Passes()
    var
        B: Codeunit "Harness B";
    begin
        if B.Value() <> 14 then
            Error('B answered %1', B.Value());
    end;

    [Test]
    procedure FailsOnPurpose()
    begin
        Error('the harness fixture fails on purpose');
    end;
}
"#,
        )
        .unwrap();
    });
    let out = root.path().join("r.json");
    let o = Command::new(env!("CARGO_BIN_EXE_al-test-cli"))
        .arg("--root")
        .arg(root.path())
        .args(["--no-deps", "--no-ratchet", "--bc-version", "27", "--json"])
        .arg(&out)
        .output()
        .unwrap();
    let err = String::from_utf8_lossy(&o.stderr).to_string();
    let report: serde_json::Value = serde_json::from_str(
        &std::fs::read_to_string(&out).unwrap_or_else(|_| panic!("no report written; stderr:\n{err}")),
    )
    .unwrap();
    assert_eq!(report["overall"]["pass"], 1, "{}\n{err}", report["overall"]);
    assert_eq!(report["overall"]["fail"], 1, "{}\n{err}", report["overall"]);
}

/// ADR-084 conformance: a `--no-deps` run has the platform layer and no app layer. A test that reads the platform tables
/// `Integer` and `Windows Language` resolves both and passes; a test that names System Application's `Temp Blob` is not
/// run, its object "outside the workspace" (the fixture app declares System Application, which `--no-deps` does not
/// load).
#[test]
fn no_deps_resolves_platform_tables_and_not_system_application() {
    al_testfiles::system_app();
    let root = fake_root(|corpus| {
        std::fs::write(
            corpus.join("tests/app/app.json"),
            r#"{"id":"0a1b2c3d-0000-4000-8000-000000000001","name":"Harness Fixture","publisher":"Test","version":"1.0.0.0","platform":"27.0.0.0","application":"27.0.0.0","dependencies":[{"id":"63ca2fa4-4f03-4f2b-a480-172fef340d3f","name":"System Application","publisher":"Microsoft","version":"27.0.0.0"}],"idRanges":[{"from":60900,"to":60999}],"runtime":"16.0","target":"Cloud"}"#,
        )
        .unwrap();
        std::fs::write(
            corpus.join("tests/app/Fixture.al"),
            r#"codeunit 60900 "Harness Fixture"
{
    Subtype = Test;

    [Test]
    procedure Passes()
    var
        Numbers: Record Integer;
        Languages: Record "Windows Language";
    begin
        Numbers.SetRange(Number, 1, 3);
        if Numbers.Count() <> 3 then
            Error('Integer has %1 rows', Numbers.Count());
        Languages.SetRange("Language ID", 1033);
    end;

    [Test]
    procedure FailsOnPurpose()
    var
        Blob: Codeunit "Temp Blob";
    begin
        Blob.CreateInStream();
    end;
}
"#,
        )
        .unwrap();
    });
    let (out, junit) = (root.path().join("r.json"), root.path().join("r.xml"));
    let o = Command::new(env!("CARGO_BIN_EXE_al-test-cli"))
        .arg("--root")
        .arg(root.path())
        .args([
            "--no-deps",
            "--no-ratchet",
            "--no-download",
            "--bc-version",
            "27",
            "--json",
        ])
        .arg(&out)
        .arg("--junit")
        .arg(&junit)
        .output()
        .unwrap();
    let err = String::from_utf8_lossy(&o.stderr).to_string();
    let report = std::fs::read_to_string(&out).unwrap_or_else(|_| panic!("no report written; stderr:\n{err}"));
    let json: serde_json::Value = serde_json::from_str(&report).unwrap();
    assert_eq!(json["overall"]["pass"], 1, "{report}\n{err}");
    assert_eq!(json["overall"]["fail"], 0, "{report}\n{err}");
    assert_eq!(json["overall"]["not_run"], 1, "{report}\n{err}");
    let cases = std::fs::read_to_string(&junit).unwrap();
    assert!(
        cases.contains("Temp Blob") && cases.contains("outside the workspace"),
        "{cases}\n{err}"
    );
}

/// ADR-084 section 3: a `--no-deps` run takes `System.app` from the build of its leg only. A `System` package of another
/// major in a `--deps` folder does not serve the leg (on BC 27 the build is a 27 build, never "none needed").
#[test]
fn no_deps_takes_system_from_the_build_of_the_leg_not_from_deps() {
    al_testfiles::system_app();
    let root = fake_root(|_| {});
    let other = root.path().join("system-29");
    std::fs::create_dir_all(&other).unwrap();
    std::fs::write(
        other.join("app.json"),
        format!(
            r#"{{"id":"{}","name":"System","publisher":"Microsoft","version":"29.0.0.0","dependencies":[]}}"#,
            al_deps::select::SYSTEM_APP_ID
        ),
    )
    .unwrap();
    std::fs::write(
        other.join("Integer.Table.al"),
        "table 2000000026 Integer { fields { field(1; Number; Integer) { } } }",
    )
    .unwrap();
    let o = Command::new(env!("CARGO_BIN_EXE_al-test-cli"))
        .arg("--root")
        .arg(root.path())
        .args([
            "--no-deps",
            "--no-ratchet",
            "--no-download",
            "--bc-version",
            "27",
            "--deps",
        ])
        .arg(&other)
        .output()
        .unwrap();
    let (out, err) = (String::from_utf8_lossy(&o.stdout), String::from_utf8_lossy(&o.stderr));
    assert!(out.contains("bc build: 27."), "{out}\n{err}");
    assert!(!err.contains("System 29.0.0.0"), "{out}\n{err}");
}

/// The app the environment of the `env` suite adds (`extra_apps` in oracle.toml): one codeunit, which the tests run by
/// its id. It has the id of Tests-TestLibraries' "Reset State Before Test Run", which the test runner runs before
/// every test when it is installed (al-testrun `runner_reset.rs`); its OnRun does nothing.
const ENV_APP_ID: &str = "0a1b2c3d-0000-4000-8000-0000000000e1";

/// A fixture root whose main app and suite `env` each test whether codeunit 130301 of the app "Harness Env Lib" is
/// installed. The suite names that app in `extra_apps`; the app itself is in `env-lib/` of the root (outside the
/// corpus), to be passed with `--deps`.
fn root_with_an_environment_suite() -> tempfile::TempDir {
    // Codeunit.Run of an id no installed app has raises an error (corpus:"Test Codeunit Run Missing"/CodeunitRun_MissingId_RaisesObjectDoesNotExist).
    let probe = |cu: u32, name: &str, test: &str, installed: bool| {
        let call = if installed { "" } else { "asserterror " };
        format!(
            r#"codeunit {cu} "{name}"
{{
    Subtype = Test;

    [Test]
    procedure {test}()
    begin
        {call}Codeunit.Run(130301);
    end;
}}
"#
        )
    };
    let root = fake_root(|corpus| {
        std::fs::write(
            corpus.join("tests/app/Absent.al"),
            probe(60901, "Harness Env Absent", "EnvAppIsAbsent", false),
        )
        .unwrap();
        let suite = corpus.join("tests/suite-app");
        std::fs::create_dir_all(&suite).unwrap();
        std::fs::write(
            suite.join("app.json"),
            r#"{"id":"0a1b2c3d-0000-4000-8000-0000000000e2","name":"Harness Env Suite","publisher":"Test","version":"1.0.0.0","dependencies":[],"idRanges":[{"from":60960,"to":60969}],"runtime":"16.0","target":"Cloud"}"#,
        )
        .unwrap();
        std::fs::write(
            suite.join("Present.al"),
            probe(60960, "Harness Env Present", "EnvAppIsLoaded", true),
        )
        .unwrap();
    });
    let at = |p: &str| root.path().join(p);
    let lib = at("env-lib");
    std::fs::create_dir_all(&lib).unwrap();
    std::fs::write(
        lib.join("app.json"),
        format!(
            r#"{{"id":"{ENV_APP_ID}","name":"Harness Env Lib","publisher":"Test","version":"1.0.0.0","dependencies":[],"idRanges":[{{"from":130301,"to":130301}}],"runtime":"16.0","target":"Cloud"}}"#
        ),
    )
    .unwrap();
    std::fs::write(
        lib.join("Lib.al"),
        "codeunit 130301 \"Reset State Before Test Run\" { trigger OnRun() begin end; }",
    )
    .unwrap();
    std::fs::write(
        at("oracle/27/junit.xml"),
        r#"<?xml version='1.0' encoding='utf-8'?>
<testsuites name="DEFAULT" tests="3" failures="0" errors="0" skipped="0">
  <testsuite name="Codeunit 60900" tests="2" failures="0" errors="0" skipped="0">
    <testcase classname="Codeunit 60900" name="Passes" time="0.001" />
    <testcase classname="Codeunit 60900" name="FailsOnPurpose" time="0.001" />
  </testsuite>
  <testsuite name="Codeunit 60901" tests="1" failures="0" errors="0" skipped="0">
    <testcase classname="Codeunit 60901" name="EnvAppIsAbsent" time="0.001" />
  </testsuite>
</testsuites>
"#,
    )
    .unwrap();
    std::fs::write(
        at("oracle/27/junit-env.xml"),
        r#"<?xml version='1.0' encoding='utf-8'?>
<testsuites name="DEFAULT" tests="1" failures="0" errors="0" skipped="0">
  <testsuite name="Codeunit 60960" tests="1" failures="0" errors="0" skipped="0">
    <testcase classname="Codeunit 60960" name="EnvAppIsLoaded" time="0.001" />
  </testsuite>
</testsuites>
"#,
    )
    .unwrap();
    let toml = std::fs::read_to_string(at("oracle/oracle.toml")).unwrap();
    std::fs::write(
        at("oracle/oracle.toml"),
        format!(
            r#"{toml}
[[version.suite]]
name = "env"
app = "fixture/tests/suite-app"
oracle = "27/junit-env.xml"
baseline = "metrics/27/not-passing-env.txt"
extra_apps = [{{ id = "{ENV_APP_ID}", name = "Harness Env Lib" }}]
"#
        ),
    )
    .unwrap();
    std::fs::create_dir_all(at("metrics/27")).unwrap();
    std::fs::write(at("metrics/27/not-passing.txt"), "60900 FailsOnPurpose\n").unwrap();
    std::fs::write(at("metrics/27/not-passing-env.txt"), "").unwrap();
    root
}

/// Runs the CLI on `root` with downloads off (`--no-download`: the Microsoft apps come from the artifact cache only) and
/// the env app as a package folder. No app of the root declares a Microsoft app; the platform layer (`System.app`) still
/// comes from the cache (ADR-084 decision 2).
fn cli_env(root: &Path, args: &[&str]) -> (i32, String, String) {
    let out = Command::new(env!("CARGO_BIN_EXE_al-test-cli"))
        .arg("--root")
        .arg(root)
        .args(["--bc-version", "27", "--no-download", "--deps"])
        .arg(root.join("env-lib"))
        .args(args)
        .output()
        .unwrap();
    (
        out.status.code().unwrap_or(-1),
        String::from_utf8_lossy(&out.stdout).into(),
        String::from_utf8_lossy(&out.stderr).into(),
    )
}

// A suite with `extra_apps` (the corpus testlibraries app: corpus .github/workflows/ci.yml, job test-testlibraries) runs
// in an environment of its own: the apps are installed for its tests and not for the main app's. One report and one
// JUnit file per app, as for any suite.
#[test]
fn a_suite_with_extra_apps_runs_in_its_own_environment() {
    let root = root_with_an_environment_suite();
    let dir = root.path().join("out");
    std::fs::create_dir_all(&dir).unwrap();
    let json = dir.join("pass-rate.json");
    let junit = dir.join("runtime-junit.xml");
    let (code, out, err) = cli_env(
        root.path(),
        &["--json", json.to_str().unwrap(), "--junit", junit.to_str().unwrap()],
    );
    assert_eq!(code, 0, "{out}\n{err}");
    let report: serde_json::Value = serde_json::from_str(
        &std::fs::read_to_string(&json).unwrap_or_else(|_| panic!("no report; stdout:\n{out}\nstderr:\n{err}")),
    )
    .unwrap();
    // The main app: Passes and EnvAppIsAbsent pass (the env app is not installed there), FailsOnPurpose fails.
    assert_eq!(report["overall"]["total"], 3, "{report}");
    assert_eq!(report["overall"]["pass"], 2, "{report}\n{err}");
    let suites = report["suites"].as_array().unwrap();
    assert_eq!(suites.len(), 1, "{report}");
    assert_eq!(suites[0]["name"], "env");
    assert_eq!(suites[0]["counts"]["total"], 1);
    assert_eq!(suites[0]["counts"]["pass"], 1, "{report}\n{err}");
    let main_junit = std::fs::read_to_string(dir.join("runtime-junit.xml")).unwrap();
    assert!(
        main_junit.contains("EnvAppIsAbsent") && !main_junit.contains("EnvAppIsLoaded"),
        "{main_junit}"
    );
    let env_junit = std::fs::read_to_string(dir.join("runtime-junit-env.xml")).unwrap();
    assert!(
        env_junit.contains("EnvAppIsLoaded") && !env_junit.contains("EnvAppIsAbsent"),
        "{env_junit}"
    );
    assert!(out.contains("BC 27.5 env: 1/1 pass"), "{out}");
    // The suite's list (ADR-065): a line of the suite's that passes is stale in its own file, and
    // --prune-not-passing deletes it there while the main app's list keeps its own line.
    let env_list = root.path().join("metrics/27/not-passing-env.txt");
    std::fs::write(&env_list, "60960 EnvAppIsLoaded\n").unwrap();
    let (code, out, err) = cli_env(root.path(), &[]);
    assert_eq!(code, 1, "{out}\n{err}");
    assert!(
        err.contains("BC 27.5 env: 1 stale line(s)") && err.contains("60960 EnvAppIsLoaded  [passes]"),
        "{err}"
    );
    let (code, out, err) = cli_env(root.path(), &["--prune-not-passing"]);
    assert_eq!(code, 0, "{out}\n{err}");
    let env_now = std::fs::read_to_string(&env_list).unwrap();
    assert!(!env_now.contains("60960"), "{env_now}");
    let main_now = std::fs::read_to_string(root.path().join("metrics/27/not-passing.txt")).unwrap();
    assert!(
        main_now.contains("60900 FailsOnPurpose") && !main_now.contains("60900 Passes"),
        "{main_now}"
    );
    // A selection of the suite's codeunit runs only its environment; --baseline-diff lists the suite.
    let (code, out, err) = cli_env(root.path(), &["--codeunit", "60960", "--baseline-diff"]);
    assert_eq!(code, 0, "{out}\n{err}");
    assert!(out.contains("BC 27.5 env: 1/1 pass"), "{out}");
    assert!(out.contains("BC 27.5 env"), "{out}");
    // A selection of the main app's codeunit does not run the suite.
    let (code, out, err) = cli_env(root.path(), &["--codeunit", "60901"]);
    assert_eq!(code, 0, "{out}\n{err}");
    assert!(out.contains("BC 27.5: 1/1 pass"), "{out}");
    // --explain finds a test of the suite.
    let (code, out, err) = cli_env(root.path(), &["--explain", "EnvAppIsLoaded"]);
    assert_eq!(code, 0, "{out}\n{err}");
    assert!(out.contains("env: test EnvAppIsLoaded"), "{out}");
    // A selection or a test name that no pass has is still an error.
    let (code, _, err) = cli_env(root.path(), &["--codeunit", "60999"]);
    assert_eq!(code, 2, "{err}");
    assert!(err.contains("matches no test"), "{err}");
    let (code, _, err) = cli_env(root.path(), &["--explain", "NoSuchTest"]);
    assert_eq!(code, 2, "{err}");
    assert!(err.contains("no test matches `NoSuchTest`"), "{err}");
}

#[test]
fn markdown_summary_is_written() {
    // The summary of every version of the shared run ...
    let shared = all_versions();
    assert_eq!(shared.code, 0, "{}", shared.err);
    for v in oracle_file().versions {
        let md = std::fs::read_to_string(shared.file("pass-rate", v.major, "md")).unwrap();
        let cases = shared.selected_of(oracle_cases(&v.junit, OracleFormat::Junit));
        let total = cases.iter().filter(|c| !c.bc_failed).count();
        assert!(
            md.starts_with(&format!("- BC {}.", v.major)) && md.contains(&format!(" of {total} (")),
            "{md}"
        );
        assert_eq!(md.lines().count(), 1, "one line per version: {md}");
    }
    // ... and `--markdown` of a single-version run writes the file it is given.
    let one = small_run();
    assert_eq!(one.code, 0, "{}", one.err);
    assert!(one.markdown.contains(" passed, "), "{}", one.markdown);
}

#[test]
fn the_first_line_names_the_target() {
    // A run over every version starts with the oldest one's target and names the others.
    let shared = all_versions();
    assert_eq!(shared.code, 0, "{}", shared.err);
    let versions = oracle_file().versions;
    let oldest = versions.iter().min_by_key(|v| v.major).unwrap();
    // A selection puts its own line first, so the target line follows it.
    assert_eq!(
        shared.out.lines().nth(1),
        Some(target_line(oldest).as_str()),
        "{}",
        shared.out
    );
    for v in &versions {
        let line = target_line(v);
        assert!(shared.out.lines().any(|l| l == line), "{line} in {}", shared.out);
    }
    // `--bc-version` picks one.
    let (code, out, err) = onprem_27_run();
    assert_eq!(*code, 0, "{err}");
    assert_eq!(out.lines().nth(1), Some(target_line(&version(27)).as_str()), "{out}");
}

#[test]
fn an_unknown_bc_version_exits_2_and_lists_the_known_ones() {
    require_corpus();
    let (code, _, err) = cli(&["--bc-version", "99"]);
    assert_eq!(code, 2, "{err}");
    assert!(
        err.contains("no oracle for BC 99") && err.contains(&version(27).bc_version),
        "{err}"
    );
}

#[test]
fn bc_26_is_not_supported() {
    require_corpus();
    let (code, _, err) = cli(&["--bc-version", "26"]);
    assert_eq!(code, 2, "{err}");
    assert!(err.contains("27 and later only"), "{err}");
}

#[test]
fn the_default_is_the_newest_version_with_an_oracle() {
    let run = small_run();
    assert_eq!(run.code, 0, "{}", run.err);
    let newest = oracle_file().versions.into_iter().max_by_key(|v| v.major).unwrap();
    // The selection's own line comes first.
    assert_eq!(
        run.out.lines().nth(1),
        Some(target_line(&newest).as_str()),
        "{}",
        run.out
    );
}

#[test]
fn all_versions_runs_each_oracle_writes_per_version_files_and_compares() {
    let run = all_versions();
    let AllVersions {
        dir, code, out, err, ..
    } = run;
    assert_eq!(*code, 0, "{err}");
    let versions = oracle_file().versions;
    for v in &versions {
        let f = run.file("pass-rate", v.major, "json");
        assert!(f.exists(), "no report for BC {}; stdout:\n{out}", v.major);
    }
    assert!(
        !dir.join("pass-rate.json").exists(),
        "all-versions writes only per-version files"
    );
    // The comparison is over what real BC passed (from the oracle files) and what the runtime passed of it (from the
    // JUnit files this run wrote). `drift` has its own tests; this checks what the CLI feeds it.
    let oracle: Vec<_> = main_passed_by_bc(&versions)
        .into_iter()
        .map(|(v, s)| {
            (
                v,
                s.into_iter().filter(|c| run.selected.contains(&c.codeunit)).collect(),
            )
        })
        .collect();
    let passing: Vec<_> = versions
        .iter()
        .map(|v| {
            let xml = std::fs::read_to_string(run.file("runtime-junit", v.major, "xml")).unwrap();
            let ids = al_test_cli::oracle::parse_junit(&xml)
                .unwrap()
                .into_iter()
                .filter(|c| !c.bc_failed)
                .map(|c| c.id)
                .collect();
            (v.major.to_string(), ids)
        })
        .collect();
    let passing = drift::restrict(&passing, &drift::common(&oracle));
    assert!(out.contains("Version comparison"), "{out}");
    // The tables may be empty here; `the_version_comparison_names_the_cases_that_differ` has one of each kind.
    for (what, sets) in [("oracle", &oracle), ("runtime", &passing)] {
        assert!(out.contains(&drift::table(what, sets)), "{what}: {out}");
    }
}

/// A root of this test's own, so that a difference of each kind exists whatever the corpus pin and the runtime do:
/// real BC 27 fails `FailsOnRealBc27`, and the runtime fails `OnlyFrom29` on BC 27 (the corpus symbol of its guard).
#[test]
fn the_version_comparison_names_the_cases_that_differ() {
    let dir = tempfile::tempdir().unwrap();
    let put = |file: &str, text: &str| {
        let path = dir.path().join(file);
        std::fs::create_dir_all(path.parent().unwrap()).unwrap();
        std::fs::write(path, text).unwrap();
    };
    let mut toml =
        "corpus_repo = \"corpus\"\ncorpus_app = \"corpus/tests/al-language\"\ncorpus_commit = \"COMMIT\"\n".to_string();
    for (major, runtime, bc, fails) in [
        (27, "16.1", "27.5", "<failure message='no'/>"),
        (29, "18.0", "29.1", ""),
    ] {
        toml.push_str(&format!(
            "[[version]]\nmajor = {major}\napp_runtime = \"{runtime}\"\nbc_version = \"{bc}\"\n\
             junit = \"{major}.xml\"\nbaseline = \"{major}.txt\"\n"
        ));
        put(
            &format!("oracle/{major}.xml"),
            &format!(
                "<testsuites><testsuite name='Codeunit 50100'>\
                 <testcase classname='Codeunit 50100' name='Same'/>\
                 <testcase classname='Codeunit 50100' name='OnlyFrom29'/>\
                 <testcase classname='Codeunit 50100' name='FailsOnRealBc27'>{fails}</testcase>\
                 </testsuite></testsuites>"
            ),
        );
    }
    put(
        "corpus/tests/al-language/app.json",
        r#"{"id": "0a1b2c3d-0000-4000-8000-000000000001", "name": "Drift", "publisher": "Fixture", "version": "1.0.0.0",
            "platform": "27.0.0.0", "idRanges": [{"from": 50100, "to": 50100}], "runtime": "16.1"}"#,
    );
    put(
        "corpus/tests/al-language/Drift.al",
        "codeunit 50100 Drift\n{\n    Subtype = Test;\n\n    [Test]\n    procedure Same()\n    begin\n    end;\n\n\
         \x20   [Test]\n    procedure OnlyFrom29()\n    begin\n#if not BC29PLUS\n        Error('older');\n#endif\n    end;\n\n\
         \x20   [Test]\n    procedure FailsOnRealBc27()\n    begin\n    end;\n}\n",
    );
    // The CLI reads the corpus commit from git.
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
    put("oracle/oracle.toml", &toml.replace("COMMIT", commit.trim()));
    let out = Command::new(env!("CARGO_BIN_EXE_al-test-cli"))
        .arg("--root")
        .arg(dir.path())
        .args(["--all-versions", "--no-deps", "--no-ratchet"])
        .output()
        .unwrap();
    let (out, err) = (
        String::from_utf8_lossy(&out.stdout),
        String::from_utf8_lossy(&out.stderr),
    );
    let header = "case(s) differ between versions (BC majors that have the case)";
    for table in [
        format!("oracle: 1 {header}\n  50100 FailsOnRealBc27: 29\n"),
        format!("runtime: 1 {header}\n  50100 OnlyFrom29: 29\n"),
    ] {
        assert!(out.contains(&table), "{table}in {out}\n{err}");
    }
}

#[test]
fn all_versions_cannot_be_combined_with_one_version() {
    require_corpus();
    let (code, _, err) = cli(&["--all-versions", "--bc-version", "28"]);
    assert_eq!(code, 2, "{err}");
}

#[test]
fn require_dotnet_turns_an_unusable_dotnet_into_a_setup_error() {
    require_corpus();
    // ADR-014 section 11: CI passes --require-dotnet so that "no .NET" is never mistaken for a pass.
    let (code, _, err) = cli(&[
        "--require-dotnet",
        "--dotnet-sidecar",
        NO_SIDECAR,
        "--codeunit",
        SMALL_CU,
    ]);
    assert_eq!(code, 2, "{err}");
    assert!(err.contains("--require-dotnet") && err.contains("DotNet"), "{err}");
    // Without the flag the same machine still runs the corpus.
    let run = small_run();
    assert_eq!(run.code, 0, "{}", run.err);
}

// The other test apps (oracle/oracle.toml `[[version.suite]]`) are reported apart: their cases stay out of `overall`.
// Under the isolation probe's runners real BC fails cases on purpose, and the runtime must fail them all. How many of
// the other cases pass is what each suite's not-passing list holds, checked by the CI corpus jobs.
#[test]
fn the_other_test_apps_are_reported_apart_from_the_main_one() {
    let run = all_versions();
    let mut isolation = Vec::new();
    for v in oracle_file().versions {
        let r = run.json(v.major);
        let suites = r["suites"].as_array().unwrap();
        for s in &v.suites {
            let got = suites.iter().find(|x| x["name"] == s.name.as_str());
            // The isolation probe's suites (xunit) are compared whole: real BC fails cases there on purpose, and only
            // this test checks that the runtime fails each of them under its runner (the corpus jobs leave out every
            // case BC failed, `not_passing::expected_cases`). So a missing report fails.
            let whole = s.format == OracleFormat::Xunit;
            let cases = if whole {
                suite_cases(s)
            } else {
                run.selected_of(suite_cases(s))
            };
            // A pass without a selected case does not run, so its suites are not listed.
            if cases.is_empty() {
                assert!(got.is_none(), "BC {}: suite {} has no selected case", v.major, s.name);
                continue;
            }
            let got = got.unwrap_or_else(|| panic!("BC {}: no suite {}", v.major, s.name));
            let failed = cases.iter().filter(|c| c.bc_failed).count();
            let what = format!("BC {} {}", v.major, s.name);
            assert_eq!(got["counts"]["total"], cases.len() - failed, "{what}");
            assert_eq!(got["bc_failed"], failed, "{what}");
            assert_eq!(got["bc_failed_reproduced"], failed, "{what}");
            if whole {
                assert!(failed > 0, "{what}");
                let list = std::fs::read_to_string(root().join(&s.baseline)).unwrap();
                let listed = al_test_cli::not_passing::parse(&list).unwrap();
                let pass = cases.iter().filter(|c| !c.bc_failed && !listed.contains(&c.id)).count();
                assert_eq!(got["counts"]["pass"], pass, "{what}");
                isolation.push((v.major, s.name.clone()));
            }
        }
    }
    let both = ["isolation-function", "isolation-codeunit"].map(|n| (28, n.to_string()));
    assert_eq!(isolation, both);
}

// BC 27 and 29 have no isolation oracle (the probe only ran in the BC 28.4 nightly). The install-session suite
// (`own_environment`), the testlibraries suite (`extra_apps`), the TryWrites suite (server settings), the login-session
// and the implied-app suites (`extra_dirs`) each run in a pass of their own, and their reports join the version's.
#[test]
fn a_version_without_an_isolation_oracle_lists_the_onprem_and_own_pass_suites_only() {
    let run = all_versions();
    let r = run.json(27);
    let names: Vec<_> = r["suites"]
        .as_array()
        .unwrap()
        .iter()
        .map(|s| s["name"].as_str().unwrap())
        .collect();
    let configured: Vec<String> = version(27)
        .suites
        .into_iter()
        .filter(|s| !run.selected_of(suite_cases(s)).is_empty())
        .map(|s| s.name)
        .collect();
    assert_eq!(names, configured);
    assert!(!names.iter().any(|n| n.starts_with("isolation")), "{names:?}");
}

// `--baseline FILE` is the main app's list alone. The extra apps keep their own files in
// `oracle.toml`, which may need the dependency apps.
#[test]
fn an_explicit_baseline_does_not_ratchet_the_extra_apps() {
    // Not a regression: onprem's own list assumes the dependency apps. Codeunit 61200 is the OnPrem app's: its cases
    // are not run (platform table 'Object Metadata' has no provider).
    let (code, _, err) = onprem_27_run();
    assert_eq!(*code, 0, "{err}");
}

#[test]
fn a_suite_baseline_ratchets_that_extra_app_and_no_ratchet_ignores_it() {
    require_corpus();
    let dir = tempfile::tempdir().unwrap();
    let base = dir.path().join("not-passing.txt");
    std::fs::write(&base, "").unwrap();
    // An empty list for the OnPrem app, whose 61200 cases are not run (platform table 'Object Metadata' has no provider).
    let suite = dir.path().join("onprem.txt");
    std::fs::write(&suite, "").unwrap();
    let args = |extra: &[&str]| {
        let mut a = vec![
            "--bc-version",
            "27",
            "--baseline",
            base.to_str().unwrap(),
            "--codeunit",
            ONPREM_CU,
        ];
        a.extend_from_slice(&["--suite-baseline"]);
        let named = format!("onprem={}", suite.display());
        let mut v: Vec<String> = a.iter().map(|s| s.to_string()).collect();
        v.push(named);
        v.extend(extra.iter().map(|s| s.to_string()));
        v
    };
    let run = |a: Vec<String>| cli(&a.iter().map(String::as_str).collect::<Vec<_>>());
    let (code, _, err) = run(args(&[]));
    assert_eq!(code, 1, "{err}");
    assert!(err.contains("BC 27.5 onprem") && err.contains("regression(s)"), "{err}");
    // --no-ratchet reports only, for every app.
    let mut a = args(&["--no-ratchet"]);
    a.retain(|x| x != base.to_str().unwrap() && x != "--baseline");
    let (code, _, err) = run(a);
    assert_eq!(code, 0, "{err}");
    let (_, _, err) = cli(&["--bc-version", "27", "--suite-baseline", "nope=x"]);
    assert!(err.contains("no suite named `nope`"), "{err}");
}

/// The JUnit files of a run (the main app's and the extra suites'), with the per-test times
/// removed: everything else (outcome, reason, flagged assumptions) must be the same between two
/// runs of one build on one corpus.
#[cfg(unix)] // its only user, the thread-and-HOME test below, is unix only
fn outcomes_of(dir: &Path, stem: &str) -> Vec<(String, String)> {
    let mut out = Vec::new();
    for e in std::fs::read_dir(dir).unwrap() {
        let p = e.unwrap().path();
        let name = p.file_name().unwrap().to_string_lossy().into_owned();
        if !(name.starts_with(stem) && name.ends_with(".xml")) {
            continue;
        }
        let xml = std::fs::read_to_string(&p).unwrap();
        let mut kept = String::with_capacity(xml.len());
        let mut rest = xml.as_str();
        // Drops ` time="..."` and ` timestamp="..."` attributes.
        while let Some(i) = rest.find([' ']) {
            kept.push_str(&rest[..i]);
            rest = &rest[i..];
            let attr = [" time=\"", " timestamp=\""].into_iter().find(|a| rest.starts_with(a));
            match attr {
                Some(a) => {
                    let end = rest[a.len()..].find('"').unwrap();
                    rest = &rest[a.len() + end + 1..];
                }
                None => {
                    kept.push(' ');
                    rest = &rest[1..];
                }
            }
        }
        kept.push_str(rest);
        out.push((name.replacen(stem, "", 1), kept));
    }
    out.sort();
    out
}

/// One build on one corpus gives every case one outcome, whatever the thread counts and whatever
/// HOME holds. Two causes of different results were seen on 2026-10-20: 99100
/// `AL_JsonTextWriter_SimpleObject` (OnPrem DotNet) passed only where `~/.bcartifacts.cache`
/// held a BC service tier with Newtonsoft.Json, and was refused everywhere else (CI). The second
/// run swaps both: one worker thread instead of four, and a HOME with that folder (the machine's
/// own when it has one) instead of an empty one. BC 27, because the OnPrem DotNet cases and the
/// local service tiers of BC 27 are where the HOME difference showed.
#[test]
#[cfg(unix)]
fn outcomes_do_not_depend_on_threads_or_home() {
    require_corpus();
    let work = tempfile::tempdir().unwrap();
    let empty_home = work.path().join("home-empty");
    let artifacts_home = work.path().join("home-artifacts");
    std::fs::create_dir_all(&empty_home).unwrap();
    std::fs::create_dir_all(&artifacts_home).unwrap();
    let real = std::env::var_os("HOME").map(|h| PathBuf::from(h).join(".bcartifacts.cache"));
    match real.filter(|r| r.join("sandbox").is_dir()) {
        Some(r) => std::os::unix::fs::symlink(r, artifacts_home.join(".bcartifacts.cache")).unwrap(),
        // A machine without local artifacts (CI): a service-tier folder of the shape the local
        // artifacts have, so that a run which looks there finds one.
        None => std::fs::create_dir_all(artifacts_home.join(
            ".bcartifacts.cache/sandbox/27.5.0.0/platform/ServiceTier/PFiles64/Microsoft Dynamics NAV/270/Service",
        ))
        .unwrap(),
    }
    let run = |home: &Path, threads: &str, stem: &str| {
        let junit = work.path().join(format!("{stem}.xml"));
        let out = Command::new(env!("CARGO_BIN_EXE_al-test-cli"))
            .arg("--root")
            .arg(root())
            .args(["--no-ratchet", "--bc-version", "27", "--junit"])
            .arg(&junit)
            .env("HOME", home)
            .env_remove("XDG_CACHE_HOME")
            .env("AL_TEST_THREADS", threads)
            .env("AL_LOWER_THREADS", threads)
            .env("AL_CHECK_THREADS", threads)
            .output()
            .unwrap();
        assert_eq!(out.status.code(), Some(0), "{}", String::from_utf8_lossy(&out.stderr));
        outcomes_of(work.path(), stem)
    };
    let a = run(&empty_home, "4", "run-a");
    let b = run(&artifacts_home, "1", "run-b");
    assert_eq!(
        a.len(),
        1 + version(27).suites.len(),
        "the main app, the two OnPrem suites, and the install-session, testlibraries, TryWrites, login-session and implied-app suites: {:?}",
        a.iter().map(|f| &f.0).collect::<Vec<_>>()
    );
    assert_eq!(
        a.iter().map(|f| &f.0).collect::<Vec<_>>(),
        b.iter().map(|f| &f.0).collect::<Vec<_>>()
    );
    for ((file, xa), (_, xb)) in a.iter().zip(&b) {
        if xa != xb {
            // The first differing test case, else the first differing line (a suite's counts).
            let pairs = || xa.lines().zip(xb.lines()).filter(|(l, r)| l != r);
            let first = pairs()
                .find(|(l, _)| l.contains("<testcase"))
                .or_else(|| pairs().next());
            panic!(
                "run{file}: the two runs differ, first at\n  4 threads, empty HOME:   {:?}\n  1 thread, artifacts HOME: {:?}",
                first.map(|f| f.0),
                first.map(|f| f.1)
            );
        }
    }
}

/// A corpus run whose measured server line (`metrics/measured-server.txt`, al-runner issue 12168) says 'FIN'
/// answers it on the sandbox environment, so `ApplicationIdentifier() = 'NAV'` (System Application's `IsOnPrem`)
/// is No there (corpus-pr2655:"PV Environment Testability"). `--environment onprem` stays 'NAV'.
#[test]
fn a_corpus_run_answers_what_the_measured_server_line_names() {
    let root = fake_root(|fixture| {
        std::fs::write(
            fixture.join("tests/app/Fixture.al"),
            r#"codeunit 60900 "Harness Fixture"
{
    Subtype = Test;

    [Test]
    procedure Passes()
    begin
        if Session.ApplicationIdentifier() <> 'FIN' then
            Error('got %1', Session.ApplicationIdentifier());
    end;

    [Test]
    procedure FailsOnPurpose()
    begin
        if Session.ApplicationIdentifier() <> 'NAV' then
            Error('IsOnPrem is No');
    end;
}
"#,
        )
        .unwrap();
    });
    std::fs::create_dir(root.path().join("metrics")).unwrap();
    std::fs::write(
        root.path().join("metrics/measured-server.txt"),
        format!("{} FIN\n", "0".repeat(40)),
    )
    .unwrap();
    let (code, r, err) = run_fixture(root.path(), "60900 FailsOnPurpose\n", &[]);
    assert_eq!(code, 0, "{err}");
    assert_eq!(r["overall"]["pass"], 1, "{}", r["overall"]);
    assert_eq!(
        r["measured_server"], "measured server value FIN, al-runner answers NAV (issue 12168)",
        "the report names the split"
    );
    // On-prem: 'NAV' whatever the line says, so the two outcomes swap.
    let (code, _, err) = run_fixture(root.path(), "60900 Passes\n", &["--environment", "onprem"]);
    assert_eq!(code, 0, "{err}");
}
