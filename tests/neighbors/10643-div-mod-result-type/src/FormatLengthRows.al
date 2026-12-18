// The Format length rows (cells of the corpus branch p1218-format-cells-10661, for corpus pull request 2110) and the conversion at other
// builtin parameters (cells of corpus pull request 2110): the length is a plain Integer or a Variant, whatever the carrier.
table 73002 "NB10643 Places"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; DecField; Decimal) { DecimalPlaces = 2 : 5; }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 73003 "NB10643 Format Length Rows"
{
    Subtype = Test;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    // Integer cells (corpus branch p1218-format-cells-10661, FormatIntegerLengths.al; the same on BC 27.5, 28.5 and 29.0): the text is
    // right-aligned in the length and cut to its first characters when longer, in format 9, 0 and none.
    [Test]
    procedure Format_Integer_Std9_LongerLength()
    begin
        Expect('  5', Format(5, 3, 9));
    end;

    [Test]
    procedure Format_Integer_Std9_EqualLength()
    begin
        Expect('1234', Format(1234, 4, 9));
    end;

    [Test]
    procedure Format_Integer_Std9_MultiDigit()
    begin
        Expect('123', Format(1234, 3, 9));
        Expect('  1234', Format(1234, 6, 9));
    end;

    [Test]
    procedure Format_Integer_Std9_Negative()
    begin
        Expect('-', Format(-5, 1, 9));
        Expect(' -1234', Format(-1234, 6, 9));
        Expect('-123', Format(-1234, 4, 9));
    end;

    [Test]
    procedure Format_Integer_Std9_Zero()
    begin
        Expect('  0', Format(0, 3, 9));
        Expect('0', Format(0, 1, 9));
    end;

    [Test]
    procedure Format_Integer_Std9_Length100()
    begin
        Expect(PadStr('', 99) + '5', Format(5, 100, 9));
    end;

    [Test]
    procedure Format_Integer_Std0_And_None()
    begin
        Expect('  5', Format(5, 3, 0));
        Expect('123', Format(1234, 3, 0));
        Expect('  5', Format(5, 3));
        Expect('123', Format(1234, 3));
        Expect('0', Format(0, 1));
    end;

    // A length that is a Variant holding a Decimal quotient: the same text.
    [Test]
    procedure Format_Integer_Std9_VariantQuotientLength()
    var
        D: Decimal;
        V: Variant;
    begin
        D := 6;
        V := D div 2;
        Expect('  5', Format(5, V, 9));
        Expect('123', Format(1234, V, 9));
    end;

    // A Decimal field with places (FormatDecimalFieldLengths.al, DecimalPlaces 2:5): right-aligned, a longer text cut.
    [Test]
    procedure Format_DecField_Length8()
    var
        Rec: Record "NB10643 Places";
    begin
        Rec.DecField := 12.3;
        Expect('   12.30', Format(Rec.DecField, 8));
        Rec.DecField := 12.3456789;
        Expect('12.34568', Format(Rec.DecField, 8));
    end;

    [Test]
    procedure Format_DecField_LengthShorter()
    var
        Rec: Record "NB10643 Places";
    begin
        Rec.DecField := 12.3456789;
        Expect('12.3', Format(Rec.DecField, 4));
    end;

    [Test]
    procedure Format_DecField_Negative()
    var
        Rec: Record "NB10643 Places";
    begin
        Rec.DecField := -12.3456789;
        Expect('-12.3456', Format(Rec.DecField, 8));
        Expect('-12.34568', Format(Rec.DecField, 9));
        Rec.DecField := -12.3;
        Expect('  -12.30', Format(Rec.DecField, 8, 9));
    end;

    [Test]
    procedure Format_DecField_Zero_And_Length100()
    var
        Rec: Record "NB10643 Places";
    begin
        Rec.DecField := 0;
        Expect('    0.00', Format(Rec.DecField, 8, 9));
        Rec.DecField := 12.3;
        Expect(PadStr('', 95) + '12.30', Format(Rec.DecField, 100, 0));
    end;

    [Test]
    procedure Format_DecField_Std9_Std0_And_VariantLength()
    var
        Rec: Record "NB10643 Places";
        D: Decimal;
        V: Variant;
    begin
        Rec.DecField := 12.3;
        Expect('   12.30', Format(Rec.DecField, 8, 9));
        Expect('   12.30', Format(Rec.DecField, 8, 0));
        D := 16;
        V := D div 2;
        Expect('   12.30', Format(Rec.DecField, V, 9));
    end;

}

