// The reviewer's probe of round 1, finding H1: the TryFunction's caller discards its result, wraps it in asserterror,
// or hands it a global record. Each keeps main's answer.
table 50500 "TS Row" { fields { field(1; Id; Integer) { } field(2; Amount; Decimal) { } } keys { key(PK; Id) { Clustered = true; } } }
codeunit 50502 "TS Probe"
{
    var
        GRow: Record "TS Row";

    [TryFunction]
    local procedure TryWrap(var Row: Record "TS Row")
    begin
        SetTo(Row.Amount, 10000000000000000.0);
    end;

    local procedure SetTo(var X: Decimal; V: Decimal)
    begin
        X := V;
    end;

    procedure Discarded(): Text
    var
        Row: Record "TS Row";
    begin
        Row.Amount := 1;
        TryWrap(Row);
        exit('after ' + Format(Row.Amount));
    end;

    procedure InAssertError(): Text
    var
        Row: Record "TS Row";
    begin
        Row.Amount := 1;
        asserterror TryWrap(Row);
        exit(GetLastErrorCode() + '; after ' + Format(Row.Amount));
    end;

    procedure UsedGlobal(): Text
    begin
        GRow.Amount := 1;
        if TryWrap(GRow) then
            exit('ok');
        exit(GetLastErrorCode() + '; after ' + Format(GRow.Amount));
    end;
}
codeunit 50503 "TS Tests"
{
    Subtype = Test;
    var
        P: Codeunit "TS Probe";

    [Test]
    procedure Discarded()
    begin
        Error('%1', P.Discarded());
    end;

    [Test]
    procedure InAssertError()
    begin
        Error('%1', P.InAssertError());
    end;

    [Test]
    procedure UsedGlobal()
    begin
        Error('%1', P.UsedGlobal());
    end;
}
