// A partner dependency app of the neighbor (al-runner issue 9977, pre-login ask): it logs every Global Triggers setup ask; its OnAfterLogin subscriber changes nothing.
codeunit 72310 "NBP1 Log"
{
    SingleInstance = true;

    var
        Tables: List of [Integer];

    procedure Ask(TableId: Integer)
    begin
        Tables.Add(TableId);
    end;

    procedure First(): Integer
    begin
        if Tables.Count() = 0 then
            exit(0);
        exit(Tables.Get(1));
    end;
}

codeunit 72311 "NBP1 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure NoteAsk(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Log: Codeunit "NBP1 Log";
    begin
        Log.Ask(TableId);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', true, true)]
    local procedure OnLogin()
    begin
        if CompanyName() = '' then
            exit;
    end;
}