// Format shapes no cell measures (a BigInteger value, a negative length, standard format 1, a thousands separator): main's answer stays. In an own codeunit,
// so that a refused test does not mark the tests of the codeunit above (`ran-after-refused-step`).
codeunit 73004 "NB10643 Format Unmeasured"
{
    Subtype = Test;

    [Test]
    procedure Format_BigInteger_Std9_LongerLength()
    var
        B: BigInteger;
        Res: Text;
    begin
        B := 5;
        Res := Format(B, 3, 9);
    end;

    [Test]
    procedure Format_Integer_Std9_NegativeLength()
    var
        Res: Text;
    begin
        Res := Format(5, -3, 9);
    end;

    [Test]
    procedure Format_Integer_Std1_LongerLength()
    var
        Res: Text;
    begin
        Res := Format(5, 3, 1);
    end;

    [Test]
    procedure Format_DecField_NegativeLength()
    var
        Rec: Record "NB10643 Places";
        Res: Text;
    begin
        Rec.DecField := 12.3;
        Res := Format(Rec.DecField, -8);
    end;

    // A text with a thousands separator (format 0, 1234.5): the cells hold digits, `.` and `-` only.
    [Test]
    procedure Format_DecField_Grouped_Length20()
    var
        Rec: Record "NB10643 Places";
        Res: Text;
    begin
        Rec.DecField := 1234.5;
        Res := Format(Rec.DecField, 20);
    end;

    [Test]
    procedure Format_DecField_Std1_Length8()
    var
        Rec: Record "NB10643 Places";
        Res: Text;
    begin
        Rec.DecField := 12.3;
        Res := Format(Rec.DecField, 8, 1);
    end;
}

// The conversion at other builtin parameters. The tests run in this order: a refused test marks the ones after it in its codeunit
// (`ran-after-refused-step`), and main refuses the last one.
codeunit 73005 "NB10643 Argument Neighbors"
{
    Subtype = Test;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    // A Variant that holds an Integer reaches List.Get as it did.
    [Test]
    procedure ListGet_Variant_Integer()
    var
        Lst: List of [Integer];
        V: Variant;
        I: Integer;
    begin
        Lst.Add(10);
        Lst.Add(20);
        Lst.Add(30);
        I := 3;
        V := I;
        Expect('30', Format(Lst.Get(V)));
    end;

    // List.Get with a Variant that holds a BigInteger or a Decimal converts it.
    [Test]
    procedure ListGet_Variant_BigInteger()
    var
        Lst: List of [Integer];
        V: Variant;
        B: BigInteger;
    begin
        Lst.Add(10);
        Lst.Add(20);
        Lst.Add(30);
        B := 3;
        V := B;
        Expect('30', Format(Lst.Get(V)));
    end;

    // A whole Decimal past Int32 as the position of CopyStr raises ConversionCast (main refused it).
    [Test]
    procedure CopyStr_Position_WholePastInt32()
    var
        Res: Text;
    begin
        asserterror Res := CopyStr('abcdef', 3000000000.0);
        if GetLastErrorCode() <> 'ConversionCast' then
            Error('expected ConversionCast, got %1: %2', GetLastErrorCode(), GetLastErrorText());
        Expect('Overflow under conversion of Microsoft.Dynamics.Nav.Runtime.Decimal18 value 3000000000.0 to System.Int32.', GetLastErrorText());
    end;
}
