// The scans of production code stop at the first `#[cfg(test)]` of a file; a test module in a file of its own starts with one.
#[cfg(test)]
use super::app_outcomes_tests::{OutcomesAndHits, outcomes_and_hits_with};
use super::*;

// The setup ask before the login (`pre_login_ask.rs`, assumption `pre-login-setup-ask`, corpus PR 1839 PreLoginAskTests.al
// :274-:283): the shape, its refusal, and one fact of the gate flipped.

/// System Application's login code (publisher Microsoft) and the platform's table the session start writes; the login code
/// reads the table, so the compile holds it (an object no code reaches stays an uncompiled shell).
const SYS: &str = "table 2000000073 \"User Personalization\" { fields { field(1; \"User SID\"; Guid) { } } keys { key(PK; \"User SID\") { } } }
    codeunit 150 \"System Initialization\" { procedure Raise() begin OnAfterLogin(); end;
        [IntegrationEvent(false, false, false)] procedure OnAfterLogin() begin end; }
    codeunit 151 \"System Initialization Impl.\" {
        [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpenCompleted', '', false, false)]
        local procedure InitCompany() var S: Codeunit \"System Initialization\"; U: Record \"User Personalization\";
        begin if U.IsEmpty() then; S.Raise(); end; }";

/// The partner dependency app: a log of every setup ask (`ask` is the setup subscriber's body before it logs) and, when
/// `login`, a login subscriber that changes nothing.
fn partner(ask: &str, login: bool) -> String {
    let login = if login {
        "[EventSubscriber(ObjectType::Codeunit, Codeunit::\"System Initialization\", 'OnAfterLogin', '', true, true)]
        local procedure OnLogin() begin if CompanyName() = '' then exit; end;"
    } else {
        ""
    };
    format!(
        "codeunit 60950 \"PA Log\" {{ SingleInstance = true; var Tables: List of [Integer];
            procedure Ask(TableId: Integer) begin Tables.Add(TableId); end;
            procedure First(): Integer begin if Tables.Count() = 0 then exit(0); exit(Tables.Get(1)); end; }}
        codeunit 60951 \"PA Subs\" {{
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Global Triggers\", 'GetDatabaseTableTriggerSetup', '', false, false)]
            local procedure NoteAsk(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
            var Log: Codeunit \"PA Log\"; begin {ask} Log.Ask(TableId); end;
            {login} }}"
    )
}

/// The app under test: install code (so the compile holds the login code) and a test that reads the first ask.
const TESTS: &str = "table 60960 PRow { fields { field(1; K; Integer) { } } keys { key(PK; K) { } } }
    codeunit 60961 Inst { Subtype = Install; trigger OnInstallAppPerCompany() begin end; }
    codeunit 60962 T { Subtype = Test;
        [Test] procedure FirstAsk() var Log: Codeunit \"PA Log\"; R: Record PRow;
        begin R.K := 1; R.Insert(); if Log.First() <> 2000000073 then Error('first %1', Log.First()); end; }";

fn run(ask: &str, login: bool) -> OutcomesAndHits {
    outcomes_and_hits_with(
        &[
            ("dep", &[], SYS),
            ("dep2", &["dep"], &partner(ask, login)),
            ("main", &["dep2"], TESTS),
        ],
        &[("dep", "Microsoft"), ("dep2", "Probe")],
        "T",
        TestIsolation::Codeunit,
    )
}

// The shape: the first ask of the session is the platform's write before the login, flagged with the entry.
#[test]
fn the_first_setup_ask_is_the_platform_write_before_the_login_flagged() {
    let (o, hits) = run("", true);
    assert_eq!(
        o.iter().map(|(_, x)| x.clone()).collect::<Vec<_>>(),
        [Outcome::Pass],
        "{o:?}"
    );
    assert_eq!(hits, [(o[0].0.clone(), vec!["pre-login-setup-ask"])], "{hits:?}");
}

