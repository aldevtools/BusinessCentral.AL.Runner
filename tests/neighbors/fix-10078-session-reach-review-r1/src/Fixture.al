// Review of runner PR 10105, round 1, M1: session state the thaw of the held login writes besides the tables and the
// SingleInstance globals. The login reads "SR1 Setup", which the hub Disabled codeunits fill after the held login ran
// (it ran on an empty "SR1 Setup"): a login of a later codeunit's own would set GlobalLanguage, bind a subscriber or set
// WorkDate where the held login did not. The held session holds the same SingleInstance state either way ("SR1 Binder"
// holds an instance of "SR1 Bound Sub" bound or not); only the session language, the manual bindings or the work date
// differ. A test that reads one of them sees which login ran.
table 52730 "SR1 Setup"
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

// The login writes one row, so the hub's Disabled codeunit holds it (runner issue 10078).
table 52731 "SR1 Login Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

codeunit 52730 "SR1 Login Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure AfterLogin()
    var
        Setup: Record "SR1 Setup";
        UserLogin: Record "User Login";
        Row: Record "SR1 Login Row";
        Binder: Codeunit "SR1 Binder";
    begin
        if CurrentClientType() <> ClientType::Web then
            exit;
        if UserLogin.IsEmpty() then;
        Row.Insert();
        Binder.Init();
        if Setup.Get('LANG') then
            GlobalLanguage(1031);
        if Setup.Get('BIND') then
            Binder.Bind();
        if Setup.Get('DATE') then
            WorkDate(DMY2Date(1, 1, 2020));
    end;
}

codeunit 52731 "SR1 Binder"
{
    SingleInstance = true;

    var
        Sub: Codeunit "SR1 Bound Sub";

    procedure Init()
    begin
    end;

    procedure Bind()
    begin
        BindSubscription(Sub);
    end;
}

codeunit 52732 "SR1 Pub"
{
    procedure Raise()
    begin
        OnPing();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPing()
    begin
    end;
}

// Bound only by a login that found the 'BIND' row: then raising "SR1 Pub" fails.
codeunit 52733 "SR1 Bound Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"SR1 Pub", 'OnPing', '', false, false)]
    local procedure Ping()
    begin
        Error('bound by a later login');
    end;
}

// The setup rows a hub Disabled codeunit leaves: only `Code`. A later Codeunit-isolation codeunit reads them, so it
// starts from what the Disabled codeunits committed, in the hub session that holds the login.
codeunit 52734 "SR1 Lib"
{
    procedure Leave(Code: Code[10])
    var
        Setup: Record "SR1 Setup";
    begin
        Setup.DeleteAll();
        Setup.Code := Code;
        Setup.Insert();
        Commit();
    end;

    procedure Left(Code: Code[10])
    var
        Setup: Record "SR1 Setup";
    begin
        if not Setup.Get(Code) then
            Error('setup row %1 missing', Code);
        if Setup.Count() <> 1 then
            Error('setup rows');
    end;
}
