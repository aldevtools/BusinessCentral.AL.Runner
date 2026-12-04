// Cell 4 (control): the setup answers off and reads nothing. Head runs the reader (the shape this pull request serves).

codeunit 60013 "NL Setup"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId = Database::"NL Asked Row" then
            OnDatabaseInsert := false;
    end;
}
