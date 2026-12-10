// The setup subscriber reads the table the writer writes.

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
