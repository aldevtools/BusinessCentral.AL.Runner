//! Two handlers of one kind bound to one test (al-runner issue 9712; corpus pull request 1710, open:
//! tests/al-language-isolation-probe/src/RpP9TwoHandlers.al, measured on a local BC 29.0; only the Windows nightly runs that
//! app). The first handler listed takes every call of its kind, and a test that ends without an error fails with
//! "The following UI handlers were not executed: <names>" (assumption `shadowed-ui-handler`). The cells and the neighbors are
//! read from the neighbor app. Delete this file when the pin is in the corpus.

use al_builtins::assumptions::Assumption::{self, ShadowedUiHandler};
use al_test_cli::report::Outcome;

/// The cells of the probe, as the neighbor app holds them.
const CELLS: &str = include_str!("../../../../tests/neighbors/two-handlers-one-kind/src/Cells.al");

/// The shapes next to the cells.
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/two-handlers-one-kind/src/Neighbors.al");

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

/// Each cell ends as BC 29.0 read it: the first handler listed took the calls (else the test fails with its own error), and
/// the test fails with the "not executed" text, the names in list order and joined by a comma alone, flagged.
#[test]
fn issue_9712_probe_cells() {
    let o = run(CELLS, "THK Cells", al_testrun::isolation::TestIsolation::Codeunit);
    for (test, names) in [
        ("OneMessage_H1First", "MsgH2"),
        ("OneMessage_H2First", "MsgH1"),
        ("TwoMessages_H1First", "MsgH2"),
        ("TwoMessages_H2First", "MsgH1"),
        ("NeitherCalled", "MsgH1,MsgH2"),
        ("Confirm_YesFirst", "CfmNo"),
        ("Confirm_NoFirst", "CfmYes"),
    ] {
        let (_, outcome, marks) = of(&o, test);
        assert_eq!(*outcome, Outcome::Fail(format!("{NOT_EXECUTED}{names}")), "{test}");
        assert!(marks.contains(&ShadowedUiHandler), "{test}: {marks:?}");
    }
    let (_, outcome, marks) = of(&o, "OneHandler_Control");
    assert_eq!(*outcome, Outcome::Pass);
    assert!(!marks.contains(&ShadowedUiHandler), "{marks:?}");
}

/// The shapes the probe does not measure keep main's refusal; handlers of two kinds keep main's answer, unflagged.
#[test]
fn issue_9712_neighbors_keep_main() {
    let o = run(
        &format!("{CELLS}\n{NEIGHBORS}"),
        "THK Neighbors",
        al_testrun::isolation::TestIsolation::Codeunit,
    );
    let refused = |test: &str, why: &str| match &of(&o, test).1 {
        Outcome::NotRun(r) => assert!(r.contains(why), "{test}: {r}"),
        other => panic!("{test}: {other:?}"),
    };
    let both = "are both";
    refused("ThreeMessageHandlers", "MsgH1 and MsgH2 are both Message handlers");
    refused("TwoStrMenuHandlers", "MenuA and MenuB are both StrMenu handlers");
    refused("TwoModalPageHandlersOfOnePage", both);
    refused("PairAndAConfirmHandler", both);
    refused("PairWithASpace", both);
    refused("PairInOtherCasing", both);
    refused("OneNamePartOfTheOther", "Msg and Msg2 are both Message handlers");
    refused("PairTakingPlainText", "PlainA and PlainB are both Message handlers");
    let caller = "raised other than from the test method or a local procedure of the test codeunit it calls";
    refused("MessageFromAnotherCodeunit", caller);
    refused("MessageTwoCallsDown", caller);
    refused("MessageFromAGlobalProcedure", caller);
    refused("MessageFromATryFunction", caller);
    let end = "a test that binds two handlers of one kind and ends with an error";
    refused("PairThenOwnError", end);
    refused("PairUnderAutoRollback", end);
    let o = run(
        NEIGHBORS,
        "THK Two Kinds",
        al_testrun::isolation::TestIsolation::Codeunit,
    );
    let (_, outcome, marks) = of(&o, "TwoKindsNeitherCalled");
    assert_eq!(*outcome, Outcome::Fail(format!("{NOT_EXECUTED}MsgH1, CfmYes")));
    assert!(!marks.contains(&ShadowedUiHandler), "{marks:?}");
}

/// Under TestIsolation = Function the probe's local reading does not apply (the nightly measures it): main's refusal.
#[test]
fn issue_9712_function_isolation_is_refused() {
    let o = run(CELLS, "THK Cells", al_testrun::isolation::TestIsolation::Function);
    match &of(&o, "OneMessage_H1First").1 {
        Outcome::NotRun(r) => assert!(r.contains("under another TestIsolation"), "{r}"),
        other => panic!("{other:?}"),
    }
    assert_eq!(of(&o, "OneHandler_Control").1, Outcome::Pass);
}

/// In a session without a client (`--no-client`) the pair is not measured: refused before the test starts.
#[test]
fn issue_9712_no_client_session_is_refused() {
    let rt = al_testrun::runtime::CorpusRuntime::run_suites_with(
        vec![al_sema::workspace::AppSource {
            id: "main".into(),
            name: "main".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), CELLS.into())],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[al_testrun::runtime::SuiteRun::everything()],
        &al_testrun::runtime::RunOptions {
            no_client: true,
            ..Default::default()
        },
    );
    let result = rt
        .results()
        .iter()
        .find(|t| t.test == "NeitherCalled")
        .expect("a result");
    match &result.outcome {
        Outcome::NotRun(r) => assert!(r.contains("in a session without a client (--no-client)"), "{r}"),
        other => panic!("{other:?}"),
    }
}
