// The setup ask makes a NumberSequence call.

codeunit 59911 "DS Seq Writer"
{
    // Its OnRun writes "DS Seq Row", whose setup ask makes a NumberSequence call.
    Subtype = Test;

    trigger OnRun()
    var
        Row: Record "DS Seq Row";
    begin
        if Confirm('go on?') then;
        Row.K := 'ONRUN';
        Row.Insert();
    end;

    [Test]
    procedure W6_SeqRunsAfterItsOnRun()
    begin
    end;
}

codeunit 59912 "DS Reader After Seq"
{
    Subtype = Test;

    [Test]
    procedure R6_ReadsTheLogAfterASeqWriter()
    var
        Log: Record "DS Log";
    begin
        if not Log.IsEmpty() then
            Error('a log row is there');
    end;
}
