//! Two handlers of one kind bound to one test (al-runner issue 9712; corpus pull request 1710, open:
//! tests/al-language-isolation-probe/src/RpP9TwoHandlers.al, measured on a local BC 29.0, and on 27.5, 28.5 and 29.0 in its
//! review; only the Windows nightly runs that app). The first handler listed takes every call of its kind, and a test that
//! ends without an error fails with "The following UI handlers were not executed: <names>" (assumption
//! `shadowed-ui-handler`; issue 9864 adds three handlers, two kinds and the test's own error). The cells and the neighbors are read from the neighbor app. Delete this file when the pin is in the corpus.

use al_builtins::assumptions::Assumption::{self, ShadowedUiHandler};
use al_test_cli::report::Outcome;

/// The cells of the probe, as the neighbor app holds them.
const CELLS: &str = include_str!("../../../../tests/neighbors/two-handlers-one-kind/src/Cells.al");

/// The shapes next to the cells.
const NEIGHBORS: &str = include_str!("../../../../tests/neighbors/two-handlers-one-kind/src/Neighbors.al");

/// The cells of the probe that issue 9864 serves, and the shapes next to them (one test codeunit per test).
const LISTS_CELLS: &str = include_str!("../../../../tests/neighbors/9864-handler-lists/src/Cells.al");
const LISTS_NEIGHBORS: &str = include_str!("../../../../tests/neighbors/9864-handler-lists/src/Neighbors.al");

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

/// Each cell ends as BC read it: the first handler listed took the calls (else the test fails with its own error), and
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
        ("NeitherCalled_H2First", "MsgH2,MsgH1"),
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

/// The shapes the probe does not measure keep main's refusal.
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
    refused("TwoStrMenuHandlers", "MenuA and MenuB are both StrMenu handlers");
    refused("TwoModalPageHandlersOfOnePage", both);
    refused("PairAndAConfirmHandler", both);
    refused("PairWithASpace", both);
    refused("PairInOtherCasing", both);
    refused("OneNamePartOfTheOther", "Msg and Msg2 are both Message handlers");
    refused("PairTakingPlainText", "PlainA and PlainB are both Message handlers");
    let caller = "raised other than from the caller the probe measures";
    refused("MessageFromAnotherCodeunit", caller);
    refused("MessageTwoCallsDown", caller);
    refused("MessageFromAGlobalProcedure", caller);
    refused("MessageFromATryFunction", caller);
    let crossed = run(
        NEIGHBORS,
        "THK Crossed Callers",
        al_testrun::isolation::TestIsolation::Codeunit,
    );
    for test in ["MessageFromTestMethod", "ConfirmFromLocalProcedure"] {
        match &of(&crossed, test).1 {
            Outcome::NotRun(r) => assert!(r.contains(caller), "{test}: {r}"),
            other => panic!("{test}: {other:?}"),
        }
    }
    refused(
        "PairUnderAutoRollback",
        "a test that binds several handlers of one kind and ends other than the probe measures",
    );
}

/// Under TestIsolation = Function the probe's local reading does not apply (the nightly measures it): main's refusal.
#[test]
fn issue_9712_function_isolation_is_refused() {
    let o = run(CELLS, "THK Cells", al_testrun::isolation::TestIsolation::Function);
    match &of(&o, "OneMessage_H1First").1 {
        Outcome::NotRun(r) => assert!(r.contains("another TestIsolation"), "{r}"),
        other => panic!("{other:?}"),
    }
    assert_eq!(of(&o, "OneHandler_Control").1, Outcome::Pass);
}

