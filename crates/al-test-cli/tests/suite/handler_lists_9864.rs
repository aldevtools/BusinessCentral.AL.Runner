//! Handler lists (al-runner issues 9864, 9712, 10705; corpus pull request 2124, open:
//! tests/al-language-isolation-probe/src/RpP9HandlerLists.al; assumption `shadowed-ui-handler`). The shapes themselves are the
//! neighbor app `tests/neighbors/9864-handler-lists`; this file holds what the app cannot: another isolation, other majors, a
//! session without a client. Delete it when the pin is in the corpus.

use al_builtins::assumptions::Assumption::{self, ShadowedUiHandler};
use al_test_cli::report::Outcome;

const APP: &str = include_str!("../../../../tests/neighbors/9864-handler-lists/src/Lists.al");
const HELPER: &str = include_str!("../../../../tests/neighbors/9864-handler-lists/src/Helper.al");
const MAIN_KEPT: &str = include_str!("../../../../tests/neighbors/9864-handler-lists/src/MainKept.al");

const NOT_EXECUTED: &str = "The following UI handlers were not executed: ";

fn run(
    src: &str,
    codeunit: &str,
    isolation: al_testrun::isolation::TestIsolation,
) -> Vec<(String, Outcome, Vec<Assumption>)> {
    let l = al_testkit::compile_apps(vec![al_testkit::app(src)]);
    let engine = al_vm::Engine::new(l.program.clone(), al_testkit::blocked(&l));
    let oi = l
        .program
        .objects
        .iter()
        .position(|o| o.name == codeunit)
        .expect("the codeunit");
    let mut hits = Vec::new();
    let outcomes = al_testrun::runtime::run_codeunit_full(
        &engine,
        &l,
        oi,
        None,
        isolation,
        None,
        &mut Vec::new(),
        &mut Vec::new(),
        &mut hits,
        None,
        al_testrun::host::RunClock::begin(),
    );
    outcomes
        .into_iter()
        .map(|(n, o)| {
            let marks = hits
                .iter()
                .find(|(h, _)| *h == n)
                .map(|(_, m)| m.clone())
                .unwrap_or_default();
            (n, o, marks)
        })
        .collect()
}

fn of<'a>(o: &'a [(String, Outcome, Vec<Assumption>)], test: &str) -> &'a (String, Outcome, Vec<Assumption>) {
    o.iter()
        .find(|(n, ..)| n == test)
        .unwrap_or_else(|| panic!("no outcome for {test}: {o:?}"))
}

fn run_listed(isolation: al_testrun::isolation::TestIsolation) -> Vec<(String, Outcome, Vec<Assumption>)> {
    run(&format!("{APP}\n{HELPER}\n{MAIN_KEPT}"), "NHL Lists", isolation)
}

/// Each reading is the probe's: the text, the names in list order joined by a comma, a comma after an unused name that a name
/// follows; flagged. A pass of main stays a clean pass.
#[test]
fn listed_texts_and_marks() {
    let o = run_listed(al_testrun::isolation::TestIsolation::Codeunit);
    for (test, text) in [
        ("L2_OneMessageFromTestMethod", "MsgH2"),
        ("L2_MessageFromOtherCodeunit", "MsgH2"),
        ("L3_NoMessage", "MsgH1,MsgH2,MsgH3"),
        ("L3_TwoMessages", "MsgH2,MsgH3"),
        ("L3_ListOrder_312", "MsgH1,MsgH2"),
        ("C2_ThreeConfirms", "CfmNo"),
        ("MC_OnlyConfirm_TrailingComma", "MsgH1,"),
        ("MCM_NoneRaised", "MsgH2,CfmYes,MsgH1"),
        ("MCM_Order_12C", "MsgH2,"),
        ("MC_FilterPageWithoutHandler", "MsgH1,CfmYes"),
        ("L2_CaughtErrorThenCleanEnd", "MsgH2"),
        ("L2_AutoRollback", "MsgH2"),
    ] {
        let (_, outcome, marks) = of(&o, test);
        assert_eq!(*outcome, Outcome::Fail(format!("{NOT_EXECUTED}{text}")), "{test}");
        assert!(marks.contains(&ShadowedUiHandler), "{test}: {marks:?}");
    }
    for (test, text) in [
        ("L2_OwnErrorAfterOneMessage", "boom"),
        ("L2_ErrorInFirstHandler", "handler boom"),
    ] {
        assert_eq!(of(&o, test).1, Outcome::Fail(text.into()), "{test}");
    }
    let kept = run(
        &format!("{APP}\n{HELPER}\n{MAIN_KEPT}"),
        "NHL Main Kept",
        al_testrun::isolation::TestIsolation::Codeunit,
    );
    let (_, outcome, marks) = of(&kept, "MC_BothRaised_Passes");
    assert_eq!(*outcome, Outcome::Pass);
    assert!(!marks.contains(&ShadowedUiHandler), "{marks:?}");
}

