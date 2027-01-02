//! A pass that grows the compile of an earlier pass (ADR-063) installs its apps in the order of its own list, as the
//! same pass compiled from source does (ADR-082 decision 2: the order of the run's list; corpus `.github/workflows/ci.yml`
//! `app_dirs` publishes the apps one after the other in that order). The kept compile's apps come first in the grown
//! program, so the program order is not the list order (al-runner issue 11002: `tools/fresh_vs_grown.sh` found a pass
//! whose install baseline differed).

mod install_order_apps;

use al_sema::workspace::AppSource;
use al_testrun::runtime::{CorpusRuntime, KeptCompile, RunOptions, SuiteRun};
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

fn case(test: &str) -> CaseId {
    CaseId {
        codeunit: 64001,
        name: test.into(),
    }
}

/// The main pass, which keeps its compile; `shared` are the apps a later pass also has.
fn keep(main_pass: Vec<AppSource>, shared: &[usize], opts: &RunOptions) -> (CorpusRuntime, KeptCompile) {
    let kinds = kinds_of(main_pass.len());
    let (rt, kept) = CorpusRuntime::try_run_suites_growable(
        main_pass,
        kinds,
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        opts,
        shared,
    )
    .expect("the main pass runs");
    (rt, kept.expect("the main pass keeps its compile"))
}

/// The outcome of `test` in the later pass, which grows the compile of a main pass that has A and B but not C.
fn grown_outcome(test: &str) -> Outcome {
    grown_outcome_of(
        vec![
            app(A_ID, &[], A),
            app(B_ID, &[A_ID], B),
            app(MAIN_ID, &[A_ID, B_ID], MAIN),
        ],
        &[0, 1],
        later_pass(),
        &RunOptions::default(),
        test,
    )
}

fn grown_outcome_of(
    main_pass: Vec<AppSource>,
    shared: &[usize],
    later: Vec<AppSource>,
    opts: &RunOptions,
    test: &str,
) -> Outcome {
    // A keeping pass has no compile cache (it would not keep its compile): only the grown pass takes `opts`.
    let (_, kept) = keep(main_pass, shared, &RunOptions::default());
    let kinds = kinds_of(later.len());
    let (rt, _) = CorpusRuntime::try_run_suites_grown(
        kept,
        false,
        later,
        kinds,
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        opts,
    )
    .expect("the later pass runs");
    rt.first_outcome(&case(test))
}

/// The same pass compiled from source.
fn fresh_outcome(later: Vec<AppSource>, opts: &RunOptions, test: &str) -> Outcome {
    let kinds = kinds_of(later.len());
    let rt = CorpusRuntime::try_run_suites_with(
        later,
        kinds,
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        opts,
    )
    .expect("the pass runs");
    rt.first_outcome(&case(test))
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
    assert_eq!(
        rt.first_outcome(&case("UnrelatedAppListedEarlierIsInstalled")),
        Outcome::Pass
    );
}

/// With the compile cache the program order is the cache's (dependency apps by app name), and so is the list: app C is
/// named before app B here, so C installs first in the pass compiled from source, and the grown pass does the same.
#[test]
fn with_the_compile_cache_the_list_is_the_caches_order() {
    let dir = tempfile::tempdir().expect("a cache folder");
    let opts = RunOptions {
        compile_cache: Some(al_testrun::compile_cache::CompileCache {
            dir: dir.path().to_path_buf(),
            require: false,
            rebuild: false,
            country: String::new(),
        }),
        ..Default::default()
    };
    let mut later = later_pass();
    later[1].name = "app 0 C".into();
    let main_pass = vec![
        app(A_ID, &[], A),
        app(B_ID, &[A_ID], B),
        app(MAIN_ID, &[A_ID, B_ID], MAIN),
    ];
    let test = "UnrelatedAppListedEarlierIsInstalled";
    assert_eq!(fresh_outcome(later.clone(), &opts, test), Outcome::Pass);
    assert_eq!(grown_outcome_of(main_pass, &[0, 1], later, &opts, test), Outcome::Pass);
}

