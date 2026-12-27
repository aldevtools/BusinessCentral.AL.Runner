// Strings with a <Comma,x> element: the shapes the new path answers, and next to each the shapes it keeps.
codeunit 79800 "NB Comma Tests"
{
    Subtype = Test;

    // The two strings of the report, with its five values.
    [Test]
    procedure Reported_PrecisionIntegerDecimals()
    begin
        Same('1234.50~1234.50~1234567.89~5.00~0.00', Reported('<Precision,2:2><Integer><Decimals><Comma,.>'));
    end;

    [Test]
    procedure Reported_ThousandsCharacter()
    begin
        Same('1.234,5~-1.234,5~1.234.567,891~5~0', Reported('<Sign><Integer Thousand><1000Character,.><Decimals><Comma,,>'));
    end;

    // The place of the element on a Decimal.
    [Test]
    procedure Decimal_AfterDecimals()
    begin
        Same('1,234,5', Format(1234.5, 0, '<Sign><Integer Thousand><Decimals><Comma,,>'));
    end;

    [Test]
    procedure Decimal_BeforeDecimals()
    begin
        Same('1,234.5', Format(1234.5, 0, '<Sign><Integer Thousand><Comma,,><Decimals>'));
    end;

    [Test]
    procedure Decimal_AfterLiteral()
    begin
        Same('1,234.5 EUR', Format(1234.5, 0, '<Sign><Integer Thousand><Decimals> EUR<Comma,,>'));
    end;

    [Test]
    procedure Decimal_TwoElements()
    begin
        Same('1,234;5', Format(1234.5, 0, '<Sign><Integer Thousand><Decimals><Comma,,><Comma,;>'));
    end;

    [Test]
    procedure Decimal_ElementPerDecimals()
    begin
        Same('1234;5,5', Format(1234.5, 0, '<Integer><Decimals><Comma,;><Decimals><Comma,,>'));
    end;

    [Test]
    procedure Decimal_AfterSignAfterDecimals()
    begin
        Same('1234.5', Format(1234.5, 0, '<Integer><Decimals><Sign><Comma,,>'));
    end;

    [Test]
    procedure Decimal_LessThanIsNoCharacter()
    begin
        Same('error', Shown(1234.5, '<Sign><Integer Thousand><Decimals><Comma,<>'));
    end;

    // What stays as it was: a pinned string, a region-free string of the thousands family, the refusals.
    [Test]
    procedure Decimal_PinnedString()
    begin
        Same('1234,5', Format(1234.5, 0, '<Sign><Integer><Decimals><Comma,,>'));
    end;

    [Test]
    procedure Decimal_IntegerThousandsCharacter()
    begin
        Same('1.234,5', Format(1234.5, 0, '<Integer><1000Character,.><Decimals><Comma,,>'));
    end;

    [Test]
    procedure Decimal_WithLength()
    begin
        Same('     1,234,5', Format(1234.5, 12, '<Sign><Integer Thousand><Decimals><Comma,,>'));
    end;

    [Test]
    procedure Decimal_NegativeToZero()
    begin
        Same('-0,00', Format(-0.001, 0, '<Precision,2:2><Sign><Integer Thousand><Decimals><Comma,,>'));
    end;

    [Test]
    procedure Decimal_FieldPlaces()
    var
        Row: Record "NB Comma Row";
    begin
        Row.Amount := 1234.5;
        Same('1,234,50', Format(Row.Amount, 0, '<Sign><Integer Thousand><Decimals><Comma,,>'));
    end;

    // The thousands character directly after <Integer Thousand>, without a <Comma,x>.
    [Test]
    procedure Decimal_ThousandsCharacterNoElement()
    begin
        Same('-1.234.5', Format(-1234.5, 0, '<Sign><Integer Thousand><1000Character,.><Decimals>'));
    end;

    [Test]
    procedure Decimal_ThousandsCharacterOther()
    begin
        Same('-1 234.5', Format(-1234.5, 0, '<Sign><Integer Thousand><1000Character, ><Decimals>'));
    end;

    // Precision and standard formats.
    [Test]
    procedure Decimal_Precision01()
    begin
        Same('0,1', Format(0.05, 0, '<Precision,0:1><Sign><Integer Thousand><Decimals><Comma,,>'));
    end;

    [Test]
    procedure Decimal_StandardFormat1()
    begin
        Same('1234,5', Format(1234.5, 0, '<Standard Format,1><Comma,,>'));
    end;

    [Test]
    procedure Decimal_StandardFormat3()
    begin
        Same('1,234.5 ', Format(1234.5, 0, '<Precision,1:1><Standard Format,3><Comma,,>'));
    end;

    [Test]
    procedure Decimal_StandardFormat5()
    begin
        Same('1234,5', Format(1234.5, 0, '<Standard Format,5><Comma,,>'));
    end;

    // The other types.
    [Test]
    procedure Integer_IntegerCode()
    begin
        Same('1,234', Format(1234, 0, '<Integer Thousand><Comma,,>'));
    end;

    [Test]
    procedure Integer_DecimalsCode()
    begin
        Same('error', Shown(1234, '<Sign><Integer Thousand><Comma,,><Decimals>'));
    end;

    [Test]
    procedure BigInteger_IntegerCode()
    begin
        Same('1,234,567', Format(1234567L, 0, '<Integer Thousand><Comma,,>'));
    end;

    [Test]
    procedure Duration_StandardFormat()
    var
        Span: Duration;
    begin
        Span := 5;
        Same('5 milliseconds', Format(Span, 0, '<Standard Format,0><Comma,,>'));
    end;

    [Test]
    procedure Date_NumberCodes()
    begin
        Same('error', Shown(20250615D, '<Sign><Integer Thousand><Decimals>'));
    end;

    [Test]
    procedure Date_NumberCodesWithElement()
    begin
        Same('error', Shown(20250615D, '<Sign><Integer Thousand><Decimals><Comma,,>'));
    end;

    [Test]
    procedure Date_ClosingDate()
    begin
        Same('2025', Format(ClosingDate(20250615D), 0, '<Year4><Comma,,>'));
    end;

    [Test]
    procedure Time_SecondDecAtEnd()
    begin
        Same('59,123', Format(143059.123T, 0, '<Seconds,2><Second dec.><Comma,,>'));
    end;

    [Test]
    procedure Time_SecondDecInside()
    begin
        Same('59,123Z', Format(143059.123T, 0, '<Seconds,2><Second dec.><Comma,,>Z'));
    end;

    [Test]
    procedure Time_NumberCodesText()
    begin
        Same('<Integer><Decimals>', RefusedString(143059.123T, '<Integer><Comma,,><Decimals>'));
    end;

    [Test]
    procedure DateTime_NumberCodesText()
    begin
        Same('<Hours24,2><Integer><Comma,.>', RefusedString(CreateDateTime(20250615D, 143059.123T), '<Hours24,2><Integer><Comma,.>'));
    end;

    [Test]
    procedure Text_StandardFormat()
    begin
        Same('abc', Format('abc', 0, '<Standard Format,0><Comma,,>'));
    end;

    [Test]
    procedure Boolean_StandardFormat()
    begin
        Same('Yes', Format(true, 0, '<Standard Format,0><Comma,,>'));
    end;

    [Test]
    procedure Code_Element()
    var
        Value: Code[10];
    begin
        Value := 'ABC';
        Same('ABC', Format(Value, 0, '<Standard Format,0><Comma,,>'));
    end;

    local procedure Reported(Template: Text): Text
    var
        Values: List of [Decimal];
        Value: Decimal;
        Shown: Text;
    begin
        Values.AddRange(1234.5, -1234.5, 1234567.891, 5, 0);
        foreach Value in Values do
            Shown += '~' + Format(Value, 0, Template);
        exit(Shown.TrimStart('~'));
    end;

    local procedure Shown(Value: Variant; Template: Text): Text
    var
        Result: Text;
    begin
        if TryFormat(Value, Template, Result) then
            exit(Result);
        if GetLastErrorCode() = 'InvalidFormatString' then
            exit('error');
        exit(GetLastErrorCode());
    end;

    // The string that the invalid-format error names, in its second line.
    local procedure RefusedString(Value: Variant; Template: Text): Text
    var
        Result: Text;
    begin
        if TryFormat(Value, Template, Result) then
            exit(Result);
        exit(CopyStr(GetLastErrorText(), StrPos(GetLastErrorText(), '<')));
    end;

    [TryFunction]
    local procedure TryFormat(Value: Variant; Template: Text; var Result: Text)
    begin
        Result := Format(Value, 0, Template);
    end;

    local procedure Same(Want: Text; Got: Text)
    begin
        if Got <> Want then
            Error('want [%1], got [%2]', Want, Got);
    end;
}

table 79801 "NB Comma Row"
{
    fields
    {
        field(1; "No."; Integer)
        {
        }
        field(2; Amount; Decimal)
        {
            DecimalPlaces = 2 : 2;
        }
    }

    keys
    {
        key(PK; "No.")
        {
        }
    }
}
