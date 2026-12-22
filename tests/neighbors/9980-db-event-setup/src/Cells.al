// Writers whose database events the setup asked at their start leaves off, then the shapes that keep main's count.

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

codeunit 59917 "DS Seq OnRun Writer"
{
    // Its OnRun takes a number sequence and writes a quiet table: the setup ask makes no storage call for that table.
    Subtype = Test;

    trigger OnRun()
    var
        Row: Record "DS Quiet Row";
    begin
        if not NumberSequence.Exists('DSSEQ2') then
            NumberSequence.Insert('DSSEQ2', 1, 1);
        if Confirm('go on?') then;
        Row.K := 'SEQONRUN';
        Row.Insert();
    end;

    [Test]
    procedure W9_SeqOnRunRunsAfterItsOnRun()
    begin
    end;
}

codeunit 59918 "DS Reader After Seq OnRun"
{
    Subtype = Test;

    [Test]
    procedure R9_ReadsTheLogAfterASeqOnRunWriter()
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
