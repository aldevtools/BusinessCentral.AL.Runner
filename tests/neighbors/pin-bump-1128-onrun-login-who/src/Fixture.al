// The login writes one row per OnAfterLogin into "OL Login Row" and counts its calls in a SingleInstance codeunit. It
// reads table User Login, which the login code of System Application writes, so the runner raises the login through
// System Application's code. Test codeunit A's OnRun writes a row and commits: the later codeunits that read it start
// from what A's OnRun left (runner 130450). On BC 27 the session logs in once, before the first test
// (corpus LgnLoginChecklistTests.al:12-15, :139-141, :166-167).
table 53980 "OL Login Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; }
        field(2; "User Logins"; Integer) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 53981 "OL OnRun Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[10]) { }
    }

    keys
    {
        key(PK; Code) { Clustered = true; }
    }
}

codeunit 53980 "OL Login Calls"
{
    SingleInstance = true;

    var
        Calls: Integer;

    procedure Add()
    begin
        Calls += 1;
    end;

    procedure Get(): Integer
    begin
        exit(Calls);
    end;
}

codeunit 53981 "OL Login Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure AfterLogin()
    var
        Row: Record "OL Login Row";
        UserLogin: Record "User Login";
        LoginCalls: Codeunit "OL Login Calls";
    begin
        if CurrentClientType() <> ClientType::Web then
            exit;
        LoginCalls.Add();
        Row.Init();
        Row."User Logins" := UserLogin.Count();
        Row.Insert();
    end;
}

codeunit 53982 "OL Assert"
{
    procedure Equal(Expected: Integer; Actual: Integer; What: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected %2, got %3', What, Expected, Actual);
    end;

    // What a test of a codeunit after A sees: A's OnRun row, one login row and one login call.
    procedure OneLogin()
    var
        Row: Record "OL Login Row";
        OnRunRow: Record "OL OnRun Row";
        LoginCalls: Codeunit "OL Login Calls";
    begin
        Equal(1, OnRunRow.Count(), 'rows A''s OnRun left');
        Equal(1, Row.Count(), 'login rows');
        Equal(1, LoginCalls.Get(), 'login calls');
    end;
}

table 53984 "OL Open Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[10]) { }
    }

    keys
    {
        key(PK; Code) { Clustered = true; }
    }
}

// A Company Triggers subscriber of the app under test that writes when the session opens the company: no login is held.
codeunit 53983 "OL Company Open Writer"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure OnCompanyOpenCompleted()
    var
        Row: Record "OL Open Row";
    begin
        if Row.Get('OPEN') then
            exit;
        Row.Code := 'OPEN';
        Row.Insert();
    end;
}
