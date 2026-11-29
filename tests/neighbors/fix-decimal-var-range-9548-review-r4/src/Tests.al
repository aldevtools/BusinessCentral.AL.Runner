// Each test expects main's answer, except Callee_WriteSameThenPast (the measured answer of `field_varset_1e16`: the
// parameter still holds the field's value at the raising write).
codeunit 50543 "NB DVR4 Tests"
{
    Subtype = Test;

    var
        Probe: Codeunit "NB DVR4 Probe";

    [Test]
    procedure Callee_TryFunctionResultUsed()
    var
        Row: Record "NB DVR4 Row";
    begin
        Row.Amount := 1;
        Check('tryused', Probe.TryCalleeUsed(Row), 'ok: big 10 e15');
    end;

    [Test]
    procedure Callee_WriteInRangeThenPast()
    var
        Row: Record "NB DVR4 Row";
    begin
        Row.Amount := 1;
        Check('inthenpast', Probe.InThenPast(Row), 'ok: big 10 e15');
    end;

    [Test]
    procedure Callee_WriteSameThenPast()
    var
        Row: Record "NB DVR4 Row";
    begin
        Row.Amount := 1;
        asserterror Probe.SameThenPast(Row);
        Check('samethenpast', GetLastErrorCode() + '; after ' + Probe.Show(Row.Amount), 'OutsidePermittedRange; after 1');
    end;

    [Test]
    procedure PassOn_WriteInRangeThenPast()
    var
        Row: Record "NB DVR4 Row";
    begin
        Row.Amount := 1;
        Check('passon', Probe.PassOn(Row), 'ok: big 10 e15');
    end;

    [Test]
    procedure Event_EarlierSubscriberWritesInRange()
    var
        Row: Record "NB DVR4 Row";
    begin
        Row.Amount := 1;
        Check('twosubscribers', Probe.TwoSubscribers(Row), 'ok: big 10 e15');
    end;

    [Test]
    procedure ListGet_Index2()
    var
        Row: Record "NB DVR4 Row";
    begin
        Row.Amount := 1;
        Check('listget2', Probe.ListGet(Row, 2, 1), 'ok: big 10 e15');
    end;

    [Test]
    procedure ListGet_AfterWriteInRange()
    var
        Row: Record "NB DVR4 Row";
    begin
        Row.Amount := 1;
        Check('listgetafter', Probe.ListGet(Row, 1, 5), 'ok: big 10 e15');
    end;

    local procedure Check(Name: Text; Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('%1: expected <%2>, got <%3>', Name, Expected, Actual);
    end;
}
