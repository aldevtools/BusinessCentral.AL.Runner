// A partner dependency app of the neighbor (al-runner issue 9977, pre-login ask): it logs every Global Triggers setup ask; it has no login subscriber.
codeunit 72330 "NBP3 Log"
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

codeunit 72331 "NBP3 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure NoteAsk(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Log: Codeunit "NBP3 Log";
    begin
        Log.Ask(TableId);
    end;
}
