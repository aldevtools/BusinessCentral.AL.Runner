// The setup subscriber fills a SingleInstance cache while it is asked (Common.al "DS Setup Cache").

codeunit 59901 "DS Quiet Writer"
{
    // Its OnRun writes a table whose setup enables no database event; the ask writes the cache's global.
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
    procedure R1_ReadsTheLogAfterACachingQuietWriter()
    var
        Log: Record "DS Log";
    begin
        if not Log.IsEmpty() then
            Error('a log row is there');
    end;
}

codeunit 59905 "DS Enabled Writer"
{
    // Its OnRun writes a table whose setup enables OnDatabaseInsert, with the same cache write.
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
    Subtype = Test;

    [Test]
    procedure R3_ReadsTheLogAfterACachingEnabledWriter()
    var
        Log: Record "DS Log";
    begin
        if not Log.IsEmpty() then
            Error('a log row is there');
    end;
}
