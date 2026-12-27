table 78830 "PS Partial Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78831 "PS Flag Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78832 "PS Named Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78833 "PS Other Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }

// The setup enables no table. The event subscriber writes through a RecordRef, so the full static reach of a codeunit that
// writes a table is not bounded, and what the partial codeunit leaves is measured on its own reach.
codeunit 78830 "PS Global Subscribers"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure OnInsert(RecRef: RecordRef)
    var
        Again: RecordRef;
    begin
        if RecRef.Number = 1 then begin
            Again.Open(RecRef.Number);
            Again.Insert();
        end;
    end;
}

codeunit 78831 "PS Quiet Session"
{
    trigger OnRun()
    begin
    end;
}

codeunit 78832 "PS Open Subscribers"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure TakesANumber()
    begin
        if CurrentClientType() = ClientType::Background then
            if not NumberSequence.Exists('PS_OPEN') then
                NumberSequence.Insert('PS_OPEN');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure SetsAKey()
    begin
        if CurrentClientType() = ClientType::Background then
            IsolatedStorage.Set('PS_OPEN', 'O');
    end;

    // It uses a file, which outlives the session, so its reach is not followed. It names every table it writes, and
    // writes one of them only when a flag row is there.
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure WritesBehindAFlag()
    var
        Flag: Record "PS Flag Row";
        Named: Record "PS Named Row";
    begin
        if CurrentClientType() <> ClientType::Background then
            exit;
        if File.Exists('ps-open.txt') then;
        if Flag.IsEmpty() then
            exit;
        Named.K := 'N';
        if Named.Insert() then;
    end;
}