/// The cells as a suite on BC `bc` (None: no target), with or without a client.
fn suite(bc: Option<&str>, no_client: bool) -> al_testrun::runtime::CorpusRuntime {
    let target = bc.map(|v| al_version::Target::for_bc(al_version::BcVersion::parse(v).unwrap()));
    al_testrun::runtime::CorpusRuntime::run_suites_with(
        vec![al_sema::workspace::AppSource {
            id: "main".into(),
            name: "main".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), CELLS.into())],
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

/// The cells were read on a local BC 27.5, 28.5 and 29.0 (corpus PR 1710 and its review): each major serves them alike.
#[test]
fn issue_9712_every_major_is_served() {
    for bc in ["27.5", "28.5", "29.0"] {
        let rt = suite(Some(bc), false);
        assert_eq!(
            *outcome_in(&rt, "NeitherCalled"),
            Outcome::Fail(format!("{NOT_EXECUTED}MsgH1,MsgH2")),
            "{bc}"
        );
        assert_eq!(
            *outcome_in(&rt, "Confirm_YesFirst"),
            Outcome::Fail(format!("{NOT_EXECUTED}CfmNo")),
            "{bc}"
        );
        assert_eq!(*outcome_in(&rt, "OneHandler_Control"), Outcome::Pass, "{bc}");
    }
}

/// In a session without a client (`--no-client`) the pair is not measured: refused before the test starts.
#[test]
fn issue_9712_no_client_session_is_refused() {
    let rt = suite(None, true);
    match outcome_in(&rt, "NeitherCalled") {
        Outcome::NotRun(r) => assert!(r.contains("in a session without a client (--no-client)"), "{r}"),
        other => panic!("{other:?}"),
    }
}

/// Issue 9864: the cells of RpP9TwoHandlers.al for three handlers, two kinds and the test's own error end as BC read them, flagged.
#[test]
fn issue_9864_cells() {
    let o = run(LISTS_CELLS, "NHL Cells", al_testrun::isolation::TestIsolation::Codeunit);
    for (test, outcome) in [
        ("TwoConfirms_NoFirst", format!("{NOT_EXECUTED}CfmYes")),
        ("MixedKinds_NoneRaised", format!("{NOT_EXECUTED}MsgH1,CfmYes")),
        ("ThreeHandlers_OneMessage", format!("{NOT_EXECUTED}MsgH2,MsgH3")),
        ("MixedKinds_OneOfEach", format!("{NOT_EXECUTED}MsgH1")),
        ("MessageThenError", "boom".to_string()),
    ] {
        let (_, got, marks) = of(&o, test);
        assert_eq!(*got, Outcome::Fail(outcome), "{test}");
        assert!(marks.contains(&ShadowedUiHandler), "{test}: {marks:?}");
    }
}

/// Issue 9864: what the cells do not measure keeps main's answer or is refused, each shape in a codeunit of its own.
#[test]
fn issue_9864_neighbors_keep_main() {
    let go = |n: u32, test: &str| {
        let name = format!("NHL N{n}");
        let o = run(LISTS_NEIGHBORS, &name, al_testrun::isolation::TestIsolation::Codeunit);
        of(&o, test).clone()
    };
    let ends = "ends other than the probe measures";
    let caller = "raised other than from the caller the probe measures";
    let both = "are both";
    for (n, test, why) in [
        (1, "Three_OtherListOrder", both),
        (2, "Three_TwoMessages", ends),
        (3, "Three_NoMessage", ends),
        (4, "Three_FourHandlers", both),
        (5, "Three_MessageFromTestMethod", caller),
        (6, "Three_ThenOwnError", ends),
        (7, "Three_ListWithASpace", both),
        (8, "Three_Confirms", both),
        (9, "Err_BeforeAnyMessage", ends),
        (10, "Err_TwoMessagesThenError", ends),
        (11, "Err_InProcedure", caller),
        (12, "Err_RuntimeError", ends),
        (13, "Err_HandlerError", ends),
        (14, "Err_ConfirmThenError", ends),
        (15, "Err_AutoRollback", ends),
        // An Error call with a format argument (a number, a Text) or a percent sign is not the cell's `Error('boom')`.
        (16, "Err_WithArgument", ends),
        (32, "Err_WithTextArgument", ends),
        (33, "Err_PercentOnly", ends),
        (17, "Mixed_TwoMessagesAndAConfirm", ends),
        (18, "Mixed_ConfirmBeforeTheMessage", ends),
        (19, "Mixed_NoDialogs", ends),
        (20, "Mixed_OtherListOrder", both),
        (21, "Mixed_ConfirmFirstInList", both),
        (22, "Mixed_ConfirmFromLocalProcedure", caller),
        (23, "Mixed_ThenError", ends),
    ] {
        match go(n, test).1 {
            Outcome::NotRun(r) => assert!(r.contains(why), "{test}: {r}"),
            other => panic!("{test}: {other:?}"),
        }
    }
    // Two handlers of two kinds that are not the cell end as on main: names joined by a comma and a space, unflagged.
    for (n, test, names) in [
        (24, "Kinds_ConfirmListedFirst", "CfmYes, MsgH1"),
        (25, "Kinds_MessageRaised", "CfmYes"),
        (26, "Kinds_AutoRollback", "MsgH1, CfmYes"),
        (27, "Kinds_ThreeKinds", "MsgH1, CfmYes, MenuA"),
        (28, "Kinds_MessageAndMenu", "MsgH1, MenuA"),
        (29, "Kinds_ConfirmRaised", "MsgH1"),
        (30, "Kinds_ConfirmFirstMessageRaised", "CfmYes"),
        (31, "Kinds_ConfirmFirstConfirmRaised", "MsgH1"),
    ] {
        let (_, outcome, marks) = go(n, test);
        assert_eq!(outcome, Outcome::Fail(format!("{NOT_EXECUTED}{names}")), "{test}");
        assert!(!marks.contains(&ShadowedUiHandler), "{test}: {marks:?}");
    }
}

/// Issue 9864: under TestIsolation = Function (the runner's) the new cells are not measured: the lists of one kind are refused,
/// the list of two kinds ends as on main.
#[test]
fn issue_9864_function_isolation_keeps_main() {
    let o = run(LISTS_CELLS, "NHL Cells", al_testrun::isolation::TestIsolation::Function);
    for test in ["ThreeHandlers_OneMessage", "MixedKinds_OneOfEach", "MessageThenError"] {
        match &of(&o, test).1 {
            Outcome::NotRun(r) => assert!(r.contains("ends other than the probe measures"), "{test}: {r}"),
            other => panic!("{test}: {other:?}"),
        }
    }
    let (_, outcome, marks) = of(&o, "MixedKinds_NoneRaised");
    assert_eq!(*outcome, Outcome::Fail(format!("{NOT_EXECUTED}MsgH1, CfmYes")));
    assert!(!marks.contains(&ShadowedUiHandler), "{marks:?}");
}
