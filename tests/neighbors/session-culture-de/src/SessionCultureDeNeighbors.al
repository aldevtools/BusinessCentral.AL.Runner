// The measured de-DE cells of ADR-012 amendment 2026-12-08, run with `flags.txt` (`--culture de-DE`).
codeunit 50510 "NSCD Neighbors"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    [Test]
    procedure Format_Decimal_De()
    begin
        Check(Format(1234.5), '1.234,5');
        Check(Format(-0.5), '-0,5');
        Check(Format(1234.5678, 0, 2), '1234.5678');
        Check(Format(1234.5, 0, 9), '1234.5');
        Check(Format(1.5, 8), '     1,5');
    end;

    [Test]
    procedure Format_Date_De()
    begin
        Check(Format(20240305D), '05.03.24');
        Check(Format(20240305D, 0, 2), '050324D');
        Check(Format(20240305D, 0, 4), '5. März 2024');
        Check(Format(20240305D, 0, 9), '2024-03-05');
        Check(Format(20240305D, 10), '  05.03.24');
    end;

    [Test]
    procedure Format_Time_DateTime_Boolean_De()
    var
        T: Time;
        DT: DateTime;
    begin
        T := 090507T;
        Check(Format(T), '09:05:07');
        Check(Format(T, 0, 2), '090507T');
        DT := CreateDateTime(20240305D, T);
        Check(Format(DT), '05.03.24 09:05');
        Check(Format(true), 'Ja');
        Check(Format(false), 'Nein');
    end;

    [Test]
    procedure Evaluate_Decimal_De()
    var
        D: Decimal;
    begin
        if not Evaluate(D, '-0,5') then
            Error('Evaluate returned false');
        Check(Format(D), '-0,5');
        if not Evaluate(D, '1.234,5') then
            Error('Evaluate returned false');
        Check(Format(D), '1.234,5');
    end;
}
