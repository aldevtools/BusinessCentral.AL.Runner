// Holders that an ask for one table and the partner login both fill, the first one wins (invented code). BC asks before the
// login runs, about the tables its installed Microsoft apps write there: 9150 only with the Base Application, 2000000073
// and 9008 also with the System Application alone. This program has no Base Application. A record global makes each change
// one the first run refuses.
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

codeunit 60905 "PL Short List Fill"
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

codeunit 60906 "PL Table Asks"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Base: Codeunit "PL Base Table Fill";
        Short: Codeunit "PL Short List Fill";
        UserTable: Codeunit "PL User Table Fill";
    begin
        if TableId = 9150 then
            Base.Fill('ask');
        if TableId = 9008 then
            Short.Fill('ask');
        if TableId = 2000000073 then
            UserTable.Fill('ask');
    end;
}

codeunit 60907 "PL Table Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure Login()
    var
        Base: Codeunit "PL Base Table Fill";
        Short: Codeunit "PL Short List Fill";
        UserTable: Codeunit "PL User Table Fill";
    begin
        Base.Fill('login');
        Short.Fill('login');
        UserTable.Fill('login');
    end;
}
