//! The corpus step of ci.yml runs as one job per BC version (the matrix `corpus-run`), and the release tests as
//! several jobs. Three things must hold for that split: the comparison scripts of the nightly set work on the files of
//! one version, the step time guard compares a leg with the same leg of main, and the required check names still
//! report (`corpus` and `release-tests` are jobs that wait for the legs and fail when one of them did).

use std::path::{Path, PathBuf};
use std::process::Command;

use super::ci_bc_artifacts::{job, read};

fn root() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR"))
        .join("../..")
        .canonicalize()
        .unwrap()
}

const JUNIT: &str = r#"<testsuite name="x" tests="1"><testcase classname="c" name="t"/></testsuite>"#;

/// A folder with the files of one version only, as a leg of the matrix has them: the normal run and the partner run.
fn leg_dir(version: &str, partner: &str) -> PathBuf {
    let dir = std::env::temp_dir().join(format!("ci-leg-{}-{version}-{partner}", std::process::id()));
    let _ = std::fs::remove_dir_all(&dir);
    std::fs::create_dir_all(&dir).unwrap();
    for name in [
        format!("runtime-junit-{version}.xml"),
        format!("{partner}-junit-{version}.xml"),
    ] {
        std::fs::write(dir.join(name), JUNIT).unwrap();
    }
    dir
}

#[test]
fn the_nightly_comparisons_can_compare_one_version() {
    for (script, partner) in [
        ("demand_vs_eager.sh", "eager"),
        ("fresh_vs_grown.sh", "fresh"),
        ("cache_vs_uncached.sh", "cached"),
        ("baseline_rule_check.sh", "ruled"),
    ] {
        let dir = leg_dir("28", partner);
        // The install baseline lines of fresh_vs_grown.sh come from the logs of the runs.
        std::fs::write(dir.join("normal.log"), "").unwrap();
        std::fs::write(dir.join(format!("{partner}-28.log")), "").unwrap();
        let run = |versions: Option<&str>| {
            let mut c = Command::new("bash");
            c.arg(root().join("tools").join(script)).arg("compare").arg(&dir);
            if let Some(v) = versions {
                c.env("VERSIONS", v);
            }
            c.output().unwrap()
        };
        let all = run(None);
        let text = |o: &std::process::Output| {
            format!(
                "{}{}",
                String::from_utf8_lossy(&o.stdout),
                String::from_utf8_lossy(&o.stderr)
            )
        };
        // Without VERSIONS the script wants the files of every version: the missing ones fail it.
        assert!(
            !all.status.success(),
            "{script} passed with files of one version:\n{}",
            text(&all)
        );
        let one = run(Some("28"));
        assert!(
            text(&one).contains("compared 1 pairs") || script == "fresh_vs_grown.sh",
            "{script} with VERSIONS=28:\n{}",
            text(&one)
        );
        // The baseline lines are not part of this test's files: fresh_vs_grown.sh may still report them.
        if script != "fresh_vs_grown.sh" {
            assert!(one.status.success(), "{script} with VERSIONS=28:\n{}", text(&one));
        }
        let _ = std::fs::remove_dir_all(&dir);
    }
}

/// `gh api` as the guard calls it: main's pushes, the corpus commit of each, and the jobs of each run. Two legs have
/// different times, so a guard that reads the wrong leg gives the wrong verdict.
const FAKE_GH: &str = r#"#!/usr/bin/env python3
import json, sys
path = sys.argv[2]
if "/workflows/ci.yml/runs" in path:
    print(json.dumps({"workflow_runs": [{"id": i, "head_sha": "s%d" % i} for i in range(1, 7)]}))
elif "/contents/corpus" in path:
    print(json.dumps({"sha": "pin"}))
