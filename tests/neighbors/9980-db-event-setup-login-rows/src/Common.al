// Review of al-runner PR 10241, finding H2: a test codeunit refused in its OnRun trigger (a Confirm outside a test method)
// before it inserts into "LR Asked Row". A GetDatabaseTableTriggerSetup subscriber answers for that table; a Global
// Triggers OnDatabaseInsert subscriber writes "LR Log" for every insert it is raised for. The reader after the writer
// reads the log. Main: the reader is not run (the writer's reach includes the log subscriber).

table 59990 "LR Asked Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59991 "LR Log"
{
    fields { field(1; K; Integer) { AutoIncrement = true; } field(2; TableNo; Integer) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 59990 "LR Log Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure LogInsert(RecRef: RecordRef)
    var
        Log: Record "LR Log";
    begin
        if RecRef.Number = Database::"LR Log" then
            exit;
        Log.TableNo := RecRef.Number;
        Log.Insert();
    end;
}

codeunit 59991 "LR Writer"
{
    Subtype = Test;

    trigger OnRun()
    var
        Row: Record "LR Asked Row";
    begin
        if Confirm('go on?') then;
        Row.K := 'ONRUN';
        Row.Insert();
    end;

    [Test]
    procedure W_RunsAfterItsOnRun()
    begin
    end;
}

codeunit 59992 "LR Reader"
{
    Subtype = Test;

    [Test]
    procedure R1_ReadsTheLogAfterASetupMadeFromLoginRows()
    var
        Log: Record "LR Log";
    begin
        if not Log.IsEmpty() then
            Error('a log row is there');
    end;
}
