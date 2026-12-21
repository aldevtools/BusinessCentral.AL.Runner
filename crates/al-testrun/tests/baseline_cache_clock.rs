//! The install baseline on disk and the run clock. The rows of a baseline carry the time the run that made them began.
//! A later run that reads the file must start its own clock at that instant, as if it had begun then and run the
//! install code: a run that does not sees rows stamped with a time that its own clock never showed, which an uncached
//! run cannot show.
//!
//! The test session logs in after the install rows and its clock starts no earlier than that login (assumption
//! `install-row-created-at`), a few milliseconds after the stamp. The upper bound (10 ms) fails when the
//! reader starts its clock elsewhere; the time of day is fixed (`host::run_clock_start`), so a reader that ignores the kept
//! start differs only when it runs on another day.
//!
//! The stamp is kept as text (`Format(.., 0, 9)`, to the millisecond): a DateTime column rounds to 1/300 s
//! (corpus:"LT P130 Date Filters"/BT_DateTimeAndTime_MillisecondsAfterWrite), so a DateTime column holds the clock's instant only when it lies on that grid,
//! which the run clock's start (12:34:56.789, ADR-045 amendment 2026-11-15) does not.
//!
//! The run that writes the file is another process (this test starts itself with `BASELINE_CLOCK_CHILD` set): the reader
//! shares nothing with it but the file.

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::compile_cache::CompileCache;
use al_testrun::runtime::{CorpusRuntime, Manifest, RunOptions, SuiteRun};
use std::path::Path;

const SOURCE_BASE: &str = r#"
table 50100 Setting { fields { field(1; Code; Code[20]) { } field(2; Stamp; Text[50]) { } } keys { key(PK; Code) { } } }
codeunit 50101 Installer
{
    Subtype = Install;
    trigger OnInstallAppPerCompany() var S: Record Setting; begin S.Code := 'SEEDED'; S.Stamp := Format(CurrentDateTime, 0, 9); S.Insert(); end;
}
"#;

const SOURCE_MAIN: &str = r#"
codeunit 60101 ClockTests
{
    Subtype = Test;
    [Test] procedure RunClockStartsAtTheRowStamp() var S: Record Setting; Stamped: DateTime; begin S.Get('SEEDED'); Evaluate(Stamped, S.Stamp, 9); if (CurrentDateTime < Stamped) or (CurrentDateTime - Stamped > 10) then Error('row stamped %1, clock says %2', S.Stamp, Format(CurrentDateTime, 0, 9)); end;
}
"#;

fn app(id: &str, deps: &[&str], src: &str) -> AppSource {
    AppSource {
        id: id.into(),
        name: id.into(),
        dependencies: deps.iter().map(|d| d.to_string()).collect(),
        files: vec![(format!("{id}.al"), src.to_string())],
    }
}

fn run(cache: &Path) -> Outcome {
    let manifest = |p: &str| Manifest {
        implied_dependencies: Vec::new(),
        propagate_dependencies: None,
        listed_dependencies: None,
        publisher: p.into(),
        version: "1.0.0.0".into(),
        resources: vec![],
        include_source: false,
        target: String::new(),
        logo: None,
        description: None,
        layout_files: Vec::new(),
        id_ranges: Vec::new(),
        translations: false,
        package_data: false,
        package_data_files: Vec::new(),
        web_services: Default::default(),
        translation_files: Vec::new(),
        translation_source: None,
        runtime: None,
        app_json_keys: Vec::new(),
        platform_internals_visible_to: Vec::new(),
        symbols: vec![],
    };
    let rt = CorpusRuntime::try_run_suites_with(
        vec![app("main", &["base"], SOURCE_MAIN), app("base", &[], SOURCE_BASE)],
        vec![al_sema::AppKind::Workspace, al_sema::AppKind::Dependency],
        &[manifest("Me"), manifest("Microsoft")],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &RunOptions {
            compile_cache: Some(CompileCache {
                dir: cache.to_path_buf(),
                require: false,
                rebuild: false,
                country: String::new(),
            }),
            ..Default::default()
        },
    )
    .expect("the run starts");
    rt.results()
        .iter()
        .find(|r| r.test == "RunClockStartsAtTheRowStamp")
        .map(|r| r.outcome.clone())
        .expect("the test ran")
}

#[test]
fn a_run_that_reads_the_kept_baseline_starts_its_clock_where_that_run_began() {
    if let Some(dir) = std::env::var_os("BASELINE_CLOCK_CHILD") {
        assert_eq!(run(Path::new(&dir)), Outcome::Pass, "the run that writes the file");
        return;
    }
    let dir = tempfile::tempdir().unwrap();
    let status = std::process::Command::new(std::env::current_exe().unwrap())
        .args([
            "--exact",
            "a_run_that_reads_the_kept_baseline_starts_its_clock_where_that_run_began",
        ])
        .env("BASELINE_CLOCK_CHILD", dir.path())
        .status()
        .unwrap();
    assert!(status.success(), "the first process");
    let kept = std::fs::read_dir(dir.path())
        .unwrap()
        .filter_map(|e| e.ok())
        .filter(|e| {
            e.path()
                .extension()
                .is_some_and(|x| x == al_testrun::baseline_cache::EXTENSION)
        })
        .count();
    assert_eq!(kept, 1, "the first process kept its baseline");
    // This process began later. Its run reads the file; the rows say when the first process began.
    assert_eq!(run(dir.path()), Outcome::Pass);
}
