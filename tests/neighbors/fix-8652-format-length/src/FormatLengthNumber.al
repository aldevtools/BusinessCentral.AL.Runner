codeunit 78650 "Neighbors FmtLen Number Tests"
{
    Subtype = Test;

    local procedure Expect(Want: Text; Got: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    [Test]
    procedure Integer_MeasuredIntegerString_Unchanged()
    var
        I: Integer;
    begin
        I := 123;
        Expect('12', Format(I, 2, '<Integer>'));
    end;

    [Test]
    procedure Integer_LengthZero_Unchanged()
    var
        I: Integer;
    begin
        I := 123;
        Expect('123', Format(I, 0, '<Integer>'));
    end;

    [Test]
    procedure Char_UnlistedString()
    var
        C: Char;
    begin
        C := 65;
        Expect(' A', Format(C, 2, '<Text>'));
    end;

    [Test]
    procedure Integer_UnlistedString_Pads()
    var
        I: Integer;
    begin
        I := 8;
        Expect('M8', Format(I, 2, 'M<Integer>'));
    end;

    [Test]
    procedure BigInteger_NegativeLength_Cuts()
    var
        B: BigInteger;
    begin
        B := 123;
        Expect('12', Format(B, -2, '<Integer>'));
    end;

    [Test]
    procedure Integer_ThroughVariant()
    var
        I: Integer;
        V: Variant;
    begin
        I := -1234;
        V := I;
        Expect('-12', Format(V, 3, '<Sign><Integer>'));
    end;

    [Test]
    procedure Byte_UnlistedString()
    var
        B: Byte;
    begin
        B := 8;
        Expect('8 ', Format(B, 2, '<Integer>'));
    end;

    [Test]
    procedure Date_UnlistedString()
    var
        D: Date;
    begin
        D := DMY2Date(5, 3, 2024);
        Expect('202', Format(D, 3, '<Year4>'));
    end;

    [Test]
    procedure Boolean_UnderString()
    begin
        Expect('  Yes', Format(true, 5, '<Text>'));
    end;

    [Test]
    procedure Integer_CommaStringLongerThanLength()
    var
        I: Integer;
    begin
        I := 1234567;
        Expect('123', Format(I, 3, '<Integer><Comma,.>'));
    end;

    [Test]
    procedure Integer_LoneStandardFormat2()
    var
        I: Integer;
    begin
        I := 1234567;
        Expect('123', Format(I, 3, '<Standard Format,2>'));
    end;

    [Test]
    procedure Decimal_CommaPoint_CutsToLength()
    var
        D: Decimal;
    begin
        D := 1234.5;
        Expect('123', Format(D, 3, '<Sign><Integer><Decimals><Comma,.>'));
    end;

    [Test]
    procedure Decimal_CommaComma_CutsToLength()
    var
        D: Decimal;
    begin
        D := 1234.5;
        Expect('123', Format(D, 3, '<Sign><Integer><Decimals><Comma,,>'));
    end;

    [Test]
    procedure Integer_Separator1000_FitsLength()
    var
        I: Integer;
    begin
        I := 1234567;
        Expect('1.234', Format(I, 5, '<Integer><1000Character,.>'));
        Expect('   1.234.567', Format(I, 12, '<Integer><1000Character,.>'));
    end;

    [Test]
    procedure Integer_LoneStandardFormat_Cuts()
    var
        I: Integer;
    begin
        I := 333;
        Expect('33', Format(I, 2, '<Standard Format,0>'));
    end;

    [Test]
    procedure Decimal_LoneStandardFormat_Cuts()
    var
        D: Decimal;
    begin
        D := 1234.5;
        Expect('1234', Format(D, 4, '<Standard Format,1>'));
    end;

    [Test]
    procedure BigInteger_RegionDeDE_Fitted()
    var
        B: BigInteger;
    begin
        B := 1234567;
        ExpectRegion('1.234', B, 5, '<Integer Thousand>');
    end;

    [Test]
    procedure RegionDeDE_S1()
    begin
        ExpectRegion('     1.234.567', 1234567.5, 14, '<Integer Thousand>');
    end;

    [Test]
    procedure RegionDeDE_S2()
    begin
        ExpectRegion('     1234567,5', 1234567.5, 14, '<Integer><Decimals>');
    end;

    [Test]
    procedure RegionDeDE_S3()
    begin
        ExpectRegion('   1.234.567,5', 1234567.5, 14, '<Integer Thousand><Decimals>');
    end;

    [Test]
    procedure RegionDeDE_S4()
    begin
        ExpectRegion('     1234567.5', 1234567.5, 14, '<Sign><Integer><Decimals><Comma,.>');
    end;

    [Test]
    procedure RegionDeDE_S5()
    begin
        ExpectRegion('     1234567,5', 1234567.5, 14, '<Sign><Integer><Decimals><Comma,,>');
    end;

    [Test]
    procedure RegionDeDE_S6()
    begin
        ExpectRegion('     1.234.567', 1234567.5, 14, '<Integer><1000Character,.>');
    end;

    [Test]
    procedure RegionDeDE_S7()
    begin
        ExpectRegion('   1.234.567,5', 1234567.5, 14, '<Integer><1000Character,.><Decimals><Comma,,>');
    end;

    [Test]
    procedure RegionDeDE_S8()
    begin
        ExpectRegion('a.b,c 1234567 ', 1234567.5, 14, 'a.b,c <Integer> d.e,f');
    end;

    [Test]
    procedure RegionDeDE_S9()
    begin
        ExpectRegion('    1234567,50', 1234567.5, 14, '<Sign><Integer><Decimals,3>');
    end;

    [Test]
    procedure RegionDeDE_S10()
    begin
        ExpectRegion('  1.234.567,50', 1234567.5, 14, '<Precision,2:2><Standard Format,0>');
    end;

    [Test]
    procedure RegionDeDE_S11()
    begin
        ExpectRegion('     1,234,567', 1234567.5, 14, '<Integer Thousand><1000Character,,>');
    end;

    [Test]
    procedure RegionDeDE_S12()
    begin
        ExpectRegion('   1.234.567.5', 1234567.5, 14, '<Sign><Integer Thousand><Decimals><Comma,.>');
    end;

    [Test]
    procedure RegionDeDE_S13()
    begin
        ExpectRegion('   1.234.567,5', 1234567.5, 14, '<Precision,1:1><Standard Format,0><Comma,,>');
    end;

    [Test]
    procedure RegionDeDE_S14()
    begin
        ExpectRegion('    1234567.50', 1234567.5, 14, '<Sign><Integer><Decimals,3><Comma,.>');
    end;

    [Test]
    procedure RegionDeDE_S15()
    begin
        ExpectRegion('   1.234.567,5', 1234567.5, 14, '<Standard Format,0>');
    end;

    [Test]
    procedure ThousandAndSeparator_WithoutRegion()
    begin
        Expect('1,234,567', Format(1234567, 0, '<Integer Thousand><1000Character,,>'));
    end;

    [Test]
    procedure IntegerThousand_CommaDot()
    begin
        ExpectRegion('     1.234.567', 1234567, 14, '<Integer Thousand><Comma,.>');
    end;

    [Test]
    procedure IntegerThousand_CommaComma_Negative()
    begin
        ExpectRegion('1.234.567', 1234567.5, -14, '<Integer Thousand><Comma,,>');
    end;

    [Test]
    procedure CommaBefore_Decimals()
    begin
        ExpectRegion('1.234.567,5', 1234567.5, 0, '<Comma,;><Integer Thousand><Decimals>');
    end;

    [Test]
    procedure Character1000_Decimals()
    begin
        ExpectRegion('   1.234.567,5', 1234567.5, 14, '<Integer><1000Character,.><Decimals>');
    end;

    [Test]
    procedure Character1000_Decimals3()
    begin
        ExpectRegion('-1 234,50', -1234.5, 0, '<Sign><Integer><1000Character, ><Decimals,3>');
    end;

    [Test]
    procedure Character1000_Decimals_enGB()
    begin
        ExpectIn('en-GB', '1.234.567.5', 1234567.5, 0, '<Integer><1000Character,.><Decimals>');
    end;

    [Test]
    procedure Character1000_Decimals_WithoutRegion()
    begin
        Expect('1.234.567.5', Format(1234567.5, 0, '<Integer><1000Character,.><Decimals>'));
    end;

    [Test]
    procedure Integer_Character1000_Decimals_Invalid()
    var
        I: Integer;
    begin
        I := 1234567;
        asserterror Format(I, 0, '<Integer><1000Character,.><Decimals>');
    end;

    [Test]
    procedure PaddedPrecision_CommaRegion()
    begin
        ExpectRegion('5,00', 5.0, 0, '<Precision,2:2><Standard Format,0><Comma,,>');
    end;

    local procedure ExpectIn(Region: Text; Want: Text; Value: Variant; Length: Integer; FormatText: Text)
    var
        Rep: Report "Neighbors FmtLen Region";
    begin
        Rep.SetCall(Region, Value, Length, FormatText);
        Rep.RunModal();
        Expect(Want, Rep.Got());
    end;

    local procedure ExpectRegion(Want: Text; Value: Variant; Length: Integer; FormatText: Text)
    var
        Rep: Report "Neighbors FmtLen Region";
    begin
        Rep.SetCall('de-DE', Value, Length, FormatText);
        Rep.RunModal();
        Expect(Want, Rep.Got());
    end;
}

report 78651 "Neighbors FmtLen Region"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    trigger OnPreReport()
    begin
        CurrReport.FormatRegion := Region;
        Result := Format(Value, Length, FormatText);
    end;

    var
        Region: Text;
        FormatText: Text;
        Result: Text;
        Value: Variant;
        Length: Integer;

    procedure SetCall(NewRegion: Text; NewValue: Variant; NewLength: Integer; NewFormat: Text)
    begin
        Region := NewRegion;
        Value := NewValue;
        Length := NewLength;
        FormatText := NewFormat;
    end;

    procedure Got(): Text
    begin
        exit(Result);
    end;
}
