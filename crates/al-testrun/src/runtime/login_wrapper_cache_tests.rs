// The scans of production code stop at the first `#[cfg(test)]` of a file; a test module in a file of its own starts with one.
#[cfg(test)]
use super::app_outcomes_tests::{OutcomesAndHits, outcomes_and_hits_with};
use super::*;

// A load-once cache of a partner dependency app that the app's login subscriber fills only through the app's own wrapper
// of codeunit 49 GlobalTriggerManagement's events, with an empty setup (`login_wrapper_cache.rs`; corpus PR 1571, cells
// L1 and G3 of LmLoginCacheTests.al; the wrapper probe, open corpus PR 1715, cell W1 of
// LwLoginWrapperTests.al). Each neighbor flips one fact of the gate.

/// System Application's login code (publisher Microsoft, as in `partner_login_tests.rs`), a stand-in of Base Application's
/// codeunit 49 GlobalTriggerManagement that passes the setup ask and the insert event on, and a setup subscriber that turns
/// on the insert event of every table, as Backup Management of Microsoft's test libraries does.
const SYS: &str = "codeunit 150 \"System Initialization\" { procedure Raise() begin OnAfterLogin(); end;
        [IntegrationEvent(false, false, false)] procedure OnAfterLogin() begin end; }
    codeunit 151 \"System Initialization Impl.\" {
        [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpenCompleted', '', false, false)]
        local procedure InitCompany() var S: Codeunit \"System Initialization\"; begin S.Raise(); end; }
    codeunit 49 GlobalTriggerManagement {
        [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Global Triggers\", 'GetDatabaseTableTriggerSetup', '', false, false)]
        local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
        begin OnAfterGetDatabaseTableTriggerSetup(TableId, OnDatabaseInsert, OnDatabaseModify, OnDatabaseDelete, OnDatabaseRename); end;
        [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Global Triggers\", 'OnDatabaseInsert', '', false, false)]
        local procedure Inserted(RecRef: RecordRef) begin OnAfterOnDatabaseInsert(RecRef); end;
        [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Global Triggers\", 'OnDatabaseModify', '', false, false)]
        local procedure Modified(RecRef: RecordRef) begin OnAfterOnDatabaseModify(RecRef); end;
        [IntegrationEvent(false, false)]
        procedure OnAfterGetDatabaseTableTriggerSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean) begin end;
        [IntegrationEvent(false, false)] procedure OnAfterOnDatabaseInsert(RecRef: RecordRef) begin end;
        [IntegrationEvent(false, false)] procedure OnAfterOnDatabaseModify(RecRef: RecordRef) begin end; }
    codeunit 130011 \"Backup Stand-in\" {
        [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Global Triggers\", 'GetDatabaseTableTriggerSetup', '', false, false)]
        local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
        begin OnDatabaseInsert := true; OnDatabaseModify := true; end; }";

/// The partner dependency app: the empty setup table `WSetup`, the subscription table `WSub`, the table `WLog` the login
/// subscriber writes, the wrapper `W Wrapper` (not SingleInstance, bound automatically) whose subscribers of codeunit 49's
/// events only raise its own events, and the cache `W Cache` of the shape of cell G3's Memo A (four Booleans, two
/// temporary records; the ask sets Checked and Activated, the first insert event sets Loaded and loads both temporary
/// records, the second one with the filter "Company Name" = ''). `wrapper` replaces the wrapper's setup subscriber body,
/// `login` is the login subscriber's body.
fn partner(wrapper: &str, login: &str) -> String {
    format!(
        "table 60920 WSetup {{ fields {{ field(1; \"Table Id\"; Integer) {{ }} }} keys {{ key(PK; \"Table Id\") {{ }} }} }}
        table 60921 WSub {{ fields {{ field(1; Code; Code[20]) {{ }} field(2; \"Company Name\"; Text[30]) {{ }} }} keys {{ key(PK; Code, \"Company Name\") {{ }} }} }}
        table 60922 WLog {{ fields {{ field(1; K; Code[20]) {{ }} }} keys {{ key(PK; K) {{ }} }} }}
        codeunit 60923 \"W Wrapper\" {{
            [EventSubscriber(ObjectType::Codeunit, Codeunit::GlobalTriggerManagement, 'OnAfterGetDatabaseTableTriggerSetup', '', true, true)]
            local procedure AfterSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
            begin {wrapper} end;
            [EventSubscriber(ObjectType::Codeunit, Codeunit::GlobalTriggerManagement, 'OnAfterOnDatabaseInsert', '', true, true)]
            local procedure AfterInsert(RecRef: RecordRef) begin OnWInsert(RecRef); end;
            [EventSubscriber(ObjectType::Codeunit, Codeunit::GlobalTriggerManagement, 'OnAfterOnDatabaseModify', '', true, true)]
            local procedure AfterModify(RecRef: RecordRef) begin OnWModify(RecRef); end;
            [IntegrationEvent(false, false)]
            procedure OnWSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean) begin end;
            [IntegrationEvent(false, false)] procedure OnWInsert(RecRef: RecordRef) begin end;
            [IntegrationEvent(false, false)] procedure OnWModify(RecRef: RecordRef) begin end; }}
        codeunit 60924 \"W Cache\" {{ SingleInstance = true;
            var TempSetup: Record WSetup temporary; TempSub: Record WSub temporary; Checked: Boolean; Activated: Boolean;
                Loaded: Boolean; Disabled: Boolean;
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"W Wrapper\", 'OnWSetup', '', true, false)]
            local procedure WSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
            var Setup: Record WSetup;
            begin
                if not Checked then begin Checked := true; Activated := not Setup.IsEmpty(); end;
                if not Activated then exit;
                if not Loaded then begin Loaded := true; Load(); end;
                if TempSetup.Get(TableId) then OnDatabaseInsert := true;
            end;
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"W Wrapper\", 'OnWInsert', '', true, false)]
            local procedure WInsert(RecRef: RecordRef)
            begin
                if Disabled then exit;
                if RecRef.IsTemporary() then exit;
                if not Loaded then begin Loaded := true; Load(); end;
                if not TempSetup.Get(RecRef.Number) then exit;
            end;
            local procedure Load() var Setup: Record WSetup; Sub: Record WSub;
            begin
                if TempSetup.FindFirst() then;
                TempSetup.DeleteAll();
                if Setup.FindSet() then repeat TempSetup := Setup; TempSetup.Insert(); until Setup.Next() = 0;
                Clear(TempSub);
                TempSub.SetFilter(\"Company Name\", '=%1', '');
                if Sub.FindSet() then repeat TempSub := Sub; TempSub.Insert(); until Sub.Next() = 0;
            end;
            procedure Touch() begin TempSetup.SetRange(\"Table Id\", 1); TempSetup.Reset(); end;
            procedure State(): Text
            begin
                exit(StrSubstNo('%1,%2,%3,%4;%5;%6;%7', Checked, Activated, Loaded, Disabled, TempSetup.Count(), TempSub.Count(), TempSub.GetFilters()));
            end; }}
        codeunit 60925 DepLogin {{
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"System Initialization\", 'OnAfterLogin', '', false, false)]
            local procedure L() {login} }}"
    )
}

/// The wrapper's setup subscriber as in cell W1 and NP Retail's wrapper: it only raises its own event.
const PASS_ON: &str = "OnWSetup(TableId, OnDatabaseInsert, OnDatabaseModify, OnDatabaseDelete, OnDatabaseRename);";

/// A row of `WLog` with a key of its own in each session (the install sessions raise the login too).
const WRITES: &str = "var G: Record WLog; begin G.K := Format(G.Count()); if G.Insert() then; end;";

/// The app under test: install code (so the compile holds the login code), a test that reads the cache as the login left it
/// in cells L1, G3 and W1, and one that reads nothing.
const TESTS: &str = "codeunit 60911 Inst { Subtype = Install; trigger OnInstallAppPerCompany() begin end; }
    codeunit 60912 T { Subtype = Test;
        [Test] procedure ReadsCache() var C: Codeunit \"W Cache\";
        begin if C.State() <> 'Yes,No,Yes,No;0;0;Company Name: ''''' then Error('state %1', C.State()); end;
        [Test] procedure ReadsNothing() begin end; }";

const ENTRY: &str = "partner-login-wrapper-empty-cache";

fn run(wrapper: &str, login: &str) -> OutcomesAndHits {
    outcomes_and_hits_with(
        &[
            ("dep", &[], SYS),
            ("dep2", &["dep"], &partner(wrapper, login)),
            ("main", &["dep2"], TESTS),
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

// Cells L1 and G3 (corpus PR 1571) and W1 (the wrapper probe): the test reads the four Booleans and both temporary records as
// the login left them, flagged with the entry.
#[test]
fn a_wrapper_cache_with_an_empty_setup_keeps_what_the_login_left_flagged() {
    let (o, hits) = run(PASS_ON, WRITES);
    assert!(o.iter().all(|(_, x)| *x == Outcome::Pass), "{o:?}");
    assert_eq!(marks(&hits, "ReadsCache"), [ENTRY], "{hits:?}");
    assert!(marks(&hits, "ReadsNothing").is_empty(), "{hits:?}");
}

// A neighbor: the wrapper's setup subscriber runs a statement before it hands the ask on (cell W1's wrapper only hands it
// on). The gate does not hold; the read is refused as on main (the row-write events fill the cache, so the memo entry's
// wider types are not measured for it: `login_value_types`), and the test that reads nothing passes.
#[test]
fn a_wrapper_that_does_more_than_hand_the_ask_on_keeps_the_read_refused() {
    let busy = format!("if TableId = 0 then exit; {PASS_ON}");
    let (o, hits) = run(&busy, WRITES);
    let refused =
        |x: &Outcome| matches!(x, Outcome::NotRun(r) if r.contains("its global TempSetup is of a type other than"));
    assert!(refused(&o[0].1), "{o:?}");
    // ADR-083 decision 1: the test after the refused one runs, flagged.
    assert_eq!(o[1].1, Outcome::Pass, "{o:?}");
    assert_eq!(hits, [(o[1].0.clone(), vec!["ran-after-refused-step"])], "{hits:?}");
}

// A neighbor (review round 1 of PR 9703): the login subscriber reads the cache before its write fills it. In the measured
// sessions where Microsoft's login code writes "User Login" first, BC loads the cache before any login subscriber runs,
// so that read would see it loaded; the runner never measured this read. The gate does not hold; the read is refused as
// on main.
#[test]
fn a_cache_read_in_the_login_before_its_fill_keeps_the_read_refused() {
    let peek = "var C: Codeunit \"W Cache\"; S: Text; G: Record WLog;
        begin S := C.State(); G.K := Format(G.Count()); if G.Insert() then; end;";
    let (o, hits) = run(PASS_ON, peek);
    let refused =
        |x: &Outcome| matches!(x, Outcome::NotRun(r) if r.contains("its global TempSetup is of a type other than"));
    assert!(refused(&o[0].1), "{o:?}");
    // ADR-083 decision 1: the test after the refused one runs, flagged.
    assert_eq!(o[1].1, Outcome::Pass, "{o:?}");
    assert_eq!(hits, [(o[1].0.clone(), vec!["ran-after-refused-step"])], "{hits:?}");
}

// A neighbor (review round 7 of PR 10503): the login subscriber sets a range on the cache's temporary record and resets it. The
// record is as it was; the write counter of its filters is not part of what the gate compares, so the read still passes.
#[test]
fn a_login_that_sets_and_resets_a_range_on_the_cache_leaves_it_unchanged() {
    let touch = "var C: Codeunit \"W Cache\"; G: Record WLog;
        begin G.K := Format(G.Count()); if G.Insert() then; C.Touch(); end;";
    let (o, hits) = run(PASS_ON, touch);
    assert!(o.iter().all(|(_, x)| *x == Outcome::Pass), "{o:?}");
    assert_eq!(marks(&hits, "ReadsCache"), [ENTRY], "{hits:?}");
}
