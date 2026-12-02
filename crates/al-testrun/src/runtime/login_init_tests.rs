// The scans of production code stop at the first `#[cfg(test)]` of a file; a test module in a file of its own starts with one.
#![cfg(test)]
//! "System Initialization".`OnAfterInitialization` in the test session (`login_init.rs`, al-runner issue 9910). The
//! dependency app stands in for System Application's "System Initialization" (150) and "System Initialization Impl."
//! (151) in the shape of their code: 151's Company Triggers OnCompanyOpen subscriber raises OnAfterInitialization while
//! it holds IsInProgress() true, after it filled a table (System Application's SetSignupContext fills "Signup Context
//! Values" there).

use super::*;

const DEP: &str = r#"
codeunit 150 "System Initialization"
{
    procedure IsInProgress(): Boolean var Impl: Codeunit "System Initialization Impl."; begin exit(Impl.IsInProgress()); end;
    [IntegrationEvent(false, false)] internal procedure OnAfterInitialization() begin end;
}
codeunit 151 "System Initialization Impl."
{
    SingleInstance = true;
    var InitializationInProgress: Boolean;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure Init()
    var SystemInitialization: Codeunit "System Initialization"; SignupContextValues: Record "IE Signup Context Values";
    begin
        if SignupContextValues.IsEmpty() then begin
            SignupContextValues.Init();
            SignupContextValues.Insert();
        end;
        InitializationInProgress := true;
        SystemInitialization.OnAfterInitialization();
        InitializationInProgress := false;
    end;
    procedure IsInProgress(): Boolean begin exit(InitializationInProgress); end;
}
table 1799 "IE Signup Context Values"
{
    fields { field(1; "Primary Key"; Code[10]) { } field(2; "Signup Context"; Text[30]) { } }
}
"#;

/// The app under test: a SingleInstance counter subscriber (the issue's shape), the subscriber body `body` of a second
/// one, a manual subscriber codeunit, and two tests: one reads the counter, one reads nothing the raise leaves.
fn main(body: &str) -> String {
    format!(
        r#"
codeunit 51100 "IE Counter"
{{
    SingleInstance = true;
    var Raised: Integer; Seen: Boolean;
    procedure Count(): Integer begin exit(Raised); end;
    procedure Saw(B: Boolean) begin Seen := B; end;
    procedure SeenText(): Text begin exit(Format(Seen)); end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterInitialization', '', false, false)]
    local procedure OnAfterInitialization() begin Raised += 1; end;
}}
codeunit 51101 "IE Other"
{{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterInitialization', '', false, false)]
    local procedure OnAfterInitialization() {body}
}}
codeunit 51102 "IE Manual"
{{
    EventSubscriberInstance = Manual;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterInitialization', '', false, false)]
    local procedure OnAfterInitialization() begin end;
}}
codeunit 51110 "IE Tests"
{{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test]
    procedure CounterReadsOne()
    var C: Codeunit "IE Counter";
    begin
        if C.Count() <> 1 then Error('count %1', C.Count());
    end;
    [Test]
    procedure ReadsNothing()
    begin
    end;
}}
"#
    )
}

const ENTRY: &str = "test-session-after-initialization";

/// The run of `main` over the stand-in `dep`, which takes System Application's app id.
fn run_over(dep: &str, main: &str) -> super::tests::OutcomesAndHits {
    run_over_as(dep, main, al_ir::SYSTEM_APPLICATION_APP_ID)
}

/// The run of `main` over the stand-in `dep`, which takes the app id `id`.
fn run_over_as(dep: &str, main: &str, id: &str) -> super::tests::OutcomesAndHits {
    super::app_outcomes_tests::outcomes_and_hits_as(
        &[("dep", &[], dep), ("main", &["dep"], main)],
        &[],
        &[("dep", id)],
        "IE Tests",
        TestIsolation::Codeunit,
    )
}

fn run(body: &str) -> super::tests::OutcomesAndHits {
    run_over(DEP, &main(body))
}

