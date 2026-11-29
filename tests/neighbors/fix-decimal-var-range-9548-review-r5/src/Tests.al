// Each test expects main's answer: no error, the field takes the value past the range.
codeunit 50553 "NB DVR5 Tests"
{
    Subtype = Test;

    var
        Probe: Codeunit "NB DVR5 Probe";

    [Test]
    procedure Callee_CheckedWriteSameThenPast()
    begin
        Expect('checked');
    end;

    [Test]
    procedure Callee_EvaluateSameThenPast()
    begin
        Expect('evaluate');
    end;

    [Test]
    procedure Callee_ForeachSameThenPast()
    begin
        Expect('foreach');
    end;

    [Test]
    procedure Callee_ListGetSameThenPast()
    begin
        Expect('listget');
    end;

    [Test]
    procedure PassOn_CalleeWritesSameThenPast()
    begin
        Expect('passonsame');
    end;

    [Test]
    procedure PassOn_CalleeReadsThenPast()
    begin
        Expect('passonread');
    end;

    [Test]
    procedure Event_EarlierSubscriberWritesSame()
    begin
        Expect('subscriberssame');
    end;

    [Test]
    procedure Event_EarlierSubscriberReads()
    begin
        Expect('subscribersread');
    end;

    local procedure Expect(Shape: Text)
    var
        Row: Record "NB DVR5 Row";
        Actual: Text;
    begin
        Row.Amount := 1;
        Actual := Probe.Run(Shape, Row);
        if Actual <> 'ok: big 10 e15' then
            Error('%1: expected <ok: big 10 e15>, got <%2>', Shape, Actual);
    end;
}
