//! A pass that grows the compile of an earlier pass (ADR-063) installs its apps in the order of its own list, as the
//! same pass compiled from source does (ADR-082 decision 2: the order of the run's list; corpus `.github/workflows/ci.yml`
//! `app_dirs` publishes the apps one after the other in that order). The kept compile's apps come first in the grown
//! program, so the program order is not the list order (al-runner issue 11002: `tools/fresh_vs_grown.sh` found a pass
//! whose install baseline differed).

mod install_order_apps;

use al_sema::workspace::AppSource;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};
use al_testrun::{CaseId, Outcome};
use install_order_apps::*;

/// The list of the later pass: C is listed before B, as in `install_order.rs`.
fn later_pass() -> Vec<AppSource> {
    vec![
        app(A_ID, &[], A),
        app(C_ID, &[A_ID], C),
        app(B_ID, &[A_ID], B),
        app(MAIN_ID, &[A_ID, B_ID, C_ID], MAIN),
    ]
}

/// A corpus pass: every app but the last is a dependency app, the last holds the tests.
fn kinds_of(n: usize) -> Vec<al_sema::AppKind> {
    let mut kinds = vec![al_sema::AppKind::Dependency; n];
    kinds[n - 1] = al_sema::AppKind::Workspace;
    kinds
}

/// The outcome of `test` in the later pass, which grows the compile of a main pass that has A and B but not C.
fn grown_outcome(test: &str) -> Outcome {
    let opts = RunOptions::default();
    let main_pass = vec![
        app(A_ID, &[], A),
        app(B_ID, &[A_ID], B),
        app(MAIN_ID, &[A_ID, B_ID], MAIN),
    ];
    let kinds = kinds_of(main_pass.len());
    let (_, kept) = CorpusRuntime::try_run_suites_growable(
        main_pass,
        kinds,
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &opts,
        &[0, 1],
    )
    .expect("the main pass runs");
    let kept = kept.expect("the main pass keeps its compile");
    let apps = later_pass();
    let kinds = kinds_of(apps.len());
    let (rt, _) = CorpusRuntime::try_run_suites_grown(
        kept,
        false,
        apps,
        kinds,
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &opts,
    )
    .expect("the later pass runs");
    rt.first_outcome(&CaseId {
        codeunit: 64001,
        name: test.into(),
    })
}

/// C is listed before B in the later pass, so C is installed while B installs, though B is in the kept compile and C is not.
#[test]
fn an_app_listed_before_a_kept_app_installs_before_it() {
    assert_eq!(grown_outcome("UnrelatedAppListedEarlierIsInstalled"), Outcome::Pass);
}

#[test]
fn the_same_list_compiled_from_source_gives_the_same_answer() {
    let apps = later_pass();
    let kinds = kinds_of(apps.len());
    let rt = CorpusRuntime::run_for_apps(apps, kinds, &[], &Default::default(), None, Default::default());
    let case = CaseId {
        codeunit: 64001,
        name: "UnrelatedAppListedEarlierIsInstalled".into(),
    };
    assert_eq!(rt.first_outcome(&case), Outcome::Pass);
}
