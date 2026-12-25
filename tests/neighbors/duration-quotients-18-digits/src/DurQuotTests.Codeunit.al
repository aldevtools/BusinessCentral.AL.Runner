codeunit 78710 "Neighbors Dur Quot Tests"
{
    Subtype = Test;

    [Test]
    procedure SmallDurDivInt()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        D := 90000;
        V := D div 7;
        Check(V, 'Decimal 12857');
    end;

    [Test]
    procedure SmallDurModInt()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        D := 90000;
        V := D mod 7;
        Check(V, 'BigInteger 1');
    end;

    [Test]
    procedure SmallDurDivDur()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        D := 90000; E := 2;
        V := D div E;
        Check(V, 'BigInteger 45000');
    end;

    [Test]
    procedure SmallIntDivDur()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        D := 90000;
        V := 180000 div D;
        Check(V, 'Decimal 2');
    end;

    [Test]
    procedure SmallIntModDur()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        D := 90000;
        V := 180001 mod D;
        Check(V, 'BigInteger 1');
    end;

    [Test]
    procedure SmallBigDivDur()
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
        V := B div D;
        Check(V, 'Decimal 2');
    end;

    [Test]
    procedure SmallDurDivDecimal()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        D := 90000;
        V := D div 2.5;
        Check(V, 'Decimal 36000');
    end;

    [Test]
    procedure SmallDurModDecimal()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        D := 90000;
        V := D mod 7.0;
        Check(V, 'Decimal 1');
    end;

    [Test]
    procedure SmallDecimalDivDur()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        D := 90000; Dec := 180000.5;
        V := Dec div D;
        Check(V, 'Decimal 2');
    end;

    [Test]
    procedure SmallDurDivOption()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        D := 90000; O := O::d;
        V := D div O;
        Check(V, 'Decimal 30000');
    end;

    [Test]
    procedure SmallDurModOption()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        D := 90000; O := O::d;
        V := D mod O;
        Check(V, 'BigInteger 0');
    end;

    [Test]
    procedure SmallOptionDivDur()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        E := 2; O := O::d;
        V := O div E;
        Check(V, 'Decimal 1');
    end;

    [Test]
    procedure SmallOptionModDur()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        E := 2; O := O::d;
        V := O mod E;
        Check(V, 'BigInteger 1');
    end;

    [Test]
    procedure SmallDurDivChar()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        D := 90000; C := 3;
        V := D div C;
        Check(V, 'Decimal 30000');
    end;

    [Test]
    procedure SmallByteDivDur()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        E := 2; Y := 3;
        V := Y div E;
        Check(V, 'Decimal 1');
    end;

    [Test]
    procedure LargeIntDivDurNegative()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        D := 9223372036854775807L;
        V := D div -2;
        Check(V, 'Decimal -4611686018427387900');
    end;

    [Test]
    procedure LargeDurDivOption()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        D := 9223372036854775807L; O := O::d;
        V := D div O;
        Check(V, 'Decimal 3074457345618258600');
    end;

    [Test]
    procedure LargeDurModByte()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        D := 9223372036854775807L; Y := 2;
        V := D mod Y;
        Check(V, 'BigInteger 1');
    end;

    [Test]
    procedure LargeDurModDecimalFraction()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        D := 9223372036854775807L;
        V := D mod 2.5;
        Check(V, 'Decimal 0');
    end;

    [Test]
    procedure SlashDurInt()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        D := 90000;
        V := D / 4;
        Check(V, 'Decimal 22500');
    end;

    [Test]
    procedure SlashDurDecimal()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        D := 90000;
        V := D / 2.5;
        Check(V, 'Decimal 36000');
    end;

    [Test]
    procedure SlashDurDur()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        D := 90000; E := 2;
        V := D / E;
        Check(V, 'Decimal 45000');
    end;

    [Test]
    procedure SlashIntDur()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        D := 90000;
        V := 180000 / D;
        Check(V, 'Decimal 2');
    end;

    [Test]
    procedure SlashDecimalDur()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        D := 90000; Dec := 225000;
        V := Dec / D;
        Check(V, 'Decimal 2.5');
    end;

    [Test]
    procedure SlashDurChar()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        D := 90000; C := 3;
        V := D / C;
        Check(V, 'Decimal 30000');
    end;

    [Test]
    procedure SlashDurByte()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        D := 90000; Y := 3;
        V := D / Y;
        Check(V, 'Decimal 30000');
    end;

    [Test]
    procedure SlashDurOption()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        D := 90000; O := O::d;
        V := D / O;
        Check(V, 'Decimal 30000');
    end;

    [Test]
    procedure SlashOptionDur()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        E := 2; O := O::d;
        V := O / E;
        Check(V, 'Decimal 1.5');
    end;

    [Test]
    procedure SlashLargeIntByDuration()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        D := 4611686018427387905L;
        V := 90000 / D;
        Check(V, 'Decimal 0.000000000000019516');
    end;

    [Test]
    procedure SlashDecimalByLargeDuration()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        D := 4611686018427387905L; Dec := 2.5;
        V := Dec / D;
        Check(V, 'Decimal 0.000000000000000001');
    end;

    [Test]
    procedure SlashLargeDurInt()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        D := 9223372036854775807L;
        V := D / 2;
        Check(V, 'Decimal 4611686018427387910');
    end;

    [Test]
    procedure SlashLargeBigInt()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        B := 9223372036854775807L;
        V := B / 2;
        Check(V, 'Decimal 4611686018427387910');
    end;

    [Test]
    procedure SlashLargeDurByte()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        D := 4611686018427387905L; Y := 2;
        V := D / Y;
        Check(V, 'Decimal 2305843009213693960');
    end;

    [Test]
    procedure CompoundDurSlashLarge()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        O: Option a,b,c,d;
        V: Variant;
    begin
        D := 4611686018427387905L; D /= 2;
        V := D;
        Check(V, 'Duration');
    end;

    [Test]
    procedure DurDivOptionField()
    var
        Row: Record "Neighbors Dur Quot Row" temporary;
        D, E: Duration;
        B: BigInteger;
        C: Char;
        Y: Byte;
        V: Variant;
    begin
        D := 90000; Row.Opt := Row.Opt::d;
        V := D div Row.Opt;
        Check(V, 'Decimal 30000');
    end;

    [Test]
    procedure OptionFieldDivDur()
    var
        Row: Record "Neighbors Dur Quot Row" temporary;
        D, E: Duration;
        B: BigInteger;
        C: Char;
        Y: Byte;
        V: Variant;
    begin
        E := 2; Row.Opt := Row.Opt::d;
        V := Row.Opt div E;
        Check(V, 'Decimal 1');
    end;

    [Test]
    procedure SlashDurOptionField()
    var
        Row: Record "Neighbors Dur Quot Row" temporary;
        D, E: Duration;
        B: BigInteger;
        C: Char;
        Y: Byte;
        V: Variant;
    begin
        D := 90000; Row.Opt := Row.Opt::d;
        V := D / Row.Opt;
        Check(V, 'Decimal 30000');
    end;

    [Test]
    procedure SlashBigIntDur()
    var
        D, E: Duration;
        B: BigInteger;
        C: Char;
        Y: Byte;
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
        C: Char;
        Y: Byte;
        V: Variant;
    begin
        E := 2; C := 3;
        V := C / E;
        Check(V, 'Decimal 1.5');
    end;

    [Test]
    procedure SlashByteDur()
    var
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
    procedure SlashCharByLargeDuration()
    var
        D, E: Duration;
        B: BigInteger;
        C: Char;
        Y: Byte;
        V: Variant;
    begin
        D := 4611686018427387905L; C := 2;
        V := C / D;
        Check(V, 'Decimal 0');
    end;

    [Test]
    procedure SlashIntDurZero()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        V: Variant;
    begin
        
        asserterror V := 1 / D;
        if GetLastErrorText() <> 'Attempted to divide by zero.' then
            Error('got <%1>', GetLastErrorText());
    end;

    [Test]
    procedure SlashDurCharZero()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        V: Variant;
    begin
        D := 7;
        asserterror V := D / C;
        if GetLastErrorText() <> 'Attempted to divide by zero.' then
            Error('got <%1>', GetLastErrorText());
    end;

    [Test]
    procedure IntDivDurZero()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        V: Variant;
    begin
        
        asserterror V := 1 div D;
        if GetLastErrorText() <> 'Attempted to divide by zero.' then
            Error('got <%1>', GetLastErrorText());
    end;

    [Test]
    procedure IntModDurZero()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        V: Variant;
    begin
        
        asserterror V := 1 mod D;
        if GetLastErrorText() <> 'Attempted to divide by zero.' then
            Error('got <%1>', GetLastErrorText());
    end;

    [Test]
    procedure DurDivByteZero()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        V: Variant;
    begin
        D := 7;
        asserterror V := D div Y;
        if GetLastErrorText() <> 'Attempted to divide by zero.' then
            Error('got <%1>', GetLastErrorText());
    end;

    [Test]
    procedure DurModDecimalZero()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        V: Variant;
    begin
        D := 7;
        asserterror V := D mod Dec;
        if GetLastErrorText() <> 'Attempted to divide by zero.' then
            Error('got <%1>', GetLastErrorText());
    end;

    [Test]
    procedure DurDivIntZero()
    var
        D, E: Duration;
        B: BigInteger;
        Dec: Decimal;
        C: Char;
        Y: Byte;
        V: Variant;
    begin
        D := 7;
        asserterror V := D div 0;
        if GetLastErrorText() <> 'Attempted to divide by zero.' then
            Error('got <%1>', GetLastErrorText());
    end;

    [Test]
    procedure LargeDurModInt()
    var
        D, E: Duration;
        B, R: BigInteger;
    begin
        D := 4611686018427387905L;
        R := D mod 7;
        if R <> 5 then
            Error('got <%1>', R);
    end;

    [Test]
    procedure LargeDurDivIntExact()
    var
        D, E: Duration;
        B, R: BigInteger;
    begin
        D := 4611686018427387905L;
        R := D div 7;
        if R <> 658812288346769700L then
            Error('got <%1>', R);
    end;

    [Test]
    procedure LargeDurDivDur()
    var
        D, E: Duration;
        B, R: BigInteger;
    begin
        D := 9223372036854775807L; E := 2;
        R := D div E;
        if R <> 4611686018427387903L then
            Error('got <%1>', R);
    end;

    [Test]
    procedure LargeDurModBigOperand()
    var
        D, E: Duration;
        B, R: BigInteger;
    begin
        D := 7; B := 9223372036854775807L;
        R := D mod B;
        if R <> 7 then
            Error('got <%1>', R);
    end;

    [Test]
    procedure Digits18DurModInt()
    var
        D, E: Duration;
        B, R: BigInteger;
    begin
        D := 999999999999999999L;
        R := D mod 7;
        if R <> 0 then
            Error('got <%1>', R);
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
