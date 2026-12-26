//! The publish list of the main pass against the apps of the suites of other passes.

use super::*;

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
    assert_eq!(names(publish_dirs(d.path(), &cfg, main_pass).unwrap()), ["support"]);
}

// The corpus jobs list their own extra apps after the shared ones in `app_dirs` (corpus `.github/workflows/ci.yml`, jobs
// `test-login-upgrade-tags` and `test-login-session`), and apps with no dependency path between them install in that
// order (`RunOptions::published_in_order`).
#[test]
fn the_extra_apps_of_a_suite_are_published_after_the_shared_apps() {
    let d = tempfile::tempdir().unwrap();
    let tests = d.path().join("corpus/tests");
    for (dir, id, deps) in [
        ("main", "m", r#"{"id":"s","name":"s","publisher":"X","version":"1"}"#),
        ("support", "s", ""),
        ("al-language-internals-fixture", "i", ""),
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
    let dirs = publish_dirs(d.path(), &cfg, &cfg.versions[0].suites).unwrap();
    assert_eq!(dirs.len(), 3);
    assert_eq!(dirs.last().unwrap().file_name().unwrap(), "extra");
}
