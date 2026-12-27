table 78860 "PU Partial Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78861 "PU Flag Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78862 "PU Branch Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78863 "PU Whole Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }

codeunit 78860 "PU Quiet Session"
{
    trigger OnRun()
    begin
    end;
}

codeunit 78861 "PU Open Subscriber"
{
    // It writes through a RecordRef when a flag row is there. It ran to its end in the session the test started, without
    // the flag: another session BC starts can find it.
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure WritesATableItDoesNotName()
    var
        Flag: Record "PU Flag Row";
        Branch: RecordRef;
    begin
        if CurrentClientType() <> ClientType::Background then
            exit;
        if Flag.IsEmpty() then
            exit;
        Branch.Open(Database::"PU Branch Row");
        if Branch.Insert() then;
    end;
}
