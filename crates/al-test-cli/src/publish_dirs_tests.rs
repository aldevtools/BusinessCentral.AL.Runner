//! The publish list of the main pass against the apps of the suites of other passes.

use super::*;
use std::path::{Path, PathBuf};

// The app of a suite of another pass is not published with the main app: corpus CI installs the try-writes app in the job
// "BC TryWrites" only (corpus tests/al-language-trywrite-allowed/TryWriteInstall.al header), so its install code
// (`LT TW Install`) must not run, refused, in the main pass and flag the tests that touch what it writes. Its
// dependencies are all published apps, which is what made `corpus_publish_dirs_without` take it with the neighbors.
#[test]
fn the_app_of_a_suite_of_another_pass_is_not_published_with_the_main_app() {
    let d = tempfile::tempdir().unwrap();
    let tests = d.path().join("corpus/tests");
    let app = |dir: &str, id: &str, deps: &[&str]| {
        let deps: Vec<String> = deps
            .iter()
            .map(|d| format!(r#"{{"id":"{d}","name":"{d}","publisher":"X","version":"1"}}"#))
            .collect();
        std::fs::create_dir_all(tests.join(dir)).unwrap();
        let json = format!(
            r#"{{"id":"{id}","name":"{id}","publisher":"X","version":"1","dependencies":[{}]}}"#,
            deps.join(",")
        );
        std::fs::write(tests.join(dir).join("app.json"), json).unwrap();
    };
    app("main", "m", &["s"]);
    app("support", "s", &[]);
    app("trywrite", "t", &["s"]);
    let oracle = r#"
corpus_repo = "corpus"
corpus_app = "corpus/tests/main"
corpus_commit = "x"
[[version]]
major = 29
app_runtime = "18.0"
bc_version = "29.0"
bc_build = "29.0.1.1"
workflow_run = 1
artifact_id = 1
junit = "j.xml"
baseline = "b.txt"
[[version.suite]]
name = "trywrite-allowed"
app = "corpus/tests/trywrite"
oracle = "o.xml"
baseline = "n.txt"
server_settings = ["DisableWriteInsideTryFunctions=false"]
"#;
    let cfg = config::OracleFile::parse(oracle).unwrap();
    let main_pass: &[config::SuiteEntry] = &[];
    let names = |dirs: Vec<PathBuf>| -> Vec<String> {
        dirs.iter()
            .map(|p| p.file_name().unwrap().to_string_lossy().into_owned())
            .collect()
    };
    assert_eq!(
        names(publish_dirs(d.path(), &cfg, main_pass, &cfg.main_apps()[0]).unwrap()),
        ["support"]
    );
    // What reads the corpus outside a run (golden files, coverage maps, budgets) takes the same apps: two suite apps
    // may declare the same object name, and a workspace with both of them, or with one and the main app, is an error.
    let main = MainApps::of(d.path(), &cfg);
    assert_eq!(names(main.compile_dirs().unwrap()), ["support", "main"]);
}

// The corpus jobs list their own extra apps after the shared ones in `app_dirs` (corpus `.github/workflows/ci.yml`, jobs
// `test-login-upgrade-tags` and `test-login-session`), and apps with no dependency path between them install in that
// order (ADR-082).
#[test]
fn the_extra_apps_of_a_suite_are_published_after_the_shared_apps() {
    let d = tempfile::tempdir().unwrap();
    let tests = d.path().join("corpus/tests");
    for (dir, id, deps) in [
        ("main", "m", r#"{"id":"s","name":"s","publisher":"X","version":"1"}"#),
        ("support", "s", ""),
        ("al-language-internals-fixture", "i", ""),
        ("al-language-xapp-a", "a", ""),
        ("extra", "e", ""),
        ("suite", "t", ""),
    ] {
        std::fs::create_dir_all(tests.join(dir)).unwrap();
        let json = format!(r#"{{"id":"{id}","name":"{id}","publisher":"X","version":"1","dependencies":[{deps}]}}"#);
        std::fs::write(tests.join(dir).join("app.json"), json).unwrap();
    }
    let oracle = r#"
corpus_repo = "corpus"
corpus_app = "corpus/tests/main"
corpus_commit = "x"
[[version]]
major = 29
app_runtime = "18.0"
bc_version = "29.0"
bc_build = "29.0.1.1"
workflow_run = 1
artifact_id = 1
junit = "j.xml"
baseline = "b.txt"
[[version.suite]]
name = "s"
app = "corpus/tests/suite"
oracle = "o.xml"
baseline = "n.txt"
extra_dirs = ["corpus/tests/extra"]
"#;
    let cfg = config::OracleFile::parse(oracle).unwrap();
    let dirs = publish_dirs(d.path(), &cfg, &cfg.versions[0].suites, "corpus/tests/suite").unwrap();
    let names = |dirs: Vec<PathBuf>| -> Vec<String> {
        dirs.iter()
            .map(|d| d.file_name().unwrap().to_string_lossy().into_owned())
            .collect()
    };
    // No workflow file, or no job that tests the suite's app: the runner's own order, the suite's apps last.
    let own_rule = [
        "support",
        "al-language-internals-fixture",
        "al-language-xapp-a",
        "extra",
    ];
    assert_eq!(names(dirs), own_rule);
    let ci = d.path().join("corpus/.github/workflows");
    std::fs::create_dir_all(&ci).unwrap();
    std::fs::write(
        ci.join("ci.yml"),
        "jobs:\n  matrix-job:\n      test_app_dirs: ${{ matrix.set.app }}\n",
    )
    .unwrap();
    assert_eq!(
        names(publish_dirs(d.path(), &cfg, &cfg.versions[0].suites, "corpus/tests/suite").unwrap()),
        own_rule
    );
    // The job that tests the suite's app lists the order. An app it does not list stands last.
    let yml = r#"jobs:
  test-other:
    with:
      app_dirs: |
        tests/support
      test_app_dirs: "tests/other"
  test-s:
    with:
      app_dirs: |
        tests/extra
        # a comment inside the list
        tests/al-language-xapp-a

        tests/al-language-internals-fixture
      test_app_dirs:        "tests/suite"
"#;
    std::fs::write(ci.join("ci.yml"), yml).unwrap();
    let listed = publish_dirs(d.path(), &cfg, &cfg.versions[0].suites, "corpus/tests/suite").unwrap();
    assert_eq!(
        names(listed),
        [
            "extra",
            "al-language-xapp-a",
            "al-language-internals-fixture",
            "support"
        ]
    );
}

// The corpus of the checkout: its jobs publish cross-app fixture D before B, and both have install code. A workflow
// format the reader does not understand any more would give the runner's own order (B before D) and fail here.
#[test]
fn the_pinned_corpus_jobs_publish_xapp_d_before_xapp_b() {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../..");
    let toml = std::fs::read_to_string(root.join("oracle/oracle.toml")).unwrap();
    let cfg = config::OracleFile::parse(&toml).unwrap();
    let suites = &cfg.versions.iter().find(|v| v.major == 29).unwrap().suites;
    let login = suites.iter().position(|s| s.name == "login-session").unwrap();
    for (pass, tested) in [
        (&suites[..0], &cfg.main_apps()[0]),
        (&suites[login..=login], &suites[login].app),
    ] {
        let dirs = publish_dirs(&root, &cfg, pass, tested).unwrap();
        let at = |n: &str| dirs.iter().position(|d| d.ends_with(n)).unwrap();
        assert!(at("al-language-xapp-d") < at("al-language-xapp-b"), "{dirs:?}");
    }
}

// A matrix job names its test app in a row, which may be the first key of a list item or quoted.
#[test]
fn a_matrix_row_names_the_job_of_an_app() {
    for row in [
        "app: tests/suite",
        "- app: tests/suite",
        "app: \"tests/suite\"",
        "- app: 'tests/suite'",
    ] {
        let yml = format!(
            "jobs:\n  test-matrix:\n    strategy:\n      matrix:\n        set:\n          {row}\n    with:\n      \
             app_dirs: |\n        tests/support\n      test_app_dirs: ${{{{ matrix.set.app }}}}\n"
        );
        assert_eq!(
            job_order::app_dirs_of(&yml, "tests/suite"),
            Some(vec!["tests/support"]),
            "{row}"
        );
    }
}

// Every pass of every version finds its job in the pinned corpus's `ci.yml`, so none falls back to the runner's own
// order. A pass of `alone` suites is not checked: it publishes their apps only and reads no job (`pass_app_dirs`).
#[test]
fn every_registered_pass_finds_its_job_in_the_pinned_corpus() {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../..");
    let toml = std::fs::read_to_string(root.join("oracle/oracle.toml")).unwrap();
    let cfg = config::OracleFile::parse(&toml).unwrap();
    let workflow = std::fs::read_to_string(root.join(&cfg.corpus_repo).join(".github/workflows/ci.yml")).unwrap();
    for version in &cfg.versions {
        for (view, pass) in passes(version) {
            if pass.alone {
                continue;
            }
            let tested = tested_app(&cfg, &view, &pass);
            let folder = tested.strip_prefix(&cfg.corpus_repo).unwrap().trim_start_matches('/');
            assert!(
                job_order::app_dirs_of(&workflow, folder).is_some_and(|l| !l.is_empty()),
                "BC {}: no job lists the apps of {folder}",
                version.major
            );
        }
    }
}