// The refusal: a setup subscriber that fails in that ask (the probe measured none).
#[test]
fn a_setup_subscriber_that_fails_before_the_login_refuses_the_codeunit() {
    let (o, _) = run("if TableId = 2000000073 then Error('pre-login');", true);
    let refused = |x: &Outcome| matches!(x, Outcome::NotRun(r) if r.contains("the Global Triggers setup ask of the platform's write before OnCompanyOpen"));
    assert!(o.iter().all(|(_, x)| refused(x)), "{o:?}");
}

// A neighbor: no partner login subscriber runs; main's order, the first ask is the test's own write, no flag.
#[test]
fn without_a_partner_login_subscriber_the_first_ask_is_the_first_write() {
    let (o, hits) = run("", false);
    assert!(
        matches!(&o[0].1, Outcome::Fail(m) if m.contains("first 60960")),
        "{o:?}"
    );
    assert!(hits.is_empty(), "{hits:?}");
}

// NP Retail's shape (al-runner issue 9977): a partner dependency app's cache filled through its own wrapper of codeunit 49
// (cell W1 of corpus PR 1715, `login_wrapper_cache_tests.rs`). The ask before the login sets Checked, the login's insert
// event loads the rest: the login keeps it through `partner-login-wrapper-empty-cache`, whose cell measured the cache after
// that ask too (it answers the ask of any table), and the swap leaves no `pre-login-setup-ask` mark on its reads.
#[test]
fn a_wrapper_cache_checked_before_the_login_keeps_the_wrapper_entry_only() {
    use super::login_wrapper_cache_tests as w;
    let init = "local procedure InitCompany() var S: Codeunit \"System Initialization\"; begin S.Raise(); end; }";
    let read =
        "local procedure InitCompany() var S: Codeunit \"System Initialization\"; U: Record \"User Personalization\";
        begin if U.IsEmpty() then; S.Raise(); end; }";
    assert!(w::SYS.contains(init));
    let table = "table 2000000073 \"User Personalization\" { fields { field(1; \"User SID\"; Guid) { } } keys { key(PK; \"User SID\") { } } }";
    let sys = format!("{table}\n{}", w::SYS.replace(init, read));
    let (o, hits) = outcomes_and_hits_with(
        &[
            ("dep", &[], &sys),
            ("dep2", &["dep"], &w::partner(w::PASS_ON, w::WRITES)),
            ("main", &["dep2"], w::TESTS),
        ],
        &[("dep", "Microsoft"), ("dep2", "Probe")],
        "T",
        TestIsolation::Codeunit,
    );
    assert!(o.iter().all(|(_, x)| *x == Outcome::Pass), "{o:?}");
    assert_eq!(w::marks(&hits, "ReadsCache"), [w::ENTRY], "{hits:?}");
    assert!(w::marks(&hits, "ReadsNothing").is_empty(), "{hits:?}");
}

/// A partner dependency app whose setup-ask subscriber runs `ask` and whose login subscriber writes a row of its own table
/// (so that, in main's order, the first ask of the session is that write's).
fn writing_partner(ask: &str) -> String {
    format!(
        "table 60955 \"PA Row\" {{ fields {{ field(1; K; Integer) {{ }} }} keys {{ key(PK; K) {{ }} }} }}
        codeunit 60951 \"PA Subs\" {{
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Global Triggers\", 'GetDatabaseTableTriggerSetup', '', false, false)]
            local procedure NoteAsk(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
            {ask}
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"System Initialization\", 'OnAfterLogin', '', true, true)]
            local procedure OnLogin() var R: Record \"PA Row\";
            begin if CompanyName() = '' then exit; R.K := 1; if R.Insert() then; if R.Delete() then; end; }}"
    )
}

