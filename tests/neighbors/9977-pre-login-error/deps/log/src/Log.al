// A partner dependency app of the neighbor (al-runner issue 9977, pre-login ask): it logs every Global Triggers setup ask; its OnAfterLogin subscriber changes nothing; its ask subscriber fails for User Personalization.
codeunit 72320 "NBP2 Log"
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

codeunit 72321 "NBP2 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure NoteAsk(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Log: Codeunit "NBP2 Log";
    begin
        if TableId = 2000000073 then
            Error('pre-login ask');
        Log.Ask(TableId);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', true, true)]
    local procedure OnLogin()
    begin
        if CompanyName() = '' then
            exit;
    end;
}
