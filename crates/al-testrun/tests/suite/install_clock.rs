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
    fields { field(1; Id; Integer) { } field(2; Login; DateTime) { } field(3; "Login Time"; Time) { } field(4; "Last Active"; DateTime) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50211 "IK Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var Seen: Record "IK Seen"; ActiveSession: Record "Active Session"; OwnSession: Record Session; Instance: Record "Server Instance";
    begin
        ActiveSession.Get(ServiceInstanceId(), SessionId());
        OwnSession.Get(SessionId());
        Instance.Get(ServiceInstanceId());
        Seen.Login := ActiveSession."Login Datetime";
        Seen."Login Time" := OwnSession."Login Time";
        Seen."Last Active" := Instance."Last Active";
        Seen.Insert();
        Sleep(WAIT);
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
        if ActiveSession."Login Datetime" - Seen.Login < 3600000 then
            Error('%1 after %2', ActiveSession."Login Datetime", Seen.Login);
    end;

    [Test]
    procedure ReadSession()
    var Seen: Record "IK Seen"; OwnSession: Record Session;
    begin
        Seen.Get(0);
        OwnSession.Get(SessionId());
        if OwnSession."Login Time" - Seen."Login Time" < 3600000 then
            Error('%1 after %2', OwnSession."Login Time", Seen."Login Time");
    end;

    [Test]
    procedure ReadServerInstance()
    var Seen: Record "IK Seen"; Instance: Record "Server Instance";
    begin
        Seen.Get(0);
        Instance.Get(ServiceInstanceId());
        if Instance."Last Active" - Seen."Last Active" < 3600000 then
            Error('%1 after %2', Instance."Last Active", Seen."Last Active");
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
    procedure ReadNoLogin()
    var Seen: Record "IK Seen";
    begin
        Seen.Get(0);
        if Seen.Count() <> 1 then
            Error('%1 rows', Seen.Count());
    end;
}
"#;

/// The platform tables that show a login, as the System app declares them.
const PLATFORM: &str = r#"
table 2000000009 Session
{
    fields { field(1; "Connection ID"; Integer) { } field(2; "User ID"; Text[132]) { } field(3; "My Session"; Boolean) { }
        field(5; "Login Time"; Time) { } field(6; "Login Date"; Date) { } field(16; "Database Name"; Text[128]) { }
        field(17; "Application Name"; Text[80]) { } field(18; "Login Type"; Option) { OptionMembers = ,,"Username and Password"; }
        field(19; "Host Name"; Text[250]) { } }
    keys { key(PK; "Connection ID") { } }
}
table 2000000110 "Active Session"
{
    fields { field(1; "User SID"; Guid) { } field(2; "Server Instance ID"; Integer) { } field(3; "Session ID"; Integer) { }
        field(4; "Server Computer Name"; Text[250]) { } field(5; "Server Instance Name"; Text[250]) { }
        field(6; "User ID"; Text[132]) { } field(7; "Client Type"; Option) { OptionMembers = "Windows Client",,,,,Background,,"Web Client"; }
        field(9; "Login Datetime"; DateTime) { } field(10; "Database Name"; Text[250]) { } field(11; "Session Unique ID"; Guid) { } }
    keys { key(PK; "Server Instance ID", "Session ID") { } }
}
table 2000000112 "Server Instance"
{
    fields { field(1; "Server Instance ID"; Integer) { } field(2; "Service Name"; Text[250]) { }
        field(3; "Server Computer Name"; Text[250]) { } field(4; "Last Active"; DateTime) { }
        field(5; "Server Instance Name"; Text[250]) { } field(6; "Server Port"; Integer) { }
        field(7; "Management Port"; Integer) { } field(8; Status; Option) { OptionMembers = Started,Stopped; }
        field(9; "Last Tenant Config Version"; BigInteger) { } }
    keys { key(PK; "Server Instance ID") { } }
}
"#;

/// Per test its outcome and whether it carries the mark, over install code that sleeps for `wait` milliseconds.
fn run(wait: i64) -> Vec<(String, Outcome, bool)> {
    let apps = vec![AppSource {
        id: "11111111-1111-1111-1111-111111111041".into(),
        name: "IK".into(),
        dependencies: Vec::new(),
        files: vec![("f.al".into(), format!("{PLATFORM}{}", SRC.replace("WAIT", &wait.to_string())))],
    }];
    let kinds = vec![al_sema::AppKind::Workspace];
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
