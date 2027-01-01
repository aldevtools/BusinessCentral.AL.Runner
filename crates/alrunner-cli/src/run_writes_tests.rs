//! The workspace layer of the compile cache (al-runner issue 8143, ADR-022 amendment 2026-11-15): a process that makes
//! several runs (one side after the other of an impact or `--affected-from` run, the lanes of a recipe) writes the
//! workspace layer entry of each run when that run ends, so the compiled objects a queued write holds do not live on
//! into the next run.

const NAME: &str = "run_writes_tests::a_collected_run_writes_its_entry_before_it_returns";
/// Set in the process that [`a_collected_run_writes_its_entry_before_it_returns`] starts for its run.
const ALONE: &str = "ALRUNNER_TEST_RUN_WRITES_ALONE";

/// A run of `test_collect` over a small app leaves no write queued, and its entry is in the cache folder. The queue is
/// the process's, and other tests defer writes into it and drain it, so the run has a process of its own (al-runner
/// issue 12875).
#[test]
fn a_collected_run_writes_its_entry_before_it_returns() {
    if std::env::var_os(ALONE).is_some() {
        return collected_run();
    }
    let out = std::process::Command::new(std::env::current_exe().unwrap())
        .args([NAME, "--exact", "--test-threads=1"])
        .env(ALONE, "1")
        .output()
        .unwrap();
    let text = String::from_utf8_lossy(&out.stdout);
    assert!(
        out.status.success() && text.contains("1 passed"),
        "{text}{}",
        String::from_utf8_lossy(&out.stderr)
    );
}

fn collected_run() {
    let d = tempfile::tempdir().unwrap();
    let app = d.path().join("app");
    std::fs::create_dir_all(app.join("src")).unwrap();
    std::fs::write(
        app.join("app.json"),
        r#"{"id":"77777777-0000-0000-0000-000000000001","name":"Writes","publisher":"T","version":"1.0.0.0","dependencies":[]}"#,
    )
    .unwrap();
    std::fs::write(
        app.join("src/t.al"),
        "codeunit 50700 \"W Tests\" { Subtype = Test; [Test] procedure P() begin end; }\n",
    )
    .unwrap();
    let cache = d.path().join("cache");
    let line = format!(
        "test {} --no-download --no-test-data --cache-dir {}",
        app.display(),
        cache.display()
    );
    let a = match crate::args::parse(line.split_whitespace().map(String::from)).unwrap() {
        crate::args::Command::Test(a) => a,
        other => panic!("{other:?}"),
    };
    let mut into = crate::run::Collected::default();
    crate::run::test_collect(&a, &mut into).unwrap();
    assert_eq!(
        al_testrun::workspace_cache::pending_writes(),
        0,
        "a write is still queued"
    );
    let entries = al_testrun::compile_cache::list_workspace(&cache.join("compile"));
    assert_eq!(entries.len(), 1, "{entries:?}");
}
