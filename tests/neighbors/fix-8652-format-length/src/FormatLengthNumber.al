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
        Rep: Report "Neighbors FmtLen Region";
    begin
        Rep.SetRegion('de-DE');
        Rep.RunModal();
        Expect('1.234', Rep.Got());
    end;
}

report 78651 "Neighbors FmtLen Region"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    trigger OnPreReport()
    var
        B: BigInteger;
    begin
        CurrReport.FormatRegion := Region;
        B := 1234567;
        Result := Format(B, 5, '<Integer Thousand>');
    end;

    var
        Region: Text;
        Result: Text;

    procedure SetRegion(NewRegion: Text)
    begin
        Region := NewRegion;
    end;

    procedure Got(): Text
    begin
        exit(Result);
    end;
}
