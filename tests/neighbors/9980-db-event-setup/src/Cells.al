// al-runner issue 9980: a test codeunit refused in its OnRun trigger (a Confirm outside a test method, the shape of
// "LT DO Confirm", corpus PR 1783) whose OnRun writes a table. A Global Triggers OnDatabaseInsert subscriber writes
// "DS Log" on every insert it is raised for. BC raises it only for a table GetDatabaseTableTriggerSetup enabled
// (record/TestTriggerDispatchOrder.al:125-165). Each writer is followed by one reader of "DS Log".

table 59900 "DS Quiet Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59901 "DS Enabled Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59902 "DS Setup"
{
    fields { field(1; K; Code[20]) { } field(2; Enable; Boolean) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59903 "DS Log"
{
    fields { field(1; K; Integer) { AutoIncrement = true; } field(2; TableNo; Integer) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 59900 "DS Subscribers"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure EnableDatabaseTableTriggers(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Setup: Record "DS Setup";
    begin
        if TableId = Database::"DS Enabled Row" then
            OnDatabaseInsert := true;
        if TableId = Database::"DS Setup" then
            if Setup.Get('ON') then
                OnDatabaseInsert := Setup.Enable;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure LogInsert(RecRef: RecordRef)
    var
        Log: Record "DS Log";
    begin
        if RecRef.Number = Database::"DS Log" then
            exit;
        Log.TableNo := RecRef.Number;
        Log.Insert();
    end;
}

codeunit 59901 "DS Quiet Writer"
{
    // Its OnRun writes a table whose setup enables no database event: what it can leave is that table's rows.
    Subtype = Test;

    trigger OnRun()
    var
        Row: Record "DS Quiet Row";
    begin
        if Confirm('go on?') then;
        Row.K := 'ONRUN';
        Row.Insert();
    end;

    [Test]
    procedure W1_QuietRunsAfterItsOnRun()
    begin
    end;
}

codeunit 59902 "DS Reader After Quiet"
{
    // Reads the log the database event subscriber writes: the quiet writer cannot have raised it.
    Subtype = Test;

    [Test]
    procedure R1_ReadsTheLogAfterAQuietWriter()
    var
        Log: Record "DS Log";
    begin
        if not Log.IsEmpty() then
            Error('a log row is there');
    end;
}

codeunit 59903 "DS Setup Writer"
{
    // Its OnRun writes "DS Setup", which the setup subscriber reads: the session's answer may not be BC's.
    Subtype = Test;

    trigger OnRun()
    var
        Setup: Record "DS Setup";
    begin
        if Confirm('go on?') then;
        Setup.K := 'ON';
        Setup.Enable := true;
        Setup.Insert();
    end;

    [Test]
    procedure W2_SetupRunsAfterItsOnRun()
    begin
    end;
}

codeunit 59904 "DS Reader After Setup"
{
    // Reads the log after the writer of the table the setup subscriber reads.
    Subtype = Test;

    [Test]
    procedure R2_ReadsTheLogAfterASetupWriter()
    var
        Log: Record "DS Log";
    begin
        if not Log.IsEmpty() then
            Error('a log row is there');
    end;
}

codeunit 59905 "DS Enabled Writer"
{
    // Its OnRun writes a table whose setup enables OnDatabaseInsert: the subscriber's writes can be left.
    Subtype = Test;

    trigger OnRun()
    var
        Row: Record "DS Enabled Row";
    begin
        if Confirm('go on?') then;
        Row.K := 'ONRUN';
        Row.Insert();
    end;

    [Test]
    procedure W3_EnabledRunsAfterItsOnRun()
    begin
    end;
}

codeunit 59906 "DS Reader After Enabled"
{
    // Reads the log after a writer whose table raises the database event.
    Subtype = Test;

    [Test]
    procedure R3_ReadsTheLogAfterAnEnabledWriter()
    var
        Log: Record "DS Log";
    begin
        if not Log.IsEmpty() then
            Error('a log row is there');
    end;
}

codeunit 59907 "DS Reader Quiet Row"
{
    // Reads the quiet writer's own table: what it left there is not known on both binaries.
    Subtype = Test;

    [Test]
    procedure R4_ReadsTheQuietWritersTable()
    var
        Row: Record "DS Quiet Row";
    begin
        if Row.Get('ONRUN') then;
    end;
}