/// The shapes the probe does not measure keep main's refusal.
#[test]
fn unmeasured_lists_are_refused() {
    let o = run_listed(al_testrun::isolation::TestIsolation::Codeunit);
    for (test, why) in [
        ("L3_AutoRollback_Refused", "are both Message handlers"),
        ("CCM_Refused", "are both Confirm handlers"),
        ("Four_Messages_Refused", "are both Message handlers"),
        ("L2_WithSpace_Refused", "are both Message handlers"),
        ("L2_OtherCasing_Refused", "are both Message handlers"),
        ("L2_NameInsideAnother_Refused", "are both Message handlers"),
        ("L2_PlainTextParameter_Refused", "are both Message handlers"),
        ("L2_StrMenu_Refused", "are both StrMenu handlers"),
    ] {
        match &of(&o, test).1 {
            Outcome::NotRun(r) => assert!(r.contains(why), "{test}: {r}"),
            other => panic!("{test}: {other:?}"),
        }
    }
}

/// Under TestIsolation = Function (the probe runner 61331) every measured list is served, a Confirm list too.
#[test]
fn function_isolation_serves_the_measured_lists() {
    let o = run_listed(al_testrun::isolation::TestIsolation::Function);
    assert_eq!(
        of(&o, "L3_TwoMessages").1,
        Outcome::Fail(format!("{NOT_EXECUTED}MsgH2,MsgH3"))
    );
    assert_eq!(
        of(&o, "C2_ThreeConfirms").1,
        Outcome::Fail(format!("{NOT_EXECUTED}CfmNo"))
    );
}

/// The cells as a suite on BC `bc` (None: no target), with or without a client.
fn suite(bc: Option<&str>, no_client: bool) -> al_testrun::runtime::CorpusRuntime {
    let target = bc.map(|v| al_version::Target::for_bc(al_version::BcVersion::parse(v).unwrap()));
    al_testrun::runtime::CorpusRuntime::run_suites_with(
        vec![al_sema::workspace::AppSource {
            id: "main".into(),
            name: "main".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), format!("{APP}\n{HELPER}\n{MAIN_KEPT}"))],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        target.as_ref(),
        Default::default(),
        &[al_testrun::runtime::SuiteRun::everything()],
        &al_testrun::runtime::RunOptions {
            no_client,
            ..Default::default()
        },
    )
}

fn outcome_in<'a>(rt: &'a al_testrun::runtime::CorpusRuntime, test: &str) -> &'a Outcome {
    &rt.results().iter().find(|t| t.test == test).expect("a result").outcome
}

/// The cells read alike on a local BC 27.5, 28.5 and 29.0 (corpus PR 2124): each major serves them alike.
#[test]
fn every_major_is_served() {
    for bc in ["27.5", "28.5", "29.0"] {
        let rt = suite(Some(bc), false);
        assert_eq!(
            *outcome_in(&rt, "L3_TwoMessages"),
            Outcome::Fail(format!("{NOT_EXECUTED}MsgH2,MsgH3")),
            "{bc}"
        );
    }
}

/// Without a client (`--no-client`) a list of two handlers of one kind is refused before the test starts; a list of one handler
/// per kind keeps main's way.
#[test]
fn no_client_session() {
    let rt = suite(Some("29.0"), true);
    match outcome_in(&rt, "L3_TwoMessages") {
        Outcome::NotRun(r) => assert!(r.contains("in a session without a client (--no-client)"), "{r}"),
        other => panic!("{other:?}"),
    }
    assert_eq!(*outcome_in(&rt, "MC_BothRaised_Passes"), Outcome::Pass);
}
