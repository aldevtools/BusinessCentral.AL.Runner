table 78770 "PO Opened Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78771 "PO Other Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }

codeunit 78770 "PO Quiet Session"
{
    trigger OnRun()
    begin
    end;
}

// The OnRun trigger writes its global, so its own reach is not measured: its static reach counts.
codeunit 78771 "PO Kept"
{
    SingleInstance = true;

    var
        Runs: Integer;

    procedure Count(): Integer
    begin
        Runs += 1;
        exit(Runs);
    end;
}

codeunit 78772 "PO Open Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Opened()
    var
        R: Record "PO Opened Row";
    begin
        if CurrentClientType() = ClientType::Background then begin
            R.K := 'O';
            if R.Insert() then;
            if not NumberSequence.Exists('PO_OPEN') then
                NumberSequence.Insert('PO_OPEN');
            IsolatedStorage.Set('PO_OPEN', 'O');
        end;
    end;
}