const SEQ_A_ID: &str = "55555555-5555-5555-5555-555555555555";
const SEQ_B_ID: &str = "66666666-6666-6666-6666-666666666666";
const SEQ_C_ID: &str = "77777777-7777-7777-7777-777777777777";

/// An event and the order its subscribers ran in.
const SEQ_A: &str = r#"
table 65000 Seq { DataPerCompany = false; fields { field(1; K; Code[20]) { } field(2; N; Integer) { } } keys { key(PK; K) { } } }
codeunit 65001 SeqEvents
{
    procedure Note(Who: Code[20])
    var
        S: Record Seq;
    begin
        S.K := Who;
        S.N := S.Count() + 1;
        S.Insert();
    end;

    procedure Raise()
    begin
        OnRaised();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRaised()
    begin
    end;
}
"#;

fn seq_subscriber(who: &str, id: u32) -> String {
    format!(
        r#"
codeunit {id} {who}Subs
{{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::SeqEvents, 'OnRaised', '', false, false)]
    local procedure OnRaised()
    var
        E: Codeunit SeqEvents;
    begin
        E.Note('{who}');
    end;
}}
"#
    )
}

const SEQ_MAIN: &str = r#"
codeunit 64001 T
{
    Subtype = Test;

    [Test]
    procedure BSubscriberRunsBeforeC()
    var
        E: Codeunit SeqEvents;
        B: Record Seq;
        C: Record Seq;
    begin
        E.Raise();
        B.Get('B');
        C.Get('C');
        if B.N > C.N then
            Error('B ran after C: %1 %2', B.N, C.N);
    end;
}
"#;

fn seq_app(id: &str, deps: &[&str], src: &str) -> AppSource {
    let mut a = app(id, deps, src);
    a.name = format!("app seq {}", if id == SEQ_C_ID { "0" } else { &id[..1] });
    a
}

fn seq_apps(with_c: bool) -> Vec<AppSource> {
    let a = seq_app(SEQ_A_ID, &[], SEQ_A);
    let b = seq_app(SEQ_B_ID, &[SEQ_A_ID], &seq_subscriber("B", 67000));
    let c = seq_app(SEQ_C_ID, &[SEQ_A_ID], &seq_subscriber("C", 66000));
    let main = seq_app(MAIN_ID, &[SEQ_A_ID, SEQ_B_ID, SEQ_C_ID], SEQ_MAIN);
    if with_c {
        vec![a, c, b, main]
    } else {
        vec![a, b, seq_app(MAIN_ID, &[SEQ_A_ID, SEQ_B_ID], SEQ_MAIN)]
    }
}

/// Subscribers of one event in apps with no dependency between them run in the order of the apps' ids (`dispatch.rs`
/// `app_order`), whatever the order of the apps in the program or the list: the same answer in a pass compiled from source
/// (C listed before B) and in a grown pass, where B, the kept app, comes first in the program (al-runner issue 11002).
#[test]
fn subscribers_of_unrelated_apps_run_in_the_same_order_in_a_grown_pass() {
    let test = "BSubscriberRunsBeforeC";
    assert_eq!(fresh_outcome(seq_apps(true), &Default::default(), test), Outcome::Pass);
    // The main pass has no C: its own test fails there, only its compile is kept.
    assert_eq!(
        grown_outcome_of(seq_apps(false), &[0, 1], seq_apps(true), &Default::default(), test),
        Outcome::Pass
    );
}

/// A keeping pass whose shared apps are not a prefix of its list (A and B are shared, C is the pass's own and listed
/// between them): the kept compile has A, B, C, and C still installs before B, as in the list.
#[test]
fn a_keeping_pass_whose_shared_apps_are_not_a_prefix_follows_its_list() {
    let (rt, _) = keep(later_pass(), &[0, 2], &Default::default());
    assert_eq!(
        rt.first_outcome(&case("UnrelatedAppListedEarlierIsInstalled")),
        Outcome::Pass
    );
}
