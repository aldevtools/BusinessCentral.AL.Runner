// Shapes next to Power with a whole exponent (issue 11615). The values are cells of corpus pull request 2028 and of the
// probe of the assumption power-whole-exponent-products; a test named Same_ gives main's result.
codeunit 50100 "Power Whole Neighbors"
{
    Subtype = Test;

    [Test]
    procedure RoundedFactor()
    var
        D: Decimal;
    begin
        D := 1.0001;
        Same(Power(D, 100), 1.01004966209287656);
    end;

    [Test]
    procedure RoundedFactorNegativeBase()
    var
        D: Decimal;
    begin
        D := -1.0001;
        Same(Power(D, 10001), -2.71841774141790389);
    end;

    [Test]
    procedure ExponentAbove10000()
    var
        D: Decimal;
    begin
        D := 1.0000000001;
        Same(Power(D, 2147483646), 1.2395499426000118);
    end;

    [Test]
    procedure ExponentAbove10000_One()
    var
        D: Decimal;
    begin
        D := 1;
        Same(Power(D, 10001), 1);
    end;

    [Test]
    procedure TwoRoundingsOfAFactor()
    var
        D: Decimal;
    begin
        D := 1.00000047437854083;
        Same(Power(D, 4), 1.00000189751551354);
    end;

    [Test]
    procedure Past28Decimals()
    var
        D: Decimal;
    begin
        D := 0.125;
        Same(Power(D, 11) * 10000000000.0, 1.16415321826934815);
    end;

    [Test]
    procedure Past28DecimalsFewDigits()
    var
        D: Decimal;
    begin
        D := 0.0504;
        Same(Power(D, 10) * 10000000000.0, 0.001057560848118006);
    end;

    [Test]
    procedure TooSmallForADecimal()
    var
        D: Decimal;
    begin
        D := -0.5;
        Same(Power(D, 101), 0);
    end;

    [Test]
    procedure IntegerBase()
    var
        I: Integer;
    begin
        I := 4;
        Same(Power(I, 33) / 1000000000000.0, 73786976.2948382064);
    end;

    [Test]
    procedure BigIntegerBase()
    var
        L: BigInteger;
    begin
        L := 5;
        Same(Power(L, 34) / 10000000000000.0, 58207660913.4674073);
    end;

    [Test]
    procedure ByteBase()
    var
        Y: Byte;
    begin
        Y := 5;
        Same(Power(Y, 33) / 10000000000000.0, 11641532182.6934815);
    end;

    [Test]
    procedure VariantBase()
    var
        D: Decimal;
        V: Variant;
    begin
        D := 1.0001;
        V := D;
        Same(Power(V, 100), 1.01004966209287656);
    end;

    [Test]
    procedure LiteralBase()
    begin
        Same(Power(1.0001, 100), 1.01004966209287656);
    end;

    [Test]
    procedure Same_LongLiteralBase()
    begin
        Same(Power(1.2345678901234567891, 2), 1.52415787532388368);
    end;

    [Test]
    procedure LongExponent()
    var
        D: Decimal;
    begin
        D := 1.0001;
        Same(Power(D, 100.00000000000000000001), 1.01004966209287656);
    end;

    [Test]
    procedure PowerOfAPower()
    var
        D: Decimal;
    begin
        D := 1.0001;
        Same(Power(Power(D, 100), 100), 2.71814592682522226);
    end;

    [Test]
    procedure LargestWholePower()
    var
        D: Decimal;
    begin
        D := 2;
        Same(Power(D, 96) / 100000000000000.0, 792281625142643.375);
    end;

    [Test]
    procedure OverflowAfterARoundedFactor()
    var
        D: Decimal;
        R: Decimal;
    begin
        D := 1.0001;
        asserterror R := Power(D, 1000000);
        ExpectOverflow();
    end;

    [Test]
    procedure Same_OverflowFarPastTheRangeInUsedTry()
    begin
        if TryPower(2, 200) then
            Error('no error');
        ExpectOverflow();
    end;

    [Test]
    procedure MoreThan18Decimals()
    var
        D: Decimal;
    begin
        D := 0.1;
        Same(Power(D, 19) * 10000000000.0, 0.000000001);
    end;

    [Test]
    procedure OverflowNearTheLimit()
    var
        R: Decimal;
    begin
        asserterror R := Power(2, 97);
        ExpectOverflow();
    end;

    [Test]
    procedure Same_LastSquareRounded()
    var
        D: Decimal;
    begin
        D := 2;
        Same(Power(D, 64) / 100000.0, 184467440737095.516);
    end;

    [Test]
    procedure Same_ThirtyDecimalsRoundedOnce()
    var
        D: Decimal;
    begin
        D := 1.1;
        Same(Power(D, 30), 17.4494022688864073);
    end;

    [Test]
    procedure Same_ExactPowers()
    var
        D: Decimal;
    begin
        D := 2;
        Same(Power(D, 10), 1024);
        D := -8;
        Same(Power(D, 3), -512);
        D := 1.5;
        Same(Power(D, 2), 2.25);
        Same(Power(0, 0), 1);
        Same(Power(0, 5), 0);
    end;

    [Test]
    procedure Same_CutByTheLastProduct()
    var
        L: BigInteger;
    begin
        L := Power(2, 62);
        if L <> 4611686018427387900L then
            Error('%1', L);
    end;

    [Test]
    procedure Same_OverflowOfExactFactors()
    var
        R: Decimal;
    begin
        asserterror R := Power(10, 100);
        ExpectOverflow();
    end;

    [Test]
    procedure Same_NegativeExponent()
    var
        D: Decimal;
    begin
        D := 1.0001;
        Same(Power(D, -100), 0.990050328741211);
    end;

    [Test]
    procedure Same_FractionalExponent()
    var
        D: Decimal;
    begin
        D := 1.0001;
        Same(Power(D, 100.5), 1.01010016331348);
    end;

    [Test]
    procedure Same_ExponentPastTheRule()
    var
        D: Decimal;
    begin
        D := 1.0000000001;
        Same(Power(D, 2147483647), 1.23954996520806);
        Same(Power(D, 2147483646.9999999999), 1.23954996520806);
    end;

    [Test]
    procedure Same_ZeroToANegativePower()
    var
        R: Decimal;
    begin
        asserterror R := Power(0, -1);
        ExpectOverflow();
    end;

    [TryFunction]
    local procedure TryPower(Base: Decimal; Exponent: Decimal)
    var
        R: Decimal;
    begin
        R := Power(Base, Exponent);
    end;

    local procedure Same(Actual: Decimal; Expected: Decimal)
    begin
        if Actual <> Expected then
            Error('expected %1, got %2', Format(Expected, 0, 9), Format(Actual, 0, 9));
    end;

    local procedure ExpectOverflow()
    begin
        if GetLastErrorCode() <> 'AL:Overflow' then
            Error('expected an overflow, got %1', GetLastErrorCode());
    end;
}
