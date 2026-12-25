//! A scratch run (`al-runner serve`'s `execute`): the `OnRun` trigger of one codeunit per app runs, and the
//! text of its `Message` calls comes back with the result.

use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};

fn app(id: &str, files: &[(&str, &str)]) -> AppSource {
    AppSource {
        id: id.into(),
        name: id.into(),
        dependencies: vec![],
        files: files.iter().map(|(p, t)| (p.to_string(), t.to_string())).collect(),
    }
}

fn execute(apps: Vec<AppSource>) -> CorpusRuntime {
    let kinds = vec![al_sema::AppKind::Workspace; apps.len()];
    let suites: Vec<SuiteRun> = (0..apps.len())
        .map(|a| SuiteRun {
            name: format!("app{a}"),
            apps: Some(vec![a]),
            runner: None,
            driver: None,
        })
        .collect();
    CorpusRuntime::try_run_suites_with(
        apps,
        kinds,
        &[],
        &Default::default(),
        None,
        Default::default(),
        &suites,
        &RunOptions {
            execute: true,
            ..Default::default()
        },
    )
    .unwrap()
}

#[test]
fn the_on_run_trigger_runs_and_its_messages_come_back() {
    let rt = execute(vec![app(
        "a",
        &[(
            "a.al",
            "codeunit 50100 Scratch { trigger OnRun() begin Message('hi'); Message('%1 and %2', 1, 'two'); end; }",
        )],
    )]);
    let r = rt.results();
    assert_eq!(r.len(), 1, "{r:?}");
    assert_eq!((r[0].codeunit, r[0].test.as_str()), (50100, "OnRun"));
    assert_eq!(r[0].outcome, Outcome::Pass, "{:?}", r[0].outcome);
    assert_eq!(r[0].messages, vec!["hi".to_string(), "1 and two".to_string()]);
}

#[test]
fn an_error_in_on_run_is_a_failure_with_its_text() {
    let rt = execute(vec![app(
        "a",
        &[(
            "a.al",
            "codeunit 50100 Scratch { trigger OnRun() begin Message('before'); Error('boom %1', 7); end; }",
        )],
    )]);
    let r = rt.results();
    assert_eq!(r[0].outcome, Outcome::Fail("boom 7".into()), "{:?}", r[0].outcome);
    assert_eq!(r[0].messages, vec!["before".to_string()]);
}

#[test]
fn the_codeunit_with_the_lowest_id_that_is_not_a_test_is_the_one_that_runs() {
    let rt = execute(vec![app(
        "a",
        &[(
            "a.al",
            "codeunit 50001 FirstButATest { Subtype = Test; trigger OnRun() begin Message('test'); end; [Test] procedure T() begin end; }
codeunit 50003 NoOnRun { procedure P() begin end; }
codeunit 50009 Later { trigger OnRun() begin Message('later'); end; }
codeunit 50005 Earlier { trigger OnRun() begin Message('earlier'); end; }",
        )],
    )]);
    let r = rt.results();
    assert_eq!(r.len(), 1, "{r:?}");
    assert_eq!(
        (r[0].codeunit, r[0].messages.clone()),
        (50005, vec!["earlier".to_string()])
    );
}

#[test]
fn a_test_codeunit_runs_when_nothing_else_has_an_on_run() {
    let rt = execute(vec![app(
        "a",
        &[(
            "a.al",
            "codeunit 50001 OnlyATest { Subtype = Test; trigger OnRun() begin Message('test'); end; [Test] procedure T() begin end; }",
        )],
    )]);
    let r = rt.results();
    assert_eq!(r.len(), 1, "{r:?}");
    assert_eq!(r[0].codeunit, 50001);
}

#[test]
fn every_app_gives_a_result_and_an_app_without_on_run_gives_none() {
    let rt = execute(vec![
        app(
            "a",
            &[("a.al", "codeunit 50100 A { trigger OnRun() begin Message('a'); end; }")],
        ),
        app("b", &[("b.al", "codeunit 50200 B { procedure P() begin end; }")]),
        app(
            "c",
            &[("c.al", "codeunit 50300 C { trigger OnRun() begin Message('c'); end; }")],
        ),
    ]);
    let ids: Vec<u32> = rt.results().iter().map(|r| r.codeunit).collect();
    assert_eq!(ids, vec![50100, 50300]);
}

#[test]
fn a_message_in_a_test_run_outside_a_test_method_is_a_refused_step() {
    // The same call from a normal run (not a scratch run) keeps its refusal: nothing pins what BC does.
    let apps = vec![app(
        "a",
        &[(
            "a.al",
            "codeunit 50100 T { Subtype = Test; trigger OnRun() begin Message('x'); end; [Test] procedure P() begin end; }",
        )],
    )];
    let kinds = vec![al_sema::AppKind::Workspace];
    let rt = CorpusRuntime::try_run_suites_with(
        apps,
        kinds,
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &RunOptions::default(),
    )
    .unwrap();
    // ADR-083 decision 2: the refused OnRun no longer refuses its tests; P runs and its pass is flagged.
    let r = rt.results();
    assert!(matches!(&r[0].outcome, Outcome::Pass), "{:?}", r[0].outcome);
    assert!(
        r[0].assumptions
            .contains(&al_builtins::assumptions::Assumption::RanAfterRefusedStep),
        "{:?}",
        r[0].assumptions
    );
}

/// Al-runner issue 10210: a warm compile is reused only by a request with the runs it was made with. Serve compiles a
/// statement list once with no runs (`settle_wrapper`) and then runs it with the inline app's run; that run compiles
/// again and its `OnRun` runs. A request with the same runs as the kept compile reuses it.
#[test]
fn a_kept_compile_is_reused_only_for_the_runs_it_was_made_with() {
    use al_testrun::runtime::{FileChange, Warm, WarmUse};
    let text = "codeunit 50100 Scratch { trigger OnRun() begin Message('hi'); end; }";
    let opts = RunOptions {
        execute: true,
        ..Default::default()
    };
    let inline_app = SuiteRun {
        name: "inline".into(),
        apps: Some(vec![0]),
        runner: None,
        driver: None,
    };
    let mut warm = Warm::new();
    let mut run = |suites: &[SuiteRun]| {
        let files = [FileChange {
            app: 0,
            path: "a.al",
            text,
        }];
        let build = || {
            let apps = vec![app("a", &[("a.al", text)])];
            (apps, vec![al_sema::AppKind::Workspace], Vec::new())
        };
        let (rt, used) = (warm.run(
            "k",
            &files,
            build,
            &Default::default(),
            None,
            Default::default(),
            suites,
            &opts,
        ))
        .unwrap();
        let ran: Vec<(u32, Vec<String>)> = rt.results().iter().map(|r| (r.codeunit, r.messages.clone())).collect();
        (used, ran)
    };
    assert_eq!(run(&[]), (WarmUse::Compiled, vec![]));
    assert_eq!(run(&[]), (WarmUse::Reused, vec![]));
    let ran = vec![(50100, vec!["hi".to_string()])];
    assert_eq!(run(std::slice::from_ref(&inline_app)), (WarmUse::Compiled, ran.clone()));
    assert_eq!(run(std::slice::from_ref(&inline_app)), (WarmUse::Reused, ran));
    // Back to no runs: compiled again, and the kept compile's `OnRun` does not run.
    assert_eq!(run(&[]), (WarmUse::Compiled, vec![]));
}