/// The hits of test `name`.
fn hits_of(hits: &[(String, Vec<&'static str>)], name: &str) -> Vec<&'static str> {
    hits.iter()
        .find(|(t, _)| t == name)
        .map(|(_, h)| h.clone())
        .unwrap_or_default()
}

/// Main's result (the event is not raised): the counter reads 0, and the test that reads nothing is a clean pass.
fn assert_not_raised((o, hits): super::tests::OutcomesAndHits) {
    assert_eq!(
        o,
        vec![
            ("CounterReadsOne".to_string(), Outcome::Fail("count 0".to_string())),
            ("ReadsNothing".to_string(), Outcome::Pass)
        ],
        "{hits:?}"
    );
    assert!(hits.is_empty(), "{hits:?}");
}

// The issue's shape (corpus PR 1803, LT IE9 Tests A, the single instance counter).
#[test]
fn the_test_session_raises_on_after_initialization_once_before_the_first_test() {
    let (o, hits) = run("begin end;");
    assert_eq!(
        o,
        vec![
            ("CounterReadsOne".to_string(), Outcome::Pass),
            ("ReadsNothing".to_string(), Outcome::Pass)
        ]
    );
    assert_eq!(hits_of(&hits, "CounterReadsOne"), vec![ENTRY], "{hits:?}");
    assert_eq!(hits_of(&hits, "ReadsNothing"), Vec::<&str>::new(), "{hits:?}");
}

// Inside the raise "System Initialization".IsInProgress() reads true, in the test false (corpus PR 1803,
// SiInitEventTests.al, LT IE9 Tests A). The read of the served global flags only the tests that read what the raise
// left (review of PR 9925, H2): a test that reads nothing of it stays a clean pass.
#[test]
fn a_subscriber_that_asks_is_in_progress_reads_true_and_the_test_false() {
    let src = main(
        "var S: Codeunit \"System Initialization\"; C: Codeunit \"IE Counter\"; begin C.Saw(S.IsInProgress()); end;",
    )
    .replace(
        "if C.Count() <> 1 then Error('count %1', C.Count());",
        "if C.SeenText() <> 'Yes' then Error('seen %1', C.SeenText()); if S.IsInProgress() then Error('in progress in the test');",
    )
    .replace(
        "var C: Codeunit \"IE Counter\";\n    begin\n        if C.SeenText",
        "var C: Codeunit \"IE Counter\"; S: Codeunit \"System Initialization\";\n    begin\n        if C.SeenText",
    );
    let (o, hits) = run_over(DEP, &src);
    assert_eq!(
        o,
        vec![
            ("CounterReadsOne".to_string(), Outcome::Pass),
            ("ReadsNothing".to_string(), Outcome::Pass)
        ]
    );
    assert_eq!(hits_of(&hits, "CounterReadsOne"), vec![ENTRY], "{hits:?}");
    assert_eq!(hits_of(&hits, "ReadsNothing"), Vec::<&str>::new(), "{hits:?}");
}

// Review of PR 9925, H1: a subscriber whose static reach changes session state (here WorkDate) keeps main's result.
#[test]
fn a_subscriber_that_sets_work_date_keeps_mains_result() {
    assert_not_raised(run("begin WorkDate(20300101D); end;"));
}

// Review of PR 9925, H1: a subscriber that binds a manual subscriber keeps main's result.
#[test]
fn a_subscriber_that_binds_a_subscription_keeps_mains_result() {
    assert_not_raised(run("var M: Codeunit \"IE Manual\"; begin BindSubscription(M); end;"));
}

// Review of PR 9925, H1: a subscriber refused at lowering keeps main's result.
#[test]
fn a_subscriber_refused_at_lowering_keeps_mains_result() {
    assert_not_raised(run("var v: Text; begin v := Debugger.GetLastErrorText(); end;"));
}

// Review of PR 9925, H3: a subscriber that reads a table codeunit 151 writes before the raise keeps main's result.
#[test]
fn a_subscriber_that_reads_what_151_wrote_before_the_raise_keeps_mains_result() {
    assert_not_raised(run(
        "var S: Record \"IE Signup Context Values\"; C: Codeunit \"IE Counter\"; begin if S.Get() then C.Saw(true); end;",
    ));
}

// Review of PR 9925, L3: an app under test with a Company Triggers OnCompanyOpen subscriber below codeunit 151 keeps
// main's result (the order there is not measured).
#[test]
fn an_own_company_open_subscriber_below_151_keeps_mains_result() {
    let src = main("begin end;")
        + "codeunit 140 \"IE Low Open\" {
    [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpen', '', false, false)]
    local procedure O() begin end; }";
    assert_not_raised(run_over(DEP, &src));
}

// Codeunit 151 without its Boolean InitializationInProgress (another shape of System Application) keeps main's result.
#[test]
fn codeunit_151_without_its_in_progress_global_keeps_mains_result() {
    assert_not_raised(run_over(
        &DEP.replace("InitializationInProgress", "Busy"),
        &main("begin end;"),
    ));
}

// Review of PR 9925, round 4: a subscriber that fails while it runs keeps main's result too (the codeunit opens again
// on a new session that does not raise the event), so no reader of what the counter left is refused.
#[test]
fn a_subscriber_that_fails_keeps_mains_result() {
    assert_not_raised(run("begin Error('boom'); end;"));
}

// The static reach does not follow the apps under test's subscribers of a dependency app's event: a session state change
// made there shows only in the run. The codeunit opens again on a new session without the raise: main's result
// (login_init.rs `raise`, `install::NotOpened::retry_without_init`).
fn dependency_event_subscriber_does(body: &str) -> super::tests::OutcomesAndHits {
    let dep = format!(
        "{DEP}
codeunit 152 \"IE Dep Publisher\"
{{
    procedure Fire() begin OnFired(); end;
    [IntegrationEvent(false, false)] procedure OnFired() begin end;
}}"
    );
    let src = main("var P: Codeunit \"IE Dep Publisher\"; begin P.Fire(); end;")
        + &format!(
            "codeunit 51103 \"IE Dep Event Subs\" {{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::\"IE Dep Publisher\", 'OnFired', '', false, false)]
    local procedure OnFired() {body} }}"
        );
    run_over(&dep, &src)
}

#[test]
fn a_session_state_change_the_static_reach_does_not_show_keeps_mains_result() {
    assert_not_raised(dependency_event_subscriber_does("begin WorkDate(20300101D); end;"));
}

#[test]
fn a_random_reseed_the_static_reach_does_not_show_keeps_mains_result() {
    assert_not_raised(dependency_event_subscriber_does("begin Randomize(7); end;"));
}

// Review of PR 9925 (merge train 9939, Copilot P1): a subscriber that reads a table through a RecordRef may read what
// codeunit 151 wrote before the raise; its reach is not one the entry names, so it keeps main's result.
#[test]
fn a_subscriber_that_reads_through_a_record_ref_keeps_mains_result() {
    assert_not_raised(run(
        "var R: RecordRef; C: Codeunit \"IE Counter\"; begin R.Open(1799); if not R.IsEmpty() then C.Saw(true); end;",
    ));
}

// Review of PR 9925 (Copilot P1): the apps under test's subscriber of a dependency app's event reads what codeunit 151
// wrote before the raise and keeps it in a SingleInstance codeunit; the full static reach shows it.
#[test]
fn a_dependency_event_subscriber_that_reads_what_151_wrote_keeps_mains_result() {
    assert_not_raised(dependency_event_subscriber_does(
        "var S: Record \"IE Signup Context Values\"; C: Codeunit \"IE Counter\"; begin if S.Get() then C.Saw(true); end;",
    ));
}

// Review of PR 9925 (Copilot P1): a dependency app's event subscriber that writes a file.
#[test]
fn a_dependency_event_subscriber_that_writes_a_file_keeps_mains_result() {
    assert_not_raised(dependency_event_subscriber_does(
        "var F: File; begin F.TextMode(true); F.Create('ie9910.txt'); F.Write('a'); F.Close(); end;",
    ));
}

// Review of PR 9925 (Copilot P1): a subscriber that sets a filter in filter group 1, which the static reach does not
// show and the session keeps: the run shows it, and the codeunit opens again without the raise.
#[test]
fn a_subscriber_that_sets_a_group_one_filter_keeps_mains_result() {
    let src = main("var G: Record \"IE Group One\"; begin G.FilterGroup(1); G.SetRange(K, 'X'); end;")
        + "table 51120 \"IE Group One\" { fields { field(1; K; Code[10]) { } } }";
    assert_not_raised(run_over(DEP, &src));
}

// Review of PR 9925 (Copilot P2): codeunits 150 and 151 of an app other than System Application keep main's result.
#[test]
fn a_stand_in_outside_system_application_keeps_mains_result() {
    assert_not_raised(run_over_as(DEP, &main("begin end;"), "dep"));
}

// Review of PR 9925 (merge train 9939, Copilot): the raise runs every subscriber in one call and only the union of their
// writes comes back, so the refusal of a reader of a row names every subscriber, not the first one alone.
#[test]
fn the_refusal_of_a_row_reader_names_every_subscriber() {
    let src = main("var S: Record \"IE Init Row\"; begin S.Insert(); end;")
        .replace(
            "if C.Count() <> 1 then Error('count %1', C.Count());",
            "if C.Count() <> 1 then Error('count %1', C.Count()); if R.IsEmpty() then Error('no row');",
        )
        .replace(
            "var C: Codeunit \"IE Counter\";\n    begin\n        if C.Count",
            "var C: Codeunit \"IE Counter\"; R: Record \"IE Init Row\";\n    begin\n        if C.Count",
        )
        + "table 51121 \"IE Init Row\" { fields { field(1; K; Integer) { } } }";
    let (o, hits) = run_over(DEP, &src);
    let Some((_, Outcome::NotRun(why))) = o.iter().find(|(t, _)| t == "CounterReadsOne") else {
        panic!("{o:?} {hits:?}");
    };
    assert!(
        why.contains("codeunit \"IE Counter\".OnAfterInitialization or codeunit \"IE Other\".OnAfterInitialization (OnAfterInitialization)"),
        "{why}"
    );
}

// Review of PR 9925, round 5: a subscriber that reads session, clock, user or client state keeps main's result. The
// reach passes only when every builtin it calls is pure (`builtin_class::pure`) or one the probe measured inside the
// raise (`login_init::MEASURED_IN_RAISE`); each body below calls one other builtin.
#[test]
fn a_subscriber_that_reads_session_state_keeps_mains_result() {
    for read in [
        "WorkDate()",
        "Format(GlobalLanguage())",
        "Format(GuiAllowed())",
        "Format(CurrentClientType())",
        "Format(Session.GetExecutionContext())",
        "UserId()",
        "CompanyName()",
        "Format(Today())",
        // Review of PR 9925, round 7: `Format` of a number reads the format region, not measured inside the raise.
        "Format(1234.5)",
    ] {
        let body = format!("var C: Codeunit \"IE Counter\"; begin C.Saw(Format({read}) <> ''); end;");
        let (o, hits) = run(&body);
        assert_eq!(
            o,
            vec![
                ("CounterReadsOne".to_string(), Outcome::Fail("count 0".to_string())),
                ("ReadsNothing".to_string(), Outcome::Pass)
            ],
            "{read}: {hits:?}"
        );
    }
}

// The pure builtins (text, list and record operations on a known table the entry names) keep the raise.
#[test]
fn a_subscriber_that_calls_pure_builtins_keeps_the_raise() {
    let (o, _) = run(
        "var L: List of [Text]; T: Text; C: Codeunit \"IE Counter\"; begin T := CopyStr('abc', 1, 2); L.Add(T); C.Saw(L.Count() = StrLen(T) - 1); end;",
    );
    assert_eq!(
        o,
        vec![
            ("CounterReadsOne".to_string(), Outcome::Pass),
            ("ReadsNothing".to_string(), Outcome::Pass)
        ]
    );
}

// Review of PR 9925, round 7: a Date filter resolves `w` and `t` from the session's WorkDate and the clock, so
// `SetFilter` and `SetView` are not pure and keep main's result.
#[test]
fn a_subscriber_that_sets_a_filter_keeps_mains_result() {
    for set in [
        "T.SetFilter(\"On\", 'w');",
        "T.SetFilter(\"On\", '..t');",
        "T.SetView('WHERE(On=FILTER(w))');",
    ] {
        let body = format!(
            "var T: Record \"IE Dated\" temporary; C: Codeunit \"IE Counter\"; begin T.\"No.\" := 1; T.Insert(); {set} C.Saw(T.Count() = 1); end;"
        );
        let src = main(&body)
            + "table 51122 \"IE Dated\" { fields { field(1; \"No.\"; Integer) { } field(2; \"On\"; Date) { } } keys { key(PK; \"No.\") { } } }";
        let (o, hits) = run_over(DEP, &src);
        assert_eq!(
            o,
            vec![
                ("CounterReadsOne".to_string(), Outcome::Fail("count 0".to_string())),
                ("ReadsNothing".to_string(), Outcome::Pass)
            ],
            "{set}: {hits:?}"
        );
    }
}
