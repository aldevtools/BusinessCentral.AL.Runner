// Review of runner PR 10105, round 1, M1: session state the thaw of the held login writes besides the tables and the
// SingleInstance globals. The login reads "SR1 Setup", which the hub Disabled codeunit A fills after the held login ran:
// a login of a later codeunit's own would set GlobalLanguage and bind a subscriber the held login did not. The held
// session holds the same SingleInstance state either way ("SR1 Binder" holds an unbound and a bound instance alike); only
// the session language and the manual bindings differ. A test that reads either sees which login ran.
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

codeunit 52733 "SR1 Bound Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"SR1 Pub", 'OnPing', '', false, false)]
    local procedure Ping()
    begin
    end;
}
