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
        names(publish_dirs(d.path(), &cfg, main_pass, &["corpus/tests/main"]).unwrap()),
        ["support"]
    );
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
    let dirs = publish_dirs(d.path(), &cfg, &cfg.versions[0].suites, &["corpus/tests/suite"]).unwrap();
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
        names(publish_dirs(d.path(), &cfg, &cfg.versions[0].suites, &["corpus/tests/suite"]).unwrap()),
        own_rule
    );
    // The job that tests the suite's app lists the apps and their order. An app it does not list is not installed there.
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
    let listed = publish_dirs(d.path(), &cfg, &cfg.versions[0].suites, &["corpus/tests/suite"]).unwrap();
    assert_eq!(
        names(listed),
        ["extra", "al-language-xapp-a", "al-language-internals-fixture"]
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
        (&suites[..0], &*cfg.main_apps()[0]),
        (&suites[login..=login], &*suites[login].app),
    ] {
        let dirs = publish_dirs(&root, &cfg, pass, &[tested]).unwrap();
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
            for tested in tested_apps(&cfg, &view, &pass) {
                let folder = tested.strip_prefix(&cfg.corpus_repo).unwrap().trim_start_matches('/');
                assert!(
                    job_order::app_dirs_of(&workflow, folder).is_some_and(|l| !l.is_empty()),
                    "BC {}: no job lists the apps of {folder}",
                    version.major
                );
            }
        }
    }
}

