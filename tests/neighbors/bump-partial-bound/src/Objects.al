table 78700 "PB Partial Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78701 "PB Whole Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78702 "PB Opened Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78703 "PB Named Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }

// A company open can write "PB Named Row", on a branch no open of this run takes.
codeunit 78703 "PB Named Open Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Opened()
    var
        R: Record "PB Named Row";
    begin
        if SessionId() = -1 then begin
            R.K := 'N';
            if R.Insert() then;
        end;
    end;
}

// The setup enables no table of this app. The event subscriber writes through a RecordRef and takes a number, so the
// full static reach of every codeunit that writes a table holds both.
codeunit 78700 "PB Global Subscribers"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure OnInsert(RecRef: RecordRef)
    var
        Again: RecordRef;
        N: BigInteger;
    begin
        if NumberSequence.Exists('PB_EVENT') then
            N := NumberSequence.Next('PB_EVENT')
        else
            NumberSequence.Insert('PB_EVENT');
        if N > 1000 then begin
            Again.Open(RecRef.Number);
            Again.Insert();
        end;
    end;
}

codeunit 78701 "PB Quiet Session"
{
    trigger OnRun()
    begin
    end;
}

codeunit 78702 "PB Open Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Opened()
    var
        R: Record "PB Opened Row";
        Step: Record "PB Chain Step";
    begin
        if (CurrentClientType() = ClientType::Background) and Step.IsEmpty() then begin
            R.K := 'O';
            if R.Insert() then;
        end;
    end;
}

table 78704 "PB Undone Row" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78705 "PB Chain Step" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }

// One branch per session once a test wrote the first step: the session of the test starts two, the first of these leaves a row, a
// sequence and a key, and the second sleeps. al-runner does not serve that, so it undoes the open of the session of the test.
codeunit 78704 "PB Chain Open Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Opened()
    var
        Step: Record "PB Chain Step";
        R: Record "PB Undone Row";
        Steps: Integer;
        Id: Integer;
    begin
        Steps := Step.Count();
        if (Steps = 0) or (CurrentClientType() <> ClientType::Background) then
            exit;
        Step.K := Steps + 1;
        Step.Insert();
        Commit();
        case Steps of
            1:
                begin
                    if StartSession(Id, Codeunit::"PB Quiet Session") then;
                    if StartSession(Id, Codeunit::"PB Quiet Session") then;
                end;
            2:
                begin
                    R.K := 'U';
                    R.Insert();
                    NumberSequence.Insert('PB_UNDONE');
                    IsolatedStorage.Set('PB_UNDONE', 'U');
                end;
            3:
                Sleep(1);
        end;
    end;
}
