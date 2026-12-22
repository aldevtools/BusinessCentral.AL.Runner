// The reporter's two repros (al-runner issues 10006 and 10007, by vhn), with a local check in place of Library Assert.
codeunit 50480 "NFC Repros"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    [Test]
    procedure FormatDateTimeWithCommaDot()
    var
        Dt: DateTime;
        Formatted: Text;
    begin
        Dt := CreateDateTime(20260115D, 090503.123T);
        Formatted := Format(Dt, 0, '<Year4>-<Month,2>-<Day,2>T<Hours24,2><Filler Character,0>:<Minutes,2>:<Seconds,2><Second dec.><Comma,.>Z');
        Check(CopyStr(Formatted, 1, 11), '2026-01-15T');
    end;

    [Test]
    procedure FormatDecimalWithPrecisionSignIntegerDecimalsComma()
    var
        Amount: Decimal;
    begin
        Amount := 12.5;
        Check(Format(Amount, 0, '<Precision,2:3><Sign><Integer><Decimals><Comma,.>'), '12.50');
    end;
}
