//! What a later login of a partner dependency app does otherwise than the test session's (al-runner issue 12677,
//! assumption `partner-login-isolated-storage`; runner PR 12721, review round 3). Each shape is a partner app of its own.

use crate::partner_login_strict::{SYS, app, manifest};
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};

/// Runs `test`, one test of one codeunit that reads isolated storage, beside a partner app whose login subscriber runs
/// `login`.
fn run(login: &str, test: &str) -> CorpusRuntime {
    run_with("", login, test)
}

/// [`run`] with the further test app objects `objects`. Any install codeunit runs the partner's login in its install
/// session first, which takes the first branch of [`by_flag`] there.
fn run_with(objects: &str, login: &str, test: &str) -> CorpusRuntime {
    let partner = format!(
        "table 60900 Row {{ fields {{ field(1; K; Code[10]) {{ }} field(2; V; Integer) {{ }} }} }}
        codeunit 60901 Sub {{ EventSubscriberInstance = Manual;
            [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'OnProbe', '', false, false)]
            local procedure P(var Hits: Text) begin Hits += 'x'; end; }}
        codeunit 60900 Pub {{ procedure Raise() Hits: Text begin OnProbe(Hits); end;
            [IntegrationEvent(false, false)] local procedure OnProbe(var Hits: Text) begin end; }}
        codeunit 60902 Holder {{ SingleInstance = true; var Sub: Codeunit Sub;
            procedure Bind() begin BindSubscription(Sub); end; }}
        codeunit 60903 DepLogin {{
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"System Initialization\", 'OnAfterLogin', '', false, false)]
            local procedure L()
            var R: Record Row; H: Codeunit Holder; T: Text; N: Integer; D: Decimal;
            begin {login} end; }}"
    );
    let src = format!(
        "{objects}
        codeunit 60951 A {{ Subtype = Test; [Test] procedure A1() var R: Record Row; Pub: Codeunit Pub; T: Text; N: Integer;
            begin if IsolatedStorage.Contains('Unused') then; {test} end; }}"
    );
    CorpusRuntime::try_run_suites_with(
        vec![
            app("main", &["dep2"], &src),
            app("dep2", &["dep"], &partner),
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
        &RunOptions::default(),
    )
    .expect("the run starts")
}

/// `first` in the first login, `later` in each one after it.
fn by_flag(first: &str, later: &str) -> String {
    format!(
        "if IsolatedStorage.Contains('Init') then begin {later} end else begin IsolatedStorage.Set('Init', '1'); {first} end;"
    )
}

fn assert_not_run(rt: &CorpusRuntime) {
    let [result] = rt.results() else {
        panic!("one test: {}", rt.results().len());
    };
    assert!(
        matches!(&result.outcome, Outcome::NotRun(why) if why.contains("changed isolated storage, which this test codeunit can read")),
        "{:?}",
        result.outcome
    );
}

// BC has logged in before the test session, so the row, the change, the binding and the filter of the later login are there.
#[test]
fn a_row_only_a_later_login_inserts() {
    let login = by_flag("", "R.K := 'NEW'; if R.Insert() then;");
    assert_not_run(&run(&login, "if not R.Get('NEW') then Error('no row');"));
}

#[test]
fn a_row_only_a_later_login_modifies() {
    // The row is there before the run's logins: installed by the test app, after the partner's install session, in which
    // the login found no row and did nothing.
    let row = "codeunit 60950 Inst { Subtype = Install;
        trigger OnInstallAppPerCompany() var R: Record Row; begin R.K := 'OLD'; R.Insert(); end; }";
    let login = format!(
        "if R.Get('OLD') then begin {} end;",
        by_flag("", "R.V := 1; R.Modify();")
    );
    assert_not_run(&run_with(
        row,
        &login,
        "R.Get('OLD'); if R.V <> 1 then Error('V %1', R.V);",
    ));
}

#[test]
fn a_binding_only_a_later_login_leaves() {
    let login = by_flag("", "H.Bind();");
    assert_not_run(&run(&login, "if Pub.Raise() <> 'x' then Error('not bound');"));
}

#[test]
fn a_group_1_filter_only_a_later_login_leaves() {
    let login = by_flag("", "R.FilterGroup(1); R.SetRange(V, 1); R.FilterGroup(0);");
    let test = "R.FilterGroup(1); if R.GetFilter(V) <> '1' then Error('no filter');";
    assert_not_run(&run(&login, test));
}

#[test]
fn a_random_seed_only_a_later_login_sets() {
    let login = by_flag("", "Randomize(5);");
    assert_not_run(&run(&login, "N := Random(10);"));
}

/// A value that changes at login `at`, counted in a key the test does not read.
fn a_value_that_changes_at_login(at: u32) {
    let login = format!(
        "if IsolatedStorage.Get('Count', T) then Evaluate(N, T); N += 1; IsolatedStorage.Set('Count', Format(N));
        if N >= {at} then IsolatedStorage.Set('Stage', 'ready') else IsolatedStorage.Set('Stage', 'new');"
    );
    assert_not_run(&run(&login, "IsolatedStorage.Get('Stage', T);"));
}

#[test]
fn a_value_that_changes_at_the_third_login() {
    a_value_that_changes_at_login(3);
}

#[test]
fn a_value_that_changes_at_the_fourth_login() {
    a_value_that_changes_at_login(4);
}

#[test]
fn a_value_that_changes_at_the_tenth_login() {
    a_value_that_changes_at_login(10);
}

// A login without a client is one that ran aside: the test session's login does not take this assumption itself, and what
// the run serves rests on what those logins did.
#[test]
fn an_assumption_only_another_login_takes_is_the_codeunits() {
    let login = "IsolatedStorage.Set('Fixed', '1'); if not GuiAllowed() then D := Power(1.23456789, 9);";
    // The key is the partner app's, which the test app cannot read: the test only has to pass.
    let rt = run(login, "T := 'ok';");
    let [result] = rt.results() else {
        panic!("one test");
    };
    assert_eq!(result.outcome, Outcome::Pass);
    let ids: Vec<&str> = result.assumptions.iter().map(|a| a.info().id).collect();
    assert!(ids.contains(&"power-whole-exponent-products"), "{ids:?}");
}
