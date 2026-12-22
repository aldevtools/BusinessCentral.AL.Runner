// The writer's own reach is not known.

codeunit 59915 "DS Unknown Writer"
{
    // Its OnRun runs a codeunit by an id known only at run time: its own reach is not known.
    Subtype = Test;

    trigger OnRun()
    var
        Row: Record "DS Quiet Row";
        Id: Integer;
    begin
        if Confirm('go on?') then;
        Id := Codeunit::"DS Counter";
        Codeunit.Run(Id);
        Row.K := 'UNKNOWN';
        Row.Insert();
    end;

    [Test]
    procedure W8_UnknownRunsAfterItsOnRun()
    begin
    end;
}

codeunit 59916 "DS Reader After Unknown"
{
    Subtype = Test;

    [Test]
    procedure R8_ReadsTheLogAfterAnUnknownWriter()
    var
        Log: Record "DS Log";
    begin
        if not Log.IsEmpty() then
            Error('a log row is there');
    end;
}
