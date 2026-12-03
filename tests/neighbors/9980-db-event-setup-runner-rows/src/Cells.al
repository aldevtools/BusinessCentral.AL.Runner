// Under Microsoft's runner 130450, which reads its tests from "Test Method Line" rows: al-runner writes those rows and
// the "AL Test Suite" row for every codeunit, so the run of a stopped writer changed them too.

codeunit 59901 "DS Quiet Writer"
{
    // Its OnRun writes a table whose setup enables no database event; the runner's rows changed in its run as well.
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
    Subtype = Test;

    [Test]
    procedure R1_ReadsTheLogAfterAQuietWriterUnderTheRowRunner()
    var
        Log: Record "DS Log";
    begin
        if not Log.IsEmpty() then
            Error('a log row is there');
    end;
}

codeunit 59903 "DS Rows Writer"
{
    // Its own OnRun writes the runner's "Test Method Line" rows: refused as on main (al_runner.rs Steps::rows_touched,
    // ADR-066 decision 4), so R2 and R3 after it stay not run.
    Subtype = Test;

    trigger OnRun()
    var
        Row: Record "DS Quiet Row";
        Line: Record "Test Method Line";
    begin
        Line.ModifyAll(Run, true);
        if Confirm('go on?') then;
        Row.K := 'ROWS';
        Row.Insert();
    end;

    [Test]
    procedure W2_RowsRunsAfterItsOnRun()
    begin
    end;
}

codeunit 59904 "DS Reader After Rows"
{
    Subtype = Test;

    [Test]
    procedure R2_ReadsTheLogAfterARunnerRowsWriter()
    var
        Log: Record "DS Log";
    begin
        if not Log.IsEmpty() then
            Error('a log row is there');
    end;
}

codeunit 59907 "DS Reader Test Method Line"
{
    // Reads the runner's rows after both writers.
    Subtype = Test;

    [Test]
    procedure R3_ReadsTheRunnersRows()
    var
        Line: Record "Test Method Line";
    begin
        if Line.IsEmpty() then;
    end;
}
