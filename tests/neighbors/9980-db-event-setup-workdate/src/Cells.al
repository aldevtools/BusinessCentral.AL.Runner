// The writer changes WorkDate.

codeunit 59913 "DS WorkDate Writer"
{
    // Its OnRun changes WorkDate before its write: session state the setup subscribers might read.
    Subtype = Test;

    trigger OnRun()
    var
        Row: Record "DS Quiet Row";
    begin
        if Confirm('go on?') then;
        WorkDate(20300101D);
        Row.K := 'WORKDATE';
        Row.Insert();
    end;

    [Test]
    procedure W7_WorkDateRunsAfterItsOnRun()
    begin
    end;
}

codeunit 59914 "DS Reader After WorkDate"
{
    Subtype = Test;

    [Test]
    procedure R7_ReadsTheLogAfterAWorkDateWriter()
    var
        Log: Record "DS Log";
    begin
        if not Log.IsEmpty() then
            Error('a log row is there');
    end;
}
