codeunit 78711 "Neighbors Dur Quot Refused"
{
    Subtype = Test;

    [Test]
    procedure SlashBigIntDur()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        D := 90000; B := 180000L;
        V := B / D;
        Check(V, 'Decimal 2');
    end;

    [Test]
    procedure SlashCharDur()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        E := 2; C := 3;
        V := C / E;
        Check(V, 'Decimal 1.5');
    end;

    [Test]
    procedure SlashByteDur()
    var
        Row: Record "Neighbors Dur Quot Row" temporary;
        D, E: Duration;
        B: BigInteger;
        C: Char;
        Y: Byte;
        V: Variant;
    begin
        E := 2; Y := 3;
        V := Y / E;
        Check(V, 'Decimal 1.5');
    end;

    [Test]
    procedure SlashIntDurZero()
    var
        Row: Record "Neighbors Dur Quot Row" temporary;
        D, E: Duration;
        B: BigInteger;
        C: Char;
        Y: Byte;
        V: Variant;
    begin
        
        V := 1 / D;
        Check(V, 'Decimal 0');
    end;

    [Test]
    procedure IntDivDurZero()
    var
        Row: Record "Neighbors Dur Quot Row" temporary;
        D, E: Duration;
        B: BigInteger;
        C: Char;
        Y: Byte;
        V: Variant;
    begin
        V := 1 div D;
        Check(V, 'Decimal 0');
    end;

    local procedure Check(V: Variant; Expected: Text)
    var
        Got: Text;
    begin
        if V.IsDecimal() then
            Got := 'Decimal ' + Format(V, 0, 9);
        if V.IsBigInteger() then
            Got := 'BigInteger ' + Format(V, 0, 9);
        if V.IsDuration() then
            Got := 'Duration';
        if Got <> Expected then
            Error('got <%1>, expected <%2>', Got, Expected);
    end;
}