// NP Retail's Microsoft caches (al-runner issue 9977): Base Application's setup ask fills Change Log Management 423 and
// Server Setting Impl. 3703 in the ask of any table, so the ask before the login fills them. The login keeps them through
// main's entries (`partner-login-microsoft-cache`, `partner-login-memo-kept`), whose cells measured them after that ask
// too; their reads carry no `pre-login-setup-ask`.
#[test]
fn microsoft_caches_filled_before_the_login_keep_main_entries_only() {
    let ms = "codeunit 423 \"Change Log Management\" { SingleInstance = true;
            var ChangeLogSetupRead: Boolean; MonitorSensitiveFieldSetupRead: Boolean;
            procedure GetDatabaseTableTriggerSetup(TableID: Integer)
            begin if not ChangeLogSetupRead then ChangeLogSetupRead := true;
                if not MonitorSensitiveFieldSetupRead then MonitorSensitiveFieldSetupRead := true; end;
            procedure Read(): Boolean begin exit(ChangeLogSetupRead and MonitorSensitiveFieldSetupRead); end; }
        codeunit 3703 \"Server Setting Impl.\" { SingleInstance = true; var Enabled: Boolean; Loaded: Boolean;
            procedure Get(): Boolean begin if not Loaded then begin Loaded := true; Enabled := true; end; exit(Enabled); end; }
        codeunit 49 GlobalTriggerManagement {
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Global Triggers\", 'GetDatabaseTableTriggerSetup', '', false, false)]
            local procedure GetDatabaseTableTriggerSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
            var C: Codeunit \"Change Log Management\"; S: Codeunit \"Server Setting Impl.\";
            begin if S.Get() then; C.GetDatabaseTableTriggerSetup(TableId); end; }";
    let tests = "codeunit 60961 Inst { Subtype = Install; trigger OnInstallAppPerCompany() begin end; }
        codeunit 60962 T { Subtype = Test;
            [Test] procedure ReadsCaches() var C: Codeunit \"Change Log Management\"; S: Codeunit \"Server Setting Impl.\";
            begin if not C.Read() then Error('423'); if not S.Get() then Error('3703'); end;
            [Test] procedure ReadsNothing() begin end; }";
    let (o, hits) = outcomes_and_hits_with(
        &[
            ("dep", &[], &format!("{SYS}\n{ms}")),
            ("dep2", &["dep"], &writing_partner("begin end;")),
            ("main", &["dep2"], tests),
        ],
        &[("dep", "Microsoft"), ("dep2", "Probe")],
        "T",
        TestIsolation::Codeunit,
    );
    use super::login_wrapper_cache_tests::marks;
    assert!(o.iter().all(|(_, x)| *x == Outcome::Pass), "{o:?}");
    let mut read = marks(&hits, "ReadsCaches").to_vec();
    read.sort_unstable();
    assert_eq!(
        read,
        ["partner-login-memo-kept", "partner-login-microsoft-cache"],
        "{hits:?}"
    );
    assert!(marks(&hits, "ReadsNothing").is_empty(), "{hits:?}");
}

// A SingleInstance codeunit of the partner app that the ask before the login leaves holding a codeunit a call made, with
// its declared values (al-vm `LeftChange::declared_form`; NP Retail has one): its reads are marked with
// `clear-shared-codeunit` as after every other step (`Session::mark_declared_form`), not the whole session; nothing reads
// it after that ask here, so the test carries no mark.
#[test]
fn a_declared_form_codeunit_of_the_ask_marks_its_reads_only() {
    let holder = "codeunit 60956 \"PA Helper\" { var N: Integer; procedure Noop() begin end; }
        codeunit 60957 \"PA Holder\" { SingleInstance = true; var H: Codeunit \"PA Helper\"; procedure Touch() begin H.Noop(); end; }";
    let ask = "var Holder: Codeunit \"PA Holder\"; begin if TableId = 2000000073 then Holder.Touch(); end;";
    let tests = "codeunit 60961 Inst { Subtype = Install; trigger OnInstallAppPerCompany() begin end; }
        codeunit 60962 T { Subtype = Test; [Test] procedure ReadsNothing() begin end; }";
    let (o, hits) = outcomes_and_hits_with(
        &[
            ("dep", &[], SYS),
            ("dep2", &["dep"], &format!("{holder}\n{}", writing_partner(ask))),
            ("main", &["dep2"], tests),
        ],
        &[("dep", "Microsoft"), ("dep2", "Probe")],
        "T",
        TestIsolation::Codeunit,
    );
    assert!(o.iter().all(|(_, x)| *x == Outcome::Pass), "{o:?}");
    assert!(hits.is_empty(), "{hits:?}");
}
