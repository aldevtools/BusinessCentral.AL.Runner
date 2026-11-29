// The scans of production code stop at the first `#[cfg(test)]` of a file; a test module in a file of its own starts with one.
#[cfg(test)]
use super::app_outcomes_tests::{OutcomesAndHits, outcomes_and_hits_with};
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

/// The partner dependency app: its enum `U Module`, the cache `U Cache` (three Booleans, a List of [Enum `list`], a locked
/// Label and `extra` more globals), the table `ULog` a login subscriber may write, a setup-ask subscriber of codeunit 49 that
/// runs `ask` on the cache, and the login subscriber with body `login`.
fn partner(list: &str, extra: &str, ask: &str, login: &str) -> String {
    format!(
        "enum 60940 \"U Module\" {{ Extensible = false; value(0; None) {{ }} value(1; Retail) {{ }} }}
        table 60941 ULog {{ fields {{ field(1; K; Code[20]) {{ }} }} keys {{ key(PK; K) {{ }} }} }}
        codeunit 60942 \"U Cache\" {{ SingleInstance = true;
            var Resolving: Boolean; Filtered: Boolean; Decided: Boolean; Modules: List of [Enum \"{list}\"]; {extra}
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
    outcomes_and_hits_with(
        &[
            ("dep", &[], SYS),
            ("dep2", &["dep"], partner_app),
            ("main", &["dep2"], &tests(state)),
        ],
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
    assert_eq!(o[1].1, Outcome::Pass, "{o:?}");
    assert!(hits.iter().all(|(_, h)| h.is_empty()), "{hits:?}");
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

// Neighbor: the list's enum is of another app (the probe's enums are of the cache's own app): refused as on main.
#[test]
fn an_enum_list_of_another_apps_enum_keeps_the_read_refused() {
    let o = run(&partner("Sys Kind", "", "", "C.Decide();"), "No,No,Yes,0");
    refused(&o, "its global Modules is of a type other than");
}

// Neighbor: a global of another type next to the list (the probe's codeunits hold Booleans, the lists and a locked Label).
#[test]
fn an_integer_next_to_an_enum_list_keeps_the_read_refused() {
    let o = run(
        &partner("U Module", "Count: Integer;", "", "C.Decide();"),
        "No,No,Yes,0",
    );
    refused(&o, "its global Modules is of a type other than");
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
// the run): refused as on main.
#[test]
fn an_enum_list_of_an_extended_enum_keeps_the_read_refused() {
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
    refused(&o, "its global Modules is of a type other than");
}
