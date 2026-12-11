// The writer sets a SingleInstance global.

codeunit 59909 "DS Single Writer"
{
    // Its OnRun sets a SingleInstance global before its write: what the setup subscribers read may differ from the start.
    Subtype = Test;

    trigger OnRun()
    var
        Row: Record "DS Quiet Row";
        Counter: Codeunit "DS Counter";
    begin
        if Confirm('go on?') then;
        Counter.Bump();
        Row.K := 'SINGLE';
        Row.Insert();
    end;

    [Test]
    procedure W5_SingleRunsAfterItsOnRun()
    begin
    end;
}

codeunit 59910 "DS Reader After Single"
{
    Subtype = Test;

    [Test]
    procedure R5_ReadsTheLogAfterASingleInstanceWriter()
    var
        Log: Record "DS Log";
    begin
        if not Log.IsEmpty() then
            Error('a log row is there');
    end;
}
