//! Which manual bindings of a partner dependency app's login subscriber the test session keeps (al-runner issue 10624;
//! corpus:"LT LW Login Wrapper A"/ManualWrappers_AfterLogin). The other shapes keep the refusal of the codeunit or of the read.

use crate::partner_login_strict::{SYS, app, manifest};
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};

const HOLDER: &str = "SingleInstance = true; var Sub: Codeunit Sub; Bound: Boolean;
    procedure Bind() begin Bound := BindSubscription(Sub); end;
    procedure IsBound(): Boolean begin exit(Bound); end;
    procedure Unbind() begin UnbindSubscription(Sub); end;";

/// The partner app: a publisher, the manual subscriber with `props` and `body`, the SingleInstance codeunit `Holder` and
/// the login subscriber, which runs `login`.
fn partner(props: &str, body: &str, holder: &str, login: &str) -> String {
    format!(
        "codeunit 60900 Pub {{ procedure Raise() Hits: Text begin OnProbe(Hits); end;
            [IntegrationEvent(false, false)] local procedure OnProbe(var Hits: Text) begin end; }}
        codeunit 60901 Sub {{ EventSubscriberInstance = Manual; {props}
            [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'OnProbe', '', false, false)]
            local procedure P(var Hits: Text) begin Hits += 'x'; {body} end; }}
        codeunit 60902 Holder {{ {holder} }}
        codeunit 60903 DepLogin {{
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"System Initialization\", 'OnAfterLogin', '', false, false)]
            local procedure L() var H: Codeunit Holder; Pub: Codeunit Pub; S: Codeunit Sub; begin {login} end; }}"
    )
}

/// Test codeunits A and B, one test each.
fn run(partner: &str, a: &str, b: &str, strict_order: bool) -> CorpusRuntime {
    let src = format!(
        "codeunit 60911 Inst {{ Subtype = Install; trigger OnInstallAppPerCompany() begin end; }}
        codeunit 60951 A {{ Subtype = Test; [Test] procedure A1() var H: Codeunit Holder; Pub: Codeunit Pub; begin {a} end; }}
        codeunit 60952 B {{ Subtype = Test; [Test] procedure B1() var H: Codeunit Holder; Pub: Codeunit Pub; begin {b} end; }}"
    );
    CorpusRuntime::try_run_suites_with(
        vec![
            app("main", &["dep2"], &src),
            app("dep2", &["dep"], partner),
            app("dep", &[], SYS),
        ],
        vec![
            al_sema::AppKind::Workspace,
            al_sema::AppKind::Dependency,
            al_sema::AppKind::Dependency,
        ],
        &[manifest("Me"), manifest("Probe"), manifest("Microsoft")],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &RunOptions {
            strict_order,
            ..Default::default()
        },
    )
    .expect("the run starts")
}

fn hits(expected: &str) -> String {
    format!("if Pub.Raise() <> '{expected}' then Error('hits %1', Pub.Raise());")
}

/// One raise, for a subscriber that counts.
fn once(expected: &str) -> String {
    format!("if Pub.Raise() <> '{expected}' then Error('other hits than {expected}');")
}

fn assert_passes(rt: &CorpusRuntime) {
    assert_eq!(rt.results().len(), 2);
    for r in rt.results() {
        assert_eq!(r.outcome, Outcome::Pass, "{}: {:?}", r.test, r.outcome);
    }
}

#[test]
fn a_binding_a_single_instance_holds_stays_in_every_test_codeunit() {
    for strict in [false, true] {
        let rt = run(&partner("", "", HOLDER, "H.Bind();"), &hits("x"), &hits("x"), strict);
        assert_passes(&rt);
    }
}

#[test]
fn a_test_reads_the_measured_holder() {
    let read = "if not H.IsBound() then Error('not bound');";
    assert_passes(&run(&partner("", "", HOLDER, "H.Bind();"), read, read, false));
}

// In the default order B has its own login, which binds again; in BC's order the unbound holder of A moves to B. What BC
// gives B there is not measured (the hand-over of the state is `Session::adopt_single_instances`).
#[test]
fn an_unbind_in_a_codeunit_ends_the_binding_there() {
    let a = format!("H.Unbind(); {}", hits(""));
    let dep = partner("", "", HOLDER, "H.Bind();");
    assert_passes(&run(&dep, &a, &hits("x"), false));
    assert_passes(&run(&dep, &a, &hits(""), true));
}

#[test]
fn a_subscriber_keeps_the_globals_the_login_and_the_tests_changed() {
    let dep = partner(
        "var N: Integer;",
        "N += 1; Hits += Format(N);",
        HOLDER,
        "H.Bind(); Pub.Raise();",
    );
    // In the default order B's own login starts the count again; in BC's order the count of the one session goes on.
    for (strict, b) in [(false, "x2"), (true, "x3")] {
        let rt = run(&dep, &once("x2"), &once(b), strict);
        assert_passes(&rt);
        assert_eq!(ids(&rt, "A1"), ["partner-login-through-microsoft"]);
        assert_eq!(ids(&rt, "B1"), ["partner-login-through-microsoft"]);
    }
}

#[test]
fn every_kept_instance_is_called_whatever_keeps_it() {
    let two = "SingleInstance = true; var Sub: Codeunit Sub; Two: Codeunit Sub;
        procedure Bind() begin BindSubscription(Sub); BindSubscription(Two); end;";
    let array = "SingleInstance = true; var Subs: array[2] of Codeunit Sub;
        procedure Bind() begin BindSubscription(Subs[1]); end;";
    for (holder, expected) in [(two, "xx"), (array, "x")] {
        for strict in [false, true] {
            let rt = run(
                &partner("", "", holder, "H.Bind();"),
                &once(expected),
                &once(expected),
                strict,
            );
            assert_passes(&rt);
            assert_eq!(ids(&rt, "A1"), ["partner-login-through-microsoft"]);
        }
    }
}

#[test]
fn a_bound_single_instance_stays() {
    let dep = partner("SingleInstance = true;", "", HOLDER, "BindSubscription(S);");
    let rt = run(&dep, &once("x"), &once("x"), false);
    assert_passes(&rt);
    assert_eq!(ids(&rt, "A1"), ["partner-login-through-microsoft"]);
}

/// The assumption ids of test `name`.
fn ids(rt: &CorpusRuntime, name: &str) -> Vec<&'static str> {
    let r = rt.results().iter().find(|r| r.test.ends_with(name));
    let r = r.expect("the test is listed");
    r.assumptions.iter().map(|a| a.info().id).collect()
}

// A holder with another global: the test that reads it is not run; a call of its subscriber runs, flagged. A reader of
// the measured holder carries no assumption.
#[test]
fn a_reader_of_another_holder_is_not_run_and_a_call_is_flagged() {
    let holder = HOLDER.replace("Bound: Boolean;", "Bound: Boolean; Other: Decimal;");
    let read = "if not H.IsBound() then Error('not bound');";
    let rt = run(&partner("", "", &holder, "H.Bind();"), read, &hits("x"), false);
    let outcomes: Vec<&Outcome> = rt.results().iter().map(|r| &r.outcome).collect();
    assert!(
        matches!(outcomes[..], [Outcome::NotRun(_), Outcome::Pass]),
        "{outcomes:?}"
    );
    assert_eq!(ids(&rt, "B1"), ["partner-login-through-microsoft"]);
    let rt = run(&partner("", "", HOLDER, "H.Bind();"), read, read, false);
    assert_passes(&rt);
    assert_eq!(ids(&rt, "A1"), [""; 0]);
}
