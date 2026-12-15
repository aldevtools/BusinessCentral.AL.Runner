// The login writes one row per OnAfterLogin into "BBL Login Row" and reads table User Login, which the login code of
// System Application writes, so the runner raises the login through System Application's code. The hub Disabled
// codeunit A holds the run's one login and leaves the login rows alone; the codeunits runner 130450 runs (G, G2) and a
// hub Function codeunit (H) then read that a login row exists.
table 52700 "BBL Login Row"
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

table 52701 "BBL Data"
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

codeunit 52700 "BBL Login Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure AfterLogin()
    var
        Row: Record "BBL Login Row";
        UserLogin: Record "User Login";
        Memo: Codeunit "BBL Memo";
    begin
        if CurrentClientType() <> ClientType::Web then
            exit;
        Row.Init();
        Row."User Logins" := UserLogin.Count();
        Row.Insert();
        Memo.Fill();
    end;
}

codeunit 52703 "BBL Memo"
{
    SingleInstance = true;

    var
        DataAtLogin: Integer;

    procedure Fill()
    var
        Data: Record "BBL Data";
    begin
        DataAtLogin := Data.Count();
    end;

    procedure Get(): Integer
    begin
        exit(DataAtLogin);
    end;
}

codeunit 52702 "BBL Assert"
{
    procedure Equal(Expected: Integer; Actual: Integer; What: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected %2, got %3', What, Expected, Actual);
    end;
}
