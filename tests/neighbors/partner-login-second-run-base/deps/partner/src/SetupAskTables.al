// The holder of ../../../partner-login-second-run's "PL Base Table Fill", here in a program with the Base Application: the
// ask for 9150 and the partner login both fill it, the first one wins (invented code).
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

codeunit 60906 "PL Table Asks"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Base: Codeunit "PL Base Table Fill";
    begin
        if TableId = 9150 then
            Base.Fill('ask');
    end;
}

codeunit 60907 "PL Table Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure Login()
    var
        Base: Codeunit "PL Base Table Fill";
    begin
        Base.Fill('login');
    end;
}
