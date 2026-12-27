table 78740 "PF Partial Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78741 "PF Opened Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78742 "PF Other Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }

codeunit 78740 "PF Quiet Session"
{
    trigger OnRun()
    begin
    end;
}

// No subscriber of the database events in this app: the full static reach of every codeunit is bounded.
codeunit 78741 "PF Open Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Opened()
    var
        R: Record "PF Opened Row";
    begin
        if CurrentClientType() = ClientType::Background then begin
            R.K := 'O';
            if R.Insert() then;
            if not NumberSequence.Exists('PF_OPEN') then
                NumberSequence.Insert('PF_OPEN');
            IsolatedStorage.Set('PF_OPEN', 'O');
        end;
    end;
}