// The company-open order counts every installed app (the open corpus pull request 2935 measures it, "LT CO App Order Tests",
// AppWithoutSubscriberBringsItsDependencyForward): an app of another job, which the folder rule would find next to the main app, brings its dependencies forward too. The
// main pass publishes what the jobs of its main apps list, also an app that depends on Microsoft's apps only.
#[test]
fn a_pass_publishes_the_apps_of_its_jobs_and_no_other() {
    let d = tempfile::tempdir().unwrap();
    let tests = d.path().join("corpus/tests");
    for (dir, deps) in [
        ("main", r#"{"id":"support","name":"s","publisher":"X","version":"1"}"#),
        ("support", ""),
        (
            "other-job",
            r#"{"id":"support","name":"s","publisher":"X","version":"1"}"#,
        ),
        (
            "on-microsoft",
            r#"{"id":"ms","name":"ms","publisher":"Microsoft","version":"1"}"#,
        ),
        ("suite", ""),
        ("of-suite", ""),
    ] {
        std::fs::create_dir_all(tests.join(dir)).unwrap();
        let json = format!(r#"{{"id":"{dir}","name":"{dir}","publisher":"X","version":"1","dependencies":[{deps}]}}"#);
        std::fs::write(tests.join(dir).join("app.json"), json).unwrap();
    }
    let ci = d.path().join("corpus/.github/workflows");
    std::fs::create_dir_all(&ci).unwrap();
    let job = |tested: &str, dirs: &[&str]| {
        let dirs: String = dirs.iter().map(|d| format!("        tests/{d}\n")).collect();
        format!("  test-{tested}:\n    with:\n      app_dirs: |\n{dirs}      test_app_dirs: \"tests/{tested}\"\n")
    };
    let yml = format!(
        "jobs:\n{}{}{}",
        job("main", &["support", "on-microsoft"]),
        job("suite", &["support", "of-suite", "main"]),
        job("other", &["support", "other-job"])
    );
    std::fs::write(ci.join("ci.yml"), yml).unwrap();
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
name = "suite"
app = "corpus/tests/suite"
oracle = "o.xml"
baseline = "n.txt"
"#;
    let cfg = config::OracleFile::parse(oracle).unwrap();
    let (view, pass) = passes(&cfg.versions[0]).remove(0);
    let dirs = publish_dirs(d.path(), &cfg, &view.suites, &tested_apps(&cfg, &view, &pass)).unwrap();
    let names: Vec<_> = dirs.iter().map(|d| d.file_name().unwrap().to_string_lossy()).collect();
    assert_eq!(names, ["support", "on-microsoft"]);
}

// The main pass runs the main apps and the suites that need no environment of their own. It publishes what the main apps'
// jobs list and no app that only a suite's job lists: corpus CI does not install the onprem job's logo apps for a main
// test (`.github/workflows/ci.yml`, jobs `test` and `test-onprem`). Another pass publishes what its suites' jobs list.
#[test]
fn the_main_pass_publishes_the_apps_of_the_main_apps_jobs_only() {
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
name = "onprem"
app = "corpus/tests/onprem"
oracle = "o.xml"
baseline = "n.txt"
[[version.suite]]
name = "login-session"
app = "corpus/tests/login"
oracle = "o.xml"
baseline = "n.txt"
extra_dirs = ["corpus/tests/extra"]
"#;
    let cfg = config::OracleFile::parse(oracle).unwrap();
    let tested: Vec<Vec<String>> = al_test_cli::pass::passes(&cfg.versions[0])
        .iter()
        .map(|(view, pass)| {
            let apps = tested_apps(&cfg, view, pass);
            apps.into_iter().map(str::to_string).collect()
        })
        .collect();
    assert_eq!(tested, [vec!["corpus/tests/main"], vec!["corpus/tests/login"]]);
}

// A suite that shares the main pass has no publish list of its own there, so a corpus app only its job lists is not
// installed: the run stops and names it, instead of running the suite without it.
#[test]
fn a_suite_of_the_main_pass_that_needs_an_unlisted_app_stops_the_run() {
    let d = tempfile::tempdir().unwrap();
    let tests = d.path().join("corpus/tests");
    for (dir, deps) in [
        ("main", r#"{"id":"support","name":"s","publisher":"X","version":"1"}"#),
        ("support", ""),
        ("of-onprem", ""),
        (
            "onprem",
            r#"{"id":"main","name":"m","publisher":"X","version":"1"},{"id":"of-onprem","name":"o","publisher":"X","version":"1"}"#,
        ),
    ] {
        std::fs::create_dir_all(tests.join(dir)).unwrap();
        let json = format!(r#"{{"id":"{dir}","name":"{dir}","publisher":"X","version":"1","dependencies":[{deps}]}}"#);
        std::fs::write(tests.join(dir).join("app.json"), json).unwrap();
    }
    let ci = d.path().join("corpus/.github/workflows");
    std::fs::create_dir_all(&ci).unwrap();
    let write = |main_job: &str| {
        let yml = format!(
            "jobs:\n  test:\n    with:\n      app_dirs: |\n{main_job}      test_app_dirs: \"tests/main\"\n  \
             test-onprem:\n    with:\n      app_dirs: |\n        tests/support\n        tests/of-onprem\n        \
             tests/main\n      test_app_dirs: \"tests/onprem\"\n"
        );
        std::fs::write(ci.join("ci.yml"), yml).unwrap();
    };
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
name = "onprem"
app = "corpus/tests/onprem"
oracle = "o.xml"
baseline = "n.txt"
"#;
    let cfg = config::OracleFile::parse(oracle).unwrap();
    let (view, pass) = passes(&cfg.versions[0]).remove(0);
    write("        tests/support\n");
    let why = pass_app_dirs(d.path(), &cfg, &view, &pass).unwrap_err();
    assert!(why.contains("onprem") && why.contains("of-onprem"), "{why}");
    write("        tests/support\n        tests/of-onprem\n");
    pass_app_dirs(d.path(), &cfg, &view, &pass).unwrap();
}

// Today's suites of the main pass need nothing the main job does not list, in every version's pass.
#[test]
fn every_pass_of_the_pinned_corpus_holds_its_suites_dependencies() {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../..");
    let toml = std::fs::read_to_string(root.join("oracle/oracle.toml")).unwrap();
    let cfg = config::OracleFile::parse(&toml).unwrap();
    for version in &cfg.versions {
        for (view, pass) in passes(version) {
            pass_app_dirs(&root, &cfg, &view, &pass).unwrap();
        }
    }
}
