// Cell 3: the setup reads a table the app's install code writes, and that install code cannot run here (a Confirm
// with no handler stops it). The run session refuses or flags a test that touches that table; the scratch ask must
// not take the answer as a clean one either.

table 60003 "SI Install Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 60003 "SI Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Row: Record "SI Install Row";
    begin
        Row.K := 'INSTALL';
        Row.Insert();
        if Confirm('install?') then;
    end;
}

codeunit 60004 "SI Setup"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Row: Record "SI Install Row";
    begin
        if TableId = Database::"SI Asked Row" then
            OnDatabaseInsert := not Row.IsEmpty();
    end;
}
