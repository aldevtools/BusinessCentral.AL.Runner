// The Format length rows and the whole-value overflow the cells of corpus pull request 2110 measure behind the conversion
// (review of pull request 10661, round 4): the length is a plain Integer here, so the carrier cannot decide.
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

    // An Integer in format 9, a longer length: right-aligned (main refused it as not pinned).
    [Test]
    procedure Format_Integer_Std9_LongerLength()
    begin
        Expect('  5', Format(5, 3, 9));
    end;

    // The same Integer with a text as long as the length: not measured, main's answer stays.
    [Test]
    procedure Format_Integer_Std9_EqualLength()
    begin
        Expect('12', Format(12, 2, 9));
    end;

    // A Decimal field with places, a positive length not shorter than the text (main refused).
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

    // A shorter length than the text: not measured, main's answer stays.
    [Test]
    procedure Format_DecField_LengthShorter()
    var
        Rec: Record "NB10643 Places";
    begin
        Rec.DecField := 12.3456789;
        Expect('12.3', Format(Rec.DecField, 4));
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
}
