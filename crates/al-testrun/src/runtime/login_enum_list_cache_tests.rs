// The scans of production code stop at the first `#[cfg(test)]` of a file; a test module in a file of its own starts with one.
#[cfg(test)]
use super::app_outcomes_tests::{OutcomesAndHits, outcomes_and_hits_with, stand_ins};
use super::second_login::APPS_WITH_BASE_APPLICATION;
use super::*;

// A SingleInstance codeunit of a partner dependency app with Boolean globals, List of [Enum] globals of the app's own enums
// and a locked Label, changed by the app's own login subscriber outside any raise (`login_enum_list_cache.rs`; probe branch
// `probe-login-cache-unchanged-list-9699`, UlLoginUnchangedListTests.al). Each neighbor flips one fact of the gate.

/// System Application's login code (publisher Microsoft, as in `partner_login_tests.rs`), codeunit 49's setup ask, and an
/// enum of the Microsoft app.
const SYS: &str = "codeunit 150 \"System Initialization\" { procedure Raise() begin OnAfterLogin(); end;
        [IntegrationEvent(false, false, false)] procedure OnAfterLogin() begin end; }
    codeunit 151 \"System Initialization Impl.\" {
        [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpenCompleted', '', false, false)]
        local procedure InitCompany() var S: Codeunit \"System Initialization\"; begin S.Raise(); end; }
    codeunit 49 GlobalTriggerManagement {
        [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Global Triggers\", 'GetDatabaseTableTriggerSetup', '', false, false)]
        local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
        begin OnAfterGetDatabaseTableTriggerSetup(TableId, OnDatabaseInsert, OnDatabaseModify, OnDatabaseDelete, OnDatabaseRename); end;
        [IntegrationEvent(false, false)]
        procedure OnAfterGetDatabaseTableTriggerSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean) begin end; }
    enum 152 \"Sys Kind\" { value(0; None) { } value(1; One) { } }";

/// The partner dependency app: its enums `U Module` (Extensible = false) and `U Open` (no Extensible property), the cache
/// `U Cache` (five Booleans, a List of [Enum `list`], a locked Label and `extra` more globals: NP Retail's set, cell "LT UL
/// XA One"), the table `ULog` a login subscriber may write, a setup-ask subscriber of codeunit 49 that runs `ask` on the
/// cache, and the login subscriber with body `login`.
fn partner(list: &str, extra: &str, ask: &str, login: &str) -> String {
    format!(
        "enum 60940 \"U Module\" {{ Extensible = false; value(0; None) {{ }} value(1; Retail) {{ }} }}
        enum 60945 \"U Open\" {{ value(0; None) {{ }} value(1; Ticketing) {{ }} }}
        table 60941 ULog {{ fields {{ field(1; K; Code[20]) {{ }} }} keys {{ key(PK; K) {{ }} }} }}
        codeunit 60942 \"U Cache\" {{ SingleInstance = true;
            var Resolving: Boolean; Filtered: Boolean; Decided: Boolean; Modules: List of [Enum \"{list}\"]; Known: Boolean; Taken: Boolean; {extra}
                KeyLbl: Label 'U.Key', Locked = true;
            procedure Decide() begin if not Decided then begin Filtered := false; Decided := true; end; end;
            procedure Fill() begin Modules.Add(Enum::\"{list}\".FromInteger(1)); end;
            procedure State(): Text begin exit(StrSubstNo('%1,%2,%3,%4', Resolving, Filtered, Decided, Modules.Count())); end; }}
        codeunit 60943 UAsk {{
            [EventSubscriber(ObjectType::Codeunit, Codeunit::GlobalTriggerManagement, 'OnAfterGetDatabaseTableTriggerSetup', '', false, false)]
            local procedure Ask(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
            var C: Codeunit \"U Cache\"; begin {ask} end; }}
        codeunit 60944 ULogin {{
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"System Initialization\", 'OnAfterLogin', '', false, false)]
            local procedure L() var C: Codeunit \"U Cache\"; G: Record ULog; begin {login} end; }}"
    )
}

/// The app under test: install code (so the compile holds the login code), a test that reads the cache and expects
/// `state`, and one that reads nothing.
fn tests(state: &str) -> String {
    format!(
        "codeunit 60931 Inst {{ Subtype = Install; trigger OnInstallAppPerCompany() begin end; }}
        codeunit 60932 T {{ Subtype = Test;
            [Test] procedure ReadsCache() var C: Codeunit \"U Cache\";
            begin if C.State() <> '{state}' then Error('state %1', C.State()); end;
            [Test] procedure ReadsNothing() begin end; }}"
    )
}

const ENTRY: &str = "partner-login-enum-list-cache";

fn run(partner_app: &str, state: &str) -> OutcomesAndHits {
    run_beside(&[], partner_app, state)
}

/// [`run`] in a program that also has the apps `more`.
fn run_beside(more: &[(&str, &[&str], &str)], partner_app: &str, state: &str) -> OutcomesAndHits {
    let tests = tests(state);
    let mut apps = more.to_vec();
    apps.extend([
        ("dep", &[][..], SYS),
        ("dep2", &["dep"], partner_app),
        ("main", &["dep2"], &tests),
    ]);
    outcomes_and_hits_with(
        &apps,
        &[("dep", "Microsoft"), ("dep2", "Probe")],
        "T",
        TestIsolation::Codeunit,
    )
}

/// The assumption entries test `test` passed through (`hits` lists only the tests that passed through one).
fn marks<'a>(hits: &'a [(String, Vec<&'static str>)], test: &str) -> &'a [&'static str] {
    hits.iter().find(|(n, _)| n == test).map_or(&[], |(_, h)| h.as_slice())
}

fn refused(o: &OutcomesAndHits, why: &str) {
    let (o, hits) = o;
    assert!(
        matches!(&o[0].1, Outcome::NotRun(r) if r.contains(why)),
        "{o:?} {hits:?}"
    );
    // ADR-083 decision 1: the test after the refused one runs, flagged.
    assert_eq!(o[1].1, Outcome::Pass, "{o:?}");
    assert_eq!(hits, &[(o[1].0.clone(), vec!["ran-after-refused-step"])], "{hits:?}");
}

/// The gate refuses the read, so the test takes its result from the codeunit's second run, with the login through Microsoft's
/// code (`second_login.rs`), and it is BC's: each caller names its cell of the standalone apps of al-runner issue 10624.
/// Corpus PR 3102 holds the served cells as codeunit "LFC T Login Holders": the other enum, the extra Integer, the extended
/// enum, the sixth Boolean, the lists and the two open enums are its T08_ListOfAnotherAppsEnum to
/// T15_ListOfAnEnumWithoutExtensible, in that order.
fn from_the_second_run(o: &OutcomesAndHits) {
    let (o, hits) = o;
    assert!(o.iter().all(|(_, x)| *x == Outcome::Pass), "{o:?}");
    assert_eq!(
        marks(hits, "ReadsCache"),
        ["partner-login-through-microsoft"],
        "{hits:?}"
    );
    assert_eq!(marks(hits, "ReadsNothing"), ["ran-after-refused-step"], "{hits:?}");
}

// Cell "LT UL XA Filter": the login sets one Boolean and leaves the List of [Enum] untouched; the test reads Decided true and
// an empty list, flagged with the entry.
#[test]
fn an_untouched_enum_list_keeps_what_the_login_left_flagged() {
    let (o, hits) = run(&partner("U Module", "", "", "C.Decide();"), "No,No,Yes,0");
    assert!(o.iter().all(|(_, x)| *x == Outcome::Pass), "{o:?}");
    assert_eq!(marks(&hits, "ReadsCache"), [ENTRY], "{hits:?}");
    assert!(marks(&hits, "ReadsNothing").is_empty(), "{hits:?}");
}

// Cell "LT UL XA Filled": the login fills the List of [Enum] too.
#[test]
fn a_filled_enum_list_keeps_what_the_login_left_flagged() {
    let (o, hits) = run(&partner("U Module", "", "", "C.Decide(); C.Fill();"), "No,No,Yes,1");
    assert!(o.iter().all(|(_, x)| *x == Outcome::Pass), "{o:?}");
    assert_eq!(marks(&hits, "ReadsCache"), [ENTRY], "{hits:?}");
}

// Neighbor: the list's enum is of another app (the probe's enums are of the cache's own app). Cell "enum of another app"
// (Base Application's "Sales Document Type"), BC 28.5: `No,No,Yes,0`.
#[test]
fn an_enum_list_of_another_apps_enum_comes_from_the_second_run() {
    from_the_second_run(&run(&partner("Sys Kind", "", "", "C.Decide();"), "No,No,Yes,0"));
}

// Neighbor: a global of another type next to the list (the probe's codeunits hold Booleans, the lists and a locked Label).
// Cell "extra Integer", BC 28.5: `No,No,Yes,0`.
#[test]
fn an_integer_next_to_an_enum_list_comes_from_the_second_run() {
    from_the_second_run(&run(
        &partner("U Module", "Count: Integer;", "", "C.Decide();"),
        "No,No,Yes,0",
    ));
}

// Neighbor: the Boolean changes in the setup ask of the login subscriber's write (the probe changes it outside any raise).
// Main's result stays: the setup-ask cache rule (`login_ask_cache.rs`) keeps it, judged before this gate.
#[test]
fn a_change_in_the_setup_ask_keeps_mains_setup_ask_entry() {
    let (o, hits) = run(
        &partner("U Module", "", "C.Decide();", "G.K := 'L'; if G.Insert() then;"),
        "No,No,Yes,0",
    );
    assert!(o.iter().all(|(_, x)| *x == Outcome::Pass), "{o:?}");
    assert_eq!(
        marks(&hits, "ReadsCache"),
        ["partner-login-setup-ask-cache"],
        "{hits:?}"
    );
}

// Neighbor: the list's enum is extensible and the app under test extends it (the probe's enums have no enumextension in
// the run). Cell "extended enum", BC 28.5: `No,No,Yes,0`.
#[test]
fn an_enum_list_of_an_extended_enum_comes_from_the_second_run() {
    let partner_app = partner("U Module", "", "", "C.Decide();").replace("Extensible = false", "Extensible = true");
    let main = format!(
        "{} enumextension 60933 \"U Module Ext\" extends \"U Module\" {{ value(60933; Extra) {{ }} }}",
        tests("No,No,Yes,0")
    );
    let o = outcomes_and_hits_with(
        &[
            ("dep", &[], SYS),
            ("dep2", &["dep"], &partner_app),
            ("main", &["dep2"], &main),
        ],
        &[("dep", "Microsoft"), ("dep2", "Probe")],
        "T",
        TestIsolation::Codeunit,
    );
    from_the_second_run(&o);
}

/// [`run`] with the app under test `main`, through test runner codeunit `runner` of it when given (ADR-066 decision 1).
fn run_main(partner_app: &str, main: &str, runner: Option<u32>) -> OutcomesAndHits {
    let (engine, l) = super::app_outcomes_tests::compiled_apps(
        &[
            ("dep", &[], SYS),
            ("dep2", &["dep"], partner_app),
            ("main", &["dep2"], main),
        ],
        &[("dep", "Microsoft"), ("dep2", "Probe")],
    );
    let index = |id: u32| {
        (l.program.objects.iter())
            .position(|o| o.id == Some(id) && o.kind == al_ir::ObjKind::Codeunit)
            .unwrap()
    };
    let mut scratch = Scratch {
        runner: runner.map(index),
        ..Scratch::new(crate::host::RunClock::begin())
    };
    let mut hits = Vec::new();
    let o = run::run_codeunit_core(
        &engine,
        &l,
        index(60932),
        None,
        TestIsolation::Codeunit,
        None,
        &mut Vec::new(),
        &mut Vec::new(),
        &mut hits,
        &mut scratch,
        None,
        false,
    );
    let hits = (hits.into_iter())
        .map(|(n, h)| (n, h.iter().map(|a| a.info().id).collect()))
        .collect();
    (o, hits)
}

/// The login subscriber's body of the cells below: Decided set, the list left empty ("LT UL XA One").
const DECIDE: &str = "C.Decide();";
const DECIDED: &str = "No,No,Yes,0";

// Review round 1 of PR 9727, H1: login subscriber S1 writes a row, the cache's own setup-ask subscriber fills the list in
// that ask, then login subscriber S2 sets Decided outside any raise. The gate's probe measured no change before the
// subscriber's: main's refusal. The second run serves it: every ask adds to the list, the 16 before the login with the Base
// Application (`second_login::asks_of_run`) and the one of S1's row (cell "earlier setup ask fill", BC 28.5: `No,No,Yes,17`).
#[test]
fn an_enum_list_every_setup_ask_adds_to_holds_bcs_count() {
    let partner_app = format!(
        "{} codeunit 60946 ULogin2 {{
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"System Initialization\", 'OnAfterLogin', '', false, false)]
            local procedure L() var C: Codeunit \"U Cache\"; begin C.Decide(); end; }}",
        partner("U Module", "", "C.Fill();", "G.K := 'L'; if G.Insert() then;")
    );
    let base = stand_ins(&APPS_WITH_BASE_APPLICATION);
    from_the_second_run(&run_beside(&base, &partner_app, "No,No,Yes,17"));
}

// The count when no code of the run writes a row: BC's login asks all the same (the two tables of corpus PR 3102,
// "LFS T First Session"/T01_TablesAskedBeforeTheLogin), so the setup-ask subscribers are compiled for the login (al-sema
// `reach_install_events`). The sixth Boolean keeps the first run's gate out.
#[test]
fn an_enum_list_a_setup_ask_adds_to_grows_when_nothing_writes() {
    let o = run(
        &partner("U Module", "Sixth: Boolean;", "C.Fill();", "C.Decide();"),
        "No,No,Yes,2",
    );
    from_the_second_run(&o);
}

// H3: the measured global sets by equality. A sixth Boolean, a second and a third list of the closed enum, and a list of
// an enum declared Extensible = true are no measured set of the gate. Cells "sixth Boolean", "second list", "second and third
// list", "Extensible = true, not extended" and "no Extensible property", BC 28.5: `No,No,Yes,0` in each.
#[test]
fn an_enum_list_cache_of_another_global_set_comes_from_the_second_run() {
    let open = |p: String| p.replace("Extensible = false", "Extensible = true");
    for partner_app in [
        partner("U Module", "Sixth: Boolean;", "", DECIDE),
        partner("U Module", "More: List of [Enum \"U Module\"];", "", DECIDE),
        partner(
            "U Module",
            "More: List of [Enum \"U Module\"]; Most: List of [Enum \"U Module\"];",
            "",
            DECIDE,
        ),
        open(partner("U Module", "", "", DECIDE)),
        partner("U Open", "", "", DECIDE),
    ] {
        from_the_second_run(&run(&partner_app, DECIDED));
    }
}

// H3: cell "LT UL XA Filter" (98921): a list of the closed enum, a list of an enum with no Extensible property and a
// locked Label next to the five Booleans.
#[test]
fn an_enum_list_cache_of_the_filter_cells_set_keeps_what_the_login_left_flagged() {
    let (o, hits) = run(
        &partner("U Module", "Open: List of [Enum \"U Open\"];", "", DECIDE),
        DECIDED,
    );
    assert!(o.iter().all(|(_, x)| *x == Outcome::Pass), "{o:?}");
    assert_eq!(marks(&hits, "ReadsCache"), [ENTRY], "{hits:?}");
}

/// An app under test whose test `ReadsCache` runs `body` and `ReadsNothing` reads nothing, with `more` objects.
fn main_app(attr: &str, body: &str, more: &str) -> String {
    format!(
        "codeunit 60931 Inst {{ Subtype = Install; trigger OnInstallAppPerCompany() begin end; }}
        codeunit 60932 T {{ Subtype = Test;
            {attr} [Test] procedure ReadsCache() var C: Codeunit \"U Cache\"; R: Record URow; begin {body} end;
            [Test] procedure ReadsNothing() begin end;
            [MessageHandler] procedure MsgH(Msg: Text[1024]) var C: Codeunit \"U Cache\";
            begin if C.State() <> '{DECIDED}' then Error('state %1', C.State()); end; }}
        table 60933 URow {{ fields {{ field(1; K; Integer) {{ }} field(2; S; Text[50]) {{ }} }} keys {{ key(PK; K) {{ }} }}
            trigger OnInsert() var C: Codeunit \"U Cache\"; begin S := C.State(); end; }}
        {more}"
    )
}

/// Test code that checks what the OnInsert trigger of `URow` read.
const INSERTS: &str = "R.K := 1; R.Insert(true); if R.S <> 'No,No,Yes,0' then Error('state %1', R.S);";

// H4: the probe reads the cache from test code, from the OnInsert trigger of an Insert(true) (corpus-branch
// UlLoginUnchangedListTests.al:160) and from an OnCompanyOpenCompleted subscriber that runs after the login (:184): served,
// flagged.
#[test]
fn an_enum_list_cache_read_from_on_insert_and_session_open_keeps_what_the_login_left_flagged() {
    let open = "codeunit 60934 UOpen {
        [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpenCompleted', '', false, false)]
        local procedure Opened() var C: Codeunit \"U Cache\"; begin C.State(); end; }";
    let (o, hits) = run_main(&partner("U Module", "", "", DECIDE), &main_app("", INSERTS, open), None);
    assert!(o.iter().all(|(_, x)| *x == Outcome::Pass), "{o:?}");
    assert_eq!(marks(&hits, "ReadsCache"), [ENTRY], "{hits:?}");
}

// H4: a read in a handler function: the probe has none. Main's result, a refusal.
#[test]
fn an_enum_list_cache_read_in_a_handler_function_is_refused() {
    let main = main_app("[HandlerFunctions('MsgH')]", "Message('x');", "");
    let o = run_main(&partner("U Module", "", "", DECIDE), &main, None);
    refused(&o, "a handler function");
}

/// A test runner codeunit of the app under test that runs `on_run` and then codeunit `T`, and runs `before` in its
/// OnBeforeTestRun.
fn runner(on_run: &str, before: &str) -> String {
    format!(
        "codeunit 60935 URunner {{ Subtype = TestRunner;
            trigger OnRun() var C: Codeunit \"U Cache\"; begin {on_run} Codeunit.Run(60932); end;
            trigger OnBeforeTestRun(CodeunitId: Integer; CodeunitName: Text; FunctionName: Text; FunctionTestPermissions: TestPermissions): Boolean
            var C: Codeunit \"U Cache\"; begin {before} exit(true); end; }}"
    )
}

// H4: a read in one of the test runner's steps around a test: the probe has none. Main's result, a refusal.
#[test]
fn an_enum_list_cache_read_in_a_runner_step_is_refused() {
    let partner_app = partner("U Module", "", "", DECIDE);
    let before = runner("", "if FunctionName = 'ReadsCache' then C.State();");
    let o = run_main(&partner_app, &main_app("", "", &before), Some(60935));
    refused(&o, "a step of the test runner");
    // Without the read, the runner runs both tests.
    let (o, _) = run_main(&partner_app, &main_app("", "", &runner("", "")), Some(60935));
    assert!(o.iter().all(|(_, x)| *x == Outcome::Pass), "{o:?}");
}

// H4: a read in the runner's own OnRun before it runs the test codeunit, and in the test codeunit's OnRun trigger: the probe
// has neither. Main's result, a refusal of the codeunit, for the runner's OnRun; a refused OnRun of the test codeunit is a
// refused step, and its tests run after it, marked (ADR-083 decision 2).
#[test]
fn an_enum_list_cache_read_in_an_on_run_trigger_is_refused() {
    let partner_app = partner("U Module", "", "", DECIDE);
    let not_run = |(o, hits): OutcomesAndHits| {
        assert!(
            o.iter()
                .all(|(_, x)| matches!(x, Outcome::NotRun(r) if r.contains("a step of the test runner"))),
            "{o:?} {hits:?}"
        );
    };
    not_run(run_main(
        &partner_app,
        &main_app("", "", &runner("C.State();", "")),
        Some(60935),
    ));
    let own = main_app("", "", "").replace(
        "codeunit 60932 T { Subtype = Test;",
        "codeunit 60932 T { Subtype = Test; trigger OnRun() var C: Codeunit \"U Cache\"; begin C.State(); end;",
    );
    let (o, hits) = run_main(&partner_app, &own, None);
    assert!(o.iter().all(|(_, x)| *x == Outcome::Pass), "{o:?}");
    assert!(
        o.iter()
            .all(|(n, _)| hits.contains(&(n.clone(), vec!["ran-after-refused-step"]))),
        "{hits:?}"
    );
}
