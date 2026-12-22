// The clauses of the round-3 binding that no cell of corpus pull request 1669 has, one fact changed per test against the
// measured `SetTo(Row.Amount, 10000000000000000.0)` from a plain procedure: the caller's attribute, the callee's attribute
// and the record's origin. Each expects main's answer (the value reaches the field unchecked).
codeunit 50528 "NB DVR3 Gate Probe"
{
    var
        Dov: Codeunit "NB DVR3 Dov";

    local procedure SetTo(var X: Decimal; V: Decimal)
    begin
        X := V;
    end;

    [NonDebuggable]
    local procedure SetToNonDebuggable(var X: Decimal; V: Decimal)
    begin
        X := V;
    end;

    // The measured shape, for comparison: a plain caller, a callee with no attribute, a local record.
    procedure PlainCaller(): Text
    var
        Row: Record "NB DVR3 Row";
    begin
        Row.Amount := 1;
        SetTo(Row.Amount, 10000000000000000.0);
        exit('ok: ' + Dov.Show(Row.Amount));
    end;

    [NonDebuggable]
    procedure CallerNonDebuggable(): Text
    var
        Row: Record "NB DVR3 Row";
    begin
        Row.Amount := 1;
        SetTo(Row.Amount, 10000000000000000.0);
        exit('ok: ' + Dov.Show(Row.Amount));
    end;

    procedure CalleeNonDebuggable(): Text
    var
        Row: Record "NB DVR3 Row";
    begin
        Row.Amount := 1;
        SetToNonDebuggable(Row.Amount, 10000000000000000.0);
        exit('ok: ' + Dov.Show(Row.Amount));
    end;

    procedure ByValueRecord(Row: Record "NB DVR3 Row"): Text
    begin
        Row.Amount := 1;
        SetTo(Row.Amount, 10000000000000000.0);
        exit('ok: ' + Dov.Show(Row.Amount));
    end;
}

codeunit 50529 "NB DVR3 Gate Tests"
{
    Subtype = Test;

    var
        Probe: Codeunit "NB DVR3 Gate Probe";

    [Test]
    procedure Gate_PlainCaller_Measured()
    begin
        asserterror Probe.PlainCaller();
        Check('plain', GetLastErrorText(), 'The value of Decimal parameter  is outside of the permitted range. The current value is: 10,000,000,000,000,000. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99.');
    end;

    [Test]
    procedure Gate_CallerNonDebuggable()
    begin
        Check('caller', Probe.CallerNonDebuggable(), 'ok: big 10 e15');
    end;

    [Test]
    procedure Gate_CalleeNonDebuggable()
    begin
        Check('callee', Probe.CalleeNonDebuggable(), 'ok: big 10 e15');
    end;

    [Test]
    procedure Gate_ByValueRecord()
    var
        Row: Record "NB DVR3 Row";
    begin
        Check('byvalue', Probe.ByValueRecord(Row), 'ok: big 10 e15');
    end;

    local procedure Check(Name: Text; Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('%1: expected <%2>, got <%3>', Name, Expected, Actual);
    end;
}