else:
    steps = lambda n, secs: [{"name": "Corpus", "conclusion": "success",
                             "started_at": "2026-12-19T10:00:00Z", "completed_at": "2026-12-19T10:%02d:%02dZ" % (secs // 60, secs % 60)}]
    print(json.dumps({"jobs": [
        {"name": "corpus run BC 27", "steps": steps(1, 600)},
        {"name": "corpus run BC 28", "steps": steps(1, 60)},
    ]}))
"#;

fn guard_leg(seconds: &str, job_name: &str) -> (i32, String) {
    let dir = std::env::temp_dir().join(format!("ci-leg-gh-{}-{seconds}-{}", std::process::id(), job_name.len()));
    std::fs::create_dir_all(&dir).unwrap();
    let gh = dir.join("gh");
    std::fs::write(&gh, FAKE_GH).unwrap();
    use std::os::unix::fs::PermissionsExt;
    std::fs::set_permissions(&gh, std::fs::Permissions::from_mode(0o755)).unwrap();
    let path = format!("{}:{}", dir.display(), std::env::var("PATH").unwrap_or_default());
    let o = Command::new("python3")
        .arg("-I")
        .arg(root().join("tools/step_time_guard.py"))
        .args([seconds, "--step", "Corpus", "--corpus", "pin", "--job", job_name])
        .env("PATH", path)
        .env("GITHUB_REPOSITORY", "o/r")
        .env_remove("GITHUB_ACTIONS")
        .output()
        .expect("python3 runs");
    let _ = std::fs::remove_dir_all(&dir);
    (
        o.status.code().unwrap_or(-1),
        String::from_utf8_lossy(&o.stdout).into_owned(),
    )
}

#[test]
fn the_step_time_guard_compares_a_leg_with_the_same_leg_of_main() {
    // 120 s is 2 x the median of BC 28's leg (60 s) and a fifth of BC 27's (600 s).
    let (code, out) = guard_leg("120", "corpus run BC 28");
    assert_eq!(code, 1, "{out}");
    assert!(out.contains("median 60 s"), "{out}");
    let (code, out) = guard_leg("120", "corpus run BC 27");
    assert_eq!(code, 0, "{out}");
    assert!(out.contains("median 600 s"), "{out}");
}

/// The majors of the `[[version]]` tables of an oracle file, sorted.
fn oracle_majors(oracle: &str) -> Vec<u32> {
    let table: toml::Table = oracle.parse().expect("oracle.toml parses");
    let mut majors: Vec<u32> = table["version"]
        .as_array()
        .expect("[[version]] tables")
        .iter()
        .map(|v| v["major"].as_integer().expect("major") as u32)
        .collect();
    majors.sort();
    majors
}

/// The majors in `v: [..]` of a job's matrix, sorted.
fn matrix_majors(job_text: &str) -> Vec<u32> {
    let list = job_text
        .lines()
        .find_map(|l| l.trim().strip_prefix("v: ["))
        .and_then(|l| l.split(']').next())
        .expect("the matrix `v: [..]`");
    let mut majors: Vec<u32> = list.split(',').map(|n| n.trim().parse().expect("a major")).collect();
    majors.sort();
    majors
}

/// A new major in the oracle (here a temporary text, never the file) is not covered by the matrix.
#[test]
fn a_major_missing_from_the_matrix_is_found() {
    let oracle = read("oracle/oracle.toml");
    let extra = format!("{oracle}\n[[version]]\nmajor = 30\n");
    assert_ne!(
        matrix_majors(&job(&read(".github/workflows/ci.yml"), "corpus-run")),
        oracle_majors(&extra)
    );
}

/// A required check of the main ruleset is a job of this name. A matrix job reports `name (value)`, so the required
/// names `corpus` and `release-tests` are jobs that wait for the legs. Each runs under the same condition as its legs
/// (a skipped job reports success) and fails when a leg did not succeed.
#[test]
fn the_required_names_are_gates_that_fail_when_a_leg_fails() {
    let ci = read(".github/workflows/ci.yml");
    for (gate, legs) in [
        ("corpus", vec!["corpus-run", "cli-end-to-end"]),
        (
            "release-tests",
            vec!["release-tests-harness", "release-tests-threads-and-misc"],
        ),
    ] {
        let g = job(&ci, gate);
        let needs = g
            .lines()
            .find(|l| l.trim_start().starts_with("needs:"))
            .unwrap_or_default();
        let condition = |text: &str| {
            text.lines()
                .find(|l| l.trim_start().starts_with("if:"))
                .unwrap_or_else(|| panic!("no condition:\n{text}"))
                .trim()
                .to_string()
        };
        for leg in &legs {
            let l = job(&ci, leg);
            // The gate runs on a cancelled run too (`always()`), where its legs do not: a skipped gate would report
            // success for the required check.
            assert_eq!(
                condition(&l).replace("!cancelled()", "always()"),
                condition(&g),
                "`{leg}` and `{gate}` run under different conditions"
            );
            assert!(needs.contains(leg), "`{gate}` does not wait for `{leg}`: {needs}");
            assert!(
                g.contains(&format!("needs.{leg}.result")),
                "`{gate}` does not read the result of `{leg}`:\n{g}"
            );
        }
        assert!(g.contains("exit 1"), "{g}");
        assert!(!g.contains("actions/checkout"), "a gate builds nothing:\n{g}");
    }
    // The legs are exactly the majors of the oracle: a new major without a leg would get no corpus run.
    assert_eq!(
        matrix_majors(&job(&ci, "corpus-run")),
        oracle_majors(&read("oracle/oracle.toml"))
    );
    assert!(job(&ci, "corpus-run").contains("fail-fast: false"));
}

/// `dev_tooling` and `awaiting_registry` each need most of a runner's memory: side by side on one machine the job
/// lost its machine (2026-12-22). The job is a matrix with one machine per binary, and no job names both.
#[test]
fn the_two_end_to_end_binaries_never_share_a_machine() {
    let ci = read(".github/workflows/ci.yml");
    let cli = job(&ci, "cli-end-to-end");
    for line in [
        "fail-fast: false",
        "binary: [dev_tooling, awaiting_registry]",
        "name: CLI end-to-end tests (${{ matrix.binary }})",
    ] {
        assert!(cli.lines().any(|l| l.trim() == line), "missing `{line}`:\n{cli}");
    }
    // The only test binary the job runs is the one of its matrix entry.
    let runs: Vec<&str> = cli
        .split_whitespace()
        .filter(|w| w.starts_with("al-test-cli:"))
        .collect();
    assert_eq!(runs, ["al-test-cli:${{"], "{cli}");
    assert!(cli.contains("al-test-cli:${{ matrix.binary }}"), "{cli}");
    // No other step of any job starts one of the two by name.
    for name in ["al-test-cli:dev_tooling", "al-test-cli:awaiting_registry"] {
        assert!(!ci.contains(name), "`{name}` is run outside the matrix");
    }
}

/// A one-version run writes the names it is given; the comparison scripts read the names of an `--all-versions` run.
#[test]
fn a_leg_names_its_files_like_an_all_versions_run() {
    let dir = std::env::temp_dir().join(format!("ci-leg-names-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&dir);
    std::fs::create_dir_all(&dir).unwrap();
    for f in [
        "pass-rate.json",
        "pass-rate-extra apps: A, B.json",
        "runtime-junit.xml",
        "runtime-junit-onprem.xml",
    ] {
        std::fs::write(dir.join(f), "").unwrap();
    }
    // Through a shell, so that the patterns expand as they do in the workflow (the last one matches nothing).
    let o = Command::new("bash")
        .current_dir(&dir)
        .arg("-c")
        .arg(format!(
            "{} 29 pass-rate*.json runtime-junit*.xml no-such*.xml",
            root().join("tools/name_by_version.sh").display()
        ))
        .output()
        .unwrap();
    assert!(o.status.success(), "{}", String::from_utf8_lossy(&o.stderr));
    let mut names: Vec<String> = std::fs::read_dir(&dir)
        .unwrap()
        .map(|e| e.unwrap().file_name().to_string_lossy().into_owned())
        .collect();
    names.sort();
    assert_eq!(
        names,
        [
            "pass-rate-29.json",
            "pass-rate-extra apps: A, B-29.json",
            "runtime-junit-29.xml",
            "runtime-junit-onprem-29.xml"
        ]
    );
    let _ = std::fs::remove_dir_all(&dir);
}

/// `corpus_harness` runs in two jobs: one test alone (`--exact`) and every other test (`--skip`). Both lines name the
/// same test, and that test exists, so no test of the file falls between the two.
#[test]
fn the_harness_test_that_has_its_own_job_is_skipped_in_one_job_and_run_in_the_other() {
    let ci = read(".github/workflows/ci.yml");
    let harness = std::fs::read_to_string(root().join("crates/al-test-cli/tests/corpus_harness.rs")).unwrap();
    let skipped = job(&ci, "release-tests-harness");
    let alone = job(&ci, "release-tests-threads-and-misc");
    let name = skipped
        .split("corpus_harness:--skip ")
        .nth(1)
        .and_then(|t| t.split('"').next())
        .expect("the harness job skips a test");
    assert!(!name.contains(' '), "one test name: {name}");
    assert!(
        alone.contains(&format!("corpus_harness:{name} --exact")),
        "`{name}` is not run alone:\n{alone}"
    );
    assert!(
        harness.contains(&format!("fn {name}()")),
        "no test `{name}` in corpus_harness.rs"
    );
    // Every other binary of the old job is still in one of the two jobs.
    for spec in [
        "platform_tables",
        "must_not_compile",
        "al-deps:network:",
        "network_deps",
        "corpus_resolve_deps",
    ] {
        assert!(alone.contains(spec), "`{spec}` is in no release-tests job");
    }
}

/// A leg fetches the Microsoft apps of its own version only. A run without `--bc-version` takes the default version, BC 27,
/// so the step that has one runs on the BC 27 leg. (The coverage maps ran on the BC 29 leg and failed on every push to main.)
#[test]
fn a_run_for_the_default_version_is_on_the_leg_that_fetches_it() {
    let yml = read(".github/workflows/ci.yml");
    let legs = job(&yml, "corpus-run");
    let mut found = 0;
    for step in legs.split("\n      - ").skip(1) {
        let runs_default = step.lines().any(|l| {
            l.contains("release/al-test-cli ")
                && !l.trim_start().starts_with('#')
                && !["--bc-version", "--list-changes", "[@]}"].iter().any(|a| l.contains(a))
        });
        if runs_default {
            found += 1;
            assert!(step.contains("matrix.v == 27"), "not on the BC 27 leg:\n{step}");
        }
    }
    assert!(found > 0, "no step runs the default version: is the test still needed?");
}
