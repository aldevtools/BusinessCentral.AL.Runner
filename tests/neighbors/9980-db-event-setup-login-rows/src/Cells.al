// Cell 1: the setup answers off for the writer's table because a row the dependency app's login subscriber wrote is
// there. The run session refuses a test that reads that row; the scratch ask must not take the answer either.

codeunit 59993 "LR Setup"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Login: Record "LR Login Row";
    begin
        if TableId = Database::"LR Asked Row" then
            OnDatabaseInsert := Login.IsEmpty();
    end;
}
