table 78800 "PE Partial Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78801 "PE Opened Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78802 "PE Event Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }

// The setup enables the database events for one table: the one the open of a started session writes. The event subscriber
// also writes through a RecordRef, so the full static reach of a codeunit that writes a table is not bounded.
codeunit 78800 "PE Global Subscribers"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId = Database::"PE Opened Row" then
            OnDatabaseInsert := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure OnInsert(RecRef: RecordRef)
    var
        E: Record "PE Event Row";
        Again: RecordRef;
    begin
        if RecRef.Number = Database::"PE Opened Row" then begin
            E.K := 'E';
            if E.Insert() then;
        end;
        if RecRef.Number = 1 then begin
            Again.Open(RecRef.Number);
            Again.Insert();
        end;
    end;
}

codeunit 78801 "PE Quiet Session"
{
    trigger OnRun()
    begin
    end;
}

codeunit 78802 "PE Open Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Opened()
    var
        R: Record "PE Opened Row";
    begin
        if CurrentClientType() = ClientType::Background then begin
            R.K := 'O';
            if R.Insert() then;
        end;
    end;
}
