// The holders of ../../../../partner-login-second-run/deps/partner/src/SetupAskTables.al, here in a program with the Base
// Application: an ask for one table and the partner login both fill a holder, the first one wins (invented code).
table 60900 "PL Other"
{
    fields { field(1; No; Code[20]) { } }
}

codeunit 60904 "PL Base Table Fill"
{
    SingleInstance = true;

    var
        Value: Text;
        O: Record "PL Other";

    procedure Fill(NewValue: Text)
    begin
        if Value = '' then
            Value := NewValue;
    end;

    procedure Get(): Text
    begin
        exit(Value);
    end;
}

codeunit 60908 "PL User Table Fill"
{
    SingleInstance = true;

    var
        Value: Text;
        O: Record "PL Other";

    procedure Fill(NewValue: Text)
    begin
        if Value = '' then
            Value := NewValue;
    end;

    procedure Get(): Text
    begin
        exit(Value);
    end;
}

codeunit 60905 "PL Job Queue Table Fill"
{
    SingleInstance = true;

    var
        Value: Text;
        O: Record "PL Other";

    procedure Fill(NewValue: Text)
    begin
        if Value = '' then
            Value := NewValue;
    end;

    procedure Get(): Text
    begin
        exit(Value);
    end;
}

// Every table asked about, in order, as it was when the login ran.
codeunit 60909 "PL Ask Log"
{
    SingleInstance = true;

    var
        Asked: Text;
        AtLogin: Text;
        O: Record "PL Other";

    procedure Add(TableId: Integer)
    begin
        Asked += Format(TableId, 0, 9) + ' ';
    end;

    procedure Keep()
    begin
        AtLogin := 'asked ' + Asked;
    end;

    procedure Get(): Text
    begin
        exit(AtLogin);
    end;
}

codeunit 60906 "PL Table Asks"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Base: Codeunit "PL Base Table Fill";
        UserTable: Codeunit "PL User Table Fill";
        JobQueue: Codeunit "PL Job Queue Table Fill";
        Log: Codeunit "PL Ask Log";
    begin
        // The test runner writes its own tables after the login.
        if not (TableId in [130400 .. 130499]) then
            Log.Add(TableId);
        if TableId = 9150 then
            Base.Fill('ask');
        if TableId = 2000000073 then
            UserTable.Fill('ask');
        if TableId = 472 then
            JobQueue.Fill('ask');
    end;
}

codeunit 60907 "PL Table Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure Login()
    var
        Base: Codeunit "PL Base Table Fill";
        UserTable: Codeunit "PL User Table Fill";
        JobQueue: Codeunit "PL Job Queue Table Fill";
        Log: Codeunit "PL Ask Log";
    begin
        Log.Keep();
        Base.Fill('login');
        UserTable.Fill('login');
        JobQueue.Fill('login');
    end;
}
