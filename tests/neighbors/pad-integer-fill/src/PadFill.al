// The shapes next to a number passed as the fill of PadLeft and PadRight.
// The unchanged shapes come first: main flags a test that runs after a refused one.
codeunit 79100 "Pad Fill Neighbors"
{
    Subtype = Test;

    [Test]
    procedure VariantHoldingAText()
    var
        Fill: Variant;
        Result: Text;
    begin
        Fill := 'x';
        Result := 'ab'.PadLeft(4, Fill);
    end;

    [Test]
    procedure CharFill()
    var
        Fill: Char;
        Result: Text;
    begin
        Fill := 'x';
        Result := 'ab'.PadLeft(4, Fill);
    end;

    [Test]
    procedure NoFill()
    var
        Result: Text;
    begin
        Result := 'ab'.PadLeft(4);
    end;

    [Test]
    procedure WorkedOutText()
    var
        Counter: Integer;
        Result: Text;
    begin
        Counter := 7;
        Result := Counter.ToText().PadLeft(4, '0');
    end;

    [Test]
    procedure VariantHoldingARecordBound()
    var
        Row: Record "Pad Fill Row" temporary;
        Fill: Variant;
        Result: Text;
    begin
        Row.SetRange(TextValue, 'x');
        Fill := Row.GetRangeMin(TextValue);
        Result := 'ab'.PadLeft(4, Fill);
        if Result <> 'xxab' then
            Error('%1', Result);
    end;

    [Test]
    procedure IntegerFill()
    var
        Result: Text;
    begin
        Result := 'ab'.PadLeft(4, 0);
    end;

    [Test]
    procedure ByteFillPadRight()
    var
        Fill: Byte;
        Result: Text;
    begin
        Fill := 255;
        Result := 'ab'.PadRight(4, Fill);
    end;

    [Test]
    procedure IntegerFillOutOfRangeCaught()
    var
        Fill: Integer;
        Result: Text;
    begin
        Fill := 65536;
        asserterror Result := 'ab'.PadLeft(1, Fill);
    end;

    [Test]
    procedure VariantHoldingABoolean()
    var
        Fill: Variant;
        Result: Text;
        First: Integer;
    begin
        Fill := true;
        Result := 'ab'.PadLeft(4, Fill);
        First := Result[1];
        if First <> 1 then
            Error('%1', First);
    end;

    [Test]
    procedure VariantHoldingATwoDigitText()
    var
        Fill: Variant;
        Result: Text;
        First: Integer;
    begin
        Fill := '12';
        Result := 'ab'.PadLeft(4, Fill);
        First := Result[1];
        if First <> 12 then
            Error('%1', First);
    end;

    [Test]
    procedure VariantHoldingAnInteger()
    var
        Fill: Variant;
        Result: Text;
        First: Integer;
    begin
        Fill := 65;
        Result := 'ab'.PadLeft(4, Fill);
        First := Result[1];
        if First <> 65 then
            Error('%1', First);
    end;

    [Test]
    procedure VariantHoldingADecimalFraction()
    var
        Fill: Variant;
        Number: Decimal;
        Result: Text;
    begin
        Number := 65.5;
        Fill := Number;
        asserterror Result := 'ab'.PadLeft(4, Fill);
        if GetLastErrorText() <> 'Overflow under conversion of Microsoft.Dynamics.Nav.Runtime.Decimal18 value 65.5 to System.Int32.' then
            Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure VariantHoldingALargeBigInteger()
    var
        Fill: Variant;
        Number: BigInteger;
        Result: Text;
    begin
        Number := 3000000000L;
        Fill := Number;
        asserterror Result := 'ab'.PadLeft(4, Fill);
        if GetLastErrorText() <> 'The expression Variant cannot be type-converted to a Char value.' then
            Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure VariantHoldingTwoLetters()
    var
        Fill: Variant;
        Result: Text;
    begin
        Fill := 'ab';
        asserterror Result := 'ab'.PadLeft(4, Fill);
        if GetLastErrorText() <> 'The expression Variant cannot be type-converted to a Char value.' then
            Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure VariantHoldingAnEmptyText()
    var
        Fill: Variant;
        Result: Text;
    begin
        Fill := '';
        asserterror Result := 'ab'.PadLeft(4, Fill);
        if GetLastErrorText() <> 'The expression Variant cannot be type-converted to a Char value.' then
            Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure VariantHoldingADigitTextBeyondAChar()
    var
        Fill: Variant;
        Result: Text;
    begin
        Fill := '70000';
        asserterror Result := 'ab'.PadLeft(4, Fill);
        if GetLastErrorText() <> 'Overflow under conversion of System.Int32 value 70000 to System.Char.' then
            Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure FieldRefALetterText()
    var
        RecRef: RecordRef;
        FldRef: FieldRef;
        Result: Text;
    begin
        RecRef.Open(Database::"Pad Fill Row", true);
        FldRef := RecRef.Field(3);
        FldRef.Value := 'x';
        asserterror Result := 'ab'.PadLeft(4, FldRef.Value);
        if GetLastErrorText() <> 'Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavText to System.Char.' then
            Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure FieldRefATwoDigitText()
    var
        RecRef: RecordRef;
        FldRef: FieldRef;
        Result: Text;
    begin
        RecRef.Open(Database::"Pad Fill Row", true);
        FldRef := RecRef.Field(3);
        FldRef.Value := '12';
        asserterror Result := 'ab'.PadLeft(4, FldRef.Value);
        if GetLastErrorText() <> 'Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavText to System.Char.' then
            Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure FieldRefDecimalFraction()
    var
        RecRef: RecordRef;
        FldRef: FieldRef;
        Result: Text;
    begin
        RecRef.Open(Database::"Pad Fill Row", true);
        FldRef := RecRef.Field(2);
        FldRef.Value := 65.5;
        asserterror Result := 'ab'.PadLeft(4, FldRef.Value);
        if GetLastErrorText() <> 'Overflow under conversion of Microsoft.Dynamics.Nav.Runtime.Decimal18 value 65.5 to System.Char.' then
            Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure FieldRefBoolean()
    var
        RecRef: RecordRef;
        FldRef: FieldRef;
        Result: Text;
    begin
        RecRef.Open(Database::"Pad Fill Row", true);
        FldRef := RecRef.Field(4);
        FldRef.Value := true;
        Result := 'ab'.PadLeft(4, FldRef.Value);
        if StrLen(Result) <> 4 then
            Error('%1', Result);
    end;

    [Test]
    procedure FieldRefRangeMinInteger()
    var
        RecRef: RecordRef;
        FldRef: FieldRef;
        Result: Text;
    begin
        RecRef.Open(Database::"Pad Fill Row", true);
        FldRef := RecRef.Field(1);
        FldRef.SetRange(65);
        Result := 'ab'.PadLeft(4, FldRef.GetRangeMin);
        if Result <> 'AAab' then
            Error('%1', Result);
    end;

    [Test]
    procedure RecordRangeMinInteger()
    var
        Row: Record "Pad Fill Row" temporary;
        Result: Text;
    begin
        Row.SetRange(IntegerValue, 65);
        Result := 'ab'.PadLeft(4, Row.GetRangeMin(IntegerValue));
        if Result <> 'AAab' then
            Error('%1', Result);
    end;

    [Test]
    procedure VariantHoldingAnEmptyCode()
    var
        Value: Code[10];
        Fill: Variant;
        Result: Text;
    begin
        Fill := Value;
        asserterror Result := 'ab'.PadLeft(4, Fill);
        if GetLastErrorText() <> 'The expression Variant cannot be type-converted to a Char value.' then
            Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure VariantHoldingTheLargestCharDigits()
    var
        Fill: Variant;
        Expected: Char;
        Result: Text;
    begin
        Fill := '65535';
        Result := 'ab'.PadRight(4, Fill);
        Expected := 65535;
        if Result <> 'ab' + Format(Expected) + Format(Expected) then
            Error('%1', Result);
    end;

    [Test]
    procedure VariantHoldingADigitTextBeyondInt32()
    var
        Value: Code[10];
        Fill: Variant;
        Result: Text;
    begin
        Value := '2147483648';
        Fill := Value;
        asserterror Result := 'ab'.PadRight(4, Fill);
        if (GetLastErrorCode() <> 'TypeConversion:Overflow') or
           (GetLastErrorText() <> 'The expression Variant cannot be type-converted to a Char value.')
        then
            Error('%1 | %2', GetLastErrorCode(), GetLastErrorText());
    end;

    // Far inside the overflow range: beyond Int64 and beyond Decimal.
    [Test]
    procedure VariantHoldingADigitTextOfFiftyDigits()
    var
        Value: Text;
        Fill: Variant;
        Result: Text;
    begin
        Value := '99999999999999999999999999999999999999999999999999';
        Fill := Value;
        asserterror Result := 'ab'.PadLeft(4, Fill);
        if (GetLastErrorCode() <> 'TypeConversion:Overflow') or
           (GetLastErrorText() <> 'The expression Variant cannot be type-converted to a Char value.')
        then
            Error('%1 | %2', GetLastErrorCode(), GetLastErrorText());
    end;

    // Leading zeros do not make the number large.
    [Test]
    procedure VariantHoldingADigitTextWithLeadingZeros()
    var
        Value: Text;
        Fill: Variant;
        Result: Text;
    begin
        Value := '000000000000000000000000000065';
        Fill := Value;
        Result := 'ab'.PadLeft(4, Fill);
        if Result <> 'AAab' then
            Error('%1', Result);
    end;

    // The refused shapes run last: a test after a refused one is flagged.
    [Test]
    procedure SurrogateFromAnInteger()
    var
        Fill: Integer;
        Result: Text;
    begin
        Fill := 55296;
        Result := 'ab'.PadLeft(4, Fill);
    end;

    // Last: a kind no case measures is refused on both sides.
    [Test]
    procedure VariantHoldingAGuid()
    var
        Fill: Variant;
        Result: Text;
    begin
        Fill := CreateGuid();
        Result := 'ab'.PadLeft(4, Fill);
    end;
}
