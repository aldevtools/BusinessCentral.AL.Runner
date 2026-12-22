// Each test expects main's answer: no error, the field takes the value past the range.
codeunit 50562 "NB DVR6 Tests"
{
    Subtype = Test;

    var
        Probe: Codeunit "NB DVR6 Probe";

    [Test]
    procedure Callee_DotNetSameThenPast()
    begin
        Expect('same');
    end;

    [Test]
    procedure Callee_DotNetOtherThenPast()
    begin
        Expect('other');
    end;

    [Test]
    procedure Callee_DotNetWritesPast()
    begin
        Expect('past');
    end;

    local procedure Expect(Shape: Text)
    var
        Row: Record "NB DVR6 Row";
        Actual: Text;
    begin
        Row.Amount := 1;
        Actual := Probe.Run(Shape, Row);
        if Actual <> 'ok: big 10 e15' then
            Error('%1: expected <ok: big 10 e15>, got <%2>', Shape, Actual);
    end;
}
