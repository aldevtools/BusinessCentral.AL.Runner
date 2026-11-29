// Partner app (publisher LS Partner Co), corpus PR 1662 cell D3 ("LT LA XA Bumped Cache"): its login subscriber writes
// LSP Tab, so the test session asks its setup in the login; LSP Bumped Cache gets +1 in that ask.
table 60970 "LSP Tab"
{
    fields { field(1; K; Integer) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 60971 "LSP Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure Login()
    var
        T: Record "LSP Tab";
    begin
        T.K := 1;
        T.Insert();
    end;
}

codeunit 60999 "LSP Bumped Cache"
{
    SingleInstance = true;
    var
        N: Integer;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId = Database::"LSP Tab" then
            N += 1;
    end;

    procedure Add10()
    begin
        N += 10;
    end;

    procedure Count(): Integer
    begin
        exit(N);
    end;
}
