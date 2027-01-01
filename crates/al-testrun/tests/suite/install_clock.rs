//! The mark of the login of install code (assumption `install-logs-in-before-tests`, ADR-045 amendment 2026-12-24) on the
//! tables that show a login, and on the stamps of install rows. The corpus reads neither of them after install code that
//! ran longer than its lead.

use al_builtins::assumptions::Assumption;
use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::CorpusRuntime;

const SRC: &str = r#"
table 50210 "IK Seen"
{
    fields { field(1; Id; Integer) { } field(2; Login; DateTime) { } field(3; "Login Time"; Time) { } field(4; "Last Active"; DateTime) { }
        field(5; "Ended At"; DateTime) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50211 "IK Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var Seen: Record "IK Seen"; ActiveSession: Record "Active Session"; OwnSession: Record Session; Instance: Record "Server Instance";
    begin
        ActiveSession.FindFirst();
        OwnSession.FindFirst();
        Instance.Get(ServiceInstanceId());
        Seen.Login := ActiveSession."Login Datetime";
        Seen."Login Time" := OwnSession."Login Time";
        Seen."Last Active" := Instance."Last Active";
        Sleep(WAIT);
        Seen."Ended At" := CurrentDateTime();
        Seen.Insert();
    end;
}

codeunit 50212 "IK Tests"
{
    Subtype = Test;

    [Test]
    procedure ReadActiveSession()
    var Seen: Record "IK Seen"; ActiveSession: Record "Active Session";
    begin
        Seen.Get(0);
        ActiveSession.Get(ServiceInstanceId(), SessionId());
        if (ActiveSession."Login Datetime" < Seen."Ended At") or (Seen.Login > Seen."Ended At") then
            Error('login %1, install code from %2 to %3', ActiveSession."Login Datetime", Seen.Login, Seen."Ended At");
    end;

    [Test]
    procedure ReadSession()
    var Seen: Record "IK Seen"; OwnSession: Record Session;
    begin
        Seen.Get(0);
        OwnSession.Get(SessionId());
        if (OwnSession."Login Time" < DT2Time(Seen."Ended At")) or (Seen."Login Time" > DT2Time(Seen."Ended At")) then
            Error('login %1, install code from %2 to %3', OwnSession."Login Time", Seen."Login Time", Seen."Ended At");
    end;

    [Test]
    procedure ReadServerInstance()
    var Seen: Record "IK Seen"; Instance: Record "Server Instance";
    begin
        Seen.Get(0);
        Instance.Get(ServiceInstanceId());
        if (Instance."Last Active" < Seen."Ended At") or (Seen."Last Active" > Seen."Ended At") then
            Error('active %1, install code from %2 to %3', Instance."Last Active", Seen."Last Active", Seen."Ended At");
    end;

    [Test]
    procedure ReadStampAfterAModify()
    var Seen: Record "IK Seen"; TempSeen: Record "IK Seen" temporary;
    begin
        Seen.Get(0);
        Seen.Modify();
        TempSeen := Seen;
        if CurrentDateTime() - TempSeen.SystemCreatedAt < 0 then
            Error('created %1', TempSeen.SystemCreatedAt);
    end;

    [Test]
    procedure ReadStampLead()
    var Seen: Record "IK Seen"; ActiveSession: Record "Active Session"; Lead: Duration;
    begin
        Seen.Get(0);
        ActiveSession.Get(ServiceInstanceId(), SessionId());
        Lead := ActiveSession."Login Datetime" - Seen.SystemCreatedAt;
        if (Lead < LEAST_LEAD) or (Lead > 60 * 60 * 1000) then
            Error('the test session logged in %1 after the install row was written', Lead);
    end;

    [Test]
    procedure ReadNoLogin()
    var Seen: Record "IK Seen";
    begin
        Seen.Get(0);
        if Seen.Count() <> 1 then
            Error('%1 rows', Seen.Count());
    end;
}
"#;

/// Per test its outcome and whether it carries the mark, over install code that sleeps for `wait` milliseconds. The tables
/// that show a login come from the System app.
fn run(wait: i64) -> Vec<(String, Outcome, bool)> {
    let system = al_deps::package::read_package(&std::fs::read(al_testfiles::system_app()).unwrap())
        .expect("System.app reads")
        .1;
    let platform = al_sema::workspace::PLATFORM_APP_ID;
    let app = |id: &str, name: &str, dependencies: &[&str], files| AppSource {
        id: id.into(),
        name: name.into(),
        dependencies: dependencies.iter().map(|d| d.to_string()).collect(),
        files,
    };
    // The first login of install code is 1 hour before the session of the tests was made. A longer install run moves that
    // session by whole hours, so the lead is then what is left of the hour.
    let least_lead = if wait < 60_000 { 59 * 60_000 } else { 1 };
    let src = SRC.replace("WAIT", &wait.to_string());
    let own = vec![("main.al".into(), src.replace("LEAST_LEAD", &least_lead.to_string()))];
    let apps = vec![
        app("main", "IK", &[platform], own),
        app(platform, "System", &[], system),
    ];
    let kinds = vec![al_sema::AppKind::Workspace, al_sema::AppKind::Dependency];
    let rt = CorpusRuntime::run_for_apps(apps, kinds, &[], &Default::default(), None, Default::default());
    let marked = |ids: &[Assumption]| ids.contains(&Assumption::InstallLogsInBeforeTests);
    (rt.results().iter())
        .map(|r| (r.test.clone(), r.outcome.clone(), marked(&r.assumptions)))
        .collect()
}

#[test]
fn a_read_of_a_login_that_moved_and_of_an_install_stamp_carries_the_mark() {
    let expected = |logins: bool| {
        [
            ("ReadActiveSession", logins),
            ("ReadSession", logins),
            ("ReadServerInstance", logins),
            ("ReadStampAfterAModify", true),
            ("ReadStampLead", true),
            ("ReadNoLogin", false),
        ]
        .map(|(name, marked)| (name.to_string(), Outcome::Pass, marked))
        .to_vec()
    };
    // The install code ends inside its lead: the tests log in where their session was made.
    assert_eq!(run(1), expected(false), "inside the lead");
    // 90 minutes: the login of the tests moves.
    assert_eq!(run(90 * 60_000), expected(true), "longer than the lead");
}
