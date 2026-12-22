// Review of al-runner PR 10241, finding H2: a test codeunit refused in its OnRun trigger (a Confirm outside a test method)
// before it inserts into "SI Asked Row". A GetDatabaseTableTriggerSetup subscriber answers for that table; a Global
// Triggers OnDatabaseInsert subscriber writes "SI Log" for every insert it is raised for. The reader after the writer
// reads the log. Main: the reader is not run (the writer's reach includes the log subscriber).

table 60000 "SI Asked Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 60001 "SI Log"
{
    fields { field(1; K; Integer) { AutoIncrement = true; } field(2; TableNo; Integer) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 60000 "SI Log Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure LogInsert(RecRef: RecordRef)
    var
        Log: Record "SI Log";
    begin
        if RecRef.Number = Database::"SI Log" then
            exit;
        Log.TableNo := RecRef.Number;
        Log.Insert();
    end;
}

codeunit 60001 "SI Writer"
{
    Subtype = Test;

    trigger OnRun()
    var
        Row: Record "SI Asked Row";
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

codeunit 60002 "SI Reader"
{
    Subtype = Test;

    [Test]
    procedure R3_ReadsTheLogAfterASetupMadeFromSkippedInstallRows()
    var
        Log: Record "SI Log";
    begin
        if not Log.IsEmpty() then
            Error('a log row is there');
    end;
}
