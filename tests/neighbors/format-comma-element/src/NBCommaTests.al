// Strings with a <Comma,x> element: the shapes the new path answers, and next to each the shapes it keeps.
// One codeunit per outcome, so that no kept test runs after a refused one.
codeunit 79800 "NB Comma Tests"
{
    Subtype = Test;

    var
        H: Codeunit "NB Comma Helpers";

    // The two strings of the report, with its five values.
    [Test]
    procedure Reported_PrecisionIntegerDecimals()
    begin
        H.Same('1234.50~1234.50~1234567.89~5.00~0.00', H.Reported('<Precision,2:2><Integer><Decimals><Comma,.>'));
    end;

    [Test]
    procedure Reported_ThousandsCharacter()
    begin
        H.Same('1.234,5~-1.234,5~1.234.567,891~5~0', H.Reported('<Sign><Integer Thousand><1000Character,.><Decimals><Comma,,>'));
    end;

    [Test]
    procedure Decimal_AfterLiteral()
    begin
        H.Same('1,234.5 EUR', Format(1234.5, 0, '<Sign><Integer Thousand><Decimals> EUR<Comma,,>'));
    end;

    [Test]
    procedure Decimal_TwoElements()
    begin
        H.Same('1,234;5', Format(1234.5, 0, '<Sign><Integer Thousand><Decimals><Comma,,><Comma,;>'));
    end;

    [Test]
    procedure Decimal_ElementPerDecimals()
    begin
        H.Same('1234;5,5', Format(1234.5, 0, '<Integer><Decimals><Comma,;><Decimals><Comma,,>'));
    end;

    [Test]
    procedure Decimal_LessThanIsNoCharacter()
    begin
        H.Same('error', H.Shown(1234.5, '<Sign><Integer Thousand><Decimals><Comma,<>'));
    end;

    // The thousands character directly after <Integer Thousand>, without a <Comma,x>.
    [Test]
    procedure Decimal_ThousandsCharacterNoElement()
    begin
        H.Same('-1.234.5', Format(-1234.5, 0, '<Sign><Integer Thousand><1000Character,.><Decimals>'));
    end;

    // An element left of the whole <Integer Thousand><1000Character,.> pair changes nothing.
    [Test]
    procedure Decimal_ElementLeftOfThousandsPair()
    begin
        H.Same('1.234.5', Format(1234.5, 0, '<Comma,,><Sign><Integer Thousand><1000Character,.><Decimals>'));
    end;

    // <Second dec.> in another case takes the element, also before a literal.
    [Test]
    procedure Time_LowerCaseSecondDec()
    begin
        H.Same(',789', Format(123456.789T, 0, '<second dec.><Comma,,>'));
    end;

    [Test]
    procedure Time_SecondDecBeforeLiteral()
    begin
        H.Same(',789Z', Format(123456.789T, 0, '<second dec.><Comma,,>Z'));
    end;

    [Test]
    procedure Time_SecondDecInside()
    begin
        H.Same('59,123Z', Format(143059.123T, 0, '<Seconds,2><Second dec.><Comma,,>Z'));
    end;

    // Precision and standard formats.
    [Test]
    procedure Decimal_Precision01()
    begin
        H.Same('0,1', Format(0.05, 0, '<Precision,0:1><Sign><Integer Thousand><Decimals><Comma,,>'));
    end;

    [Test]
    procedure Decimal_StandardFormat1()
    begin
        H.Same('1234,5', Format(1234.5, 0, '<Standard Format,1><Comma,,>'));
    end;

    // The other types.
    [Test]
    procedure Duration_StandardFormat()
    var
        Span: Duration;
    begin
        Span := 5;
        H.Same('5 milliseconds', Format(Span, 0, '<Standard Format,0><Comma,,>'));
    end;

    [Test]
    procedure Date_NumberCodes()
    begin
        H.Same('error', H.Shown(20250615D, '<Sign><Integer Thousand><Decimals>'));
    end;

    [Test]
    procedure Date_NumberCodesWithElement()
    begin
        H.Same('error', H.Shown(20250615D, '<Sign><Integer Thousand><Decimals><Comma,,>'));
    end;

    [Test]
    procedure DateTime_NumberCodesText()
    begin
        H.Same('<Hours24,2><Integer>', H.RefusedString(CreateDateTime(20250615D, 143059.123T), '<Hours24,2><Integer><Comma,.>'));
    end;

    [Test]
    procedure Time_NumberCodesText()
    begin
        H.Same('<Integer>', H.RefusedString(143059.123T, '<Integer><Comma,.>'));
        H.Same('<Sign>', H.RefusedString(143059.123T, '<Sign><Comma,.>'));
    end;

    // A Date's standard format writes no point here, so the element changes nothing.
    [Test]
    procedure German_DateStandardFormatLowerCase()
    var
        Want: Text;
        Got: Text;
    begin
        GlobalLanguage(1031);
        Want := Format(20250615D, 0, '<standard format,0>');
        Got := Format(20250615D, 0, '<standard format,0><Comma,,>');
        GlobalLanguage(1033);
        H.Same(Want, Got);
    end;

    [Test]
    procedure Text_StandardFormat()
    begin
        H.Same('abc', Format('abc', 0, '<Standard Format,0><Comma,,>'));
    end;

    [Test]
    procedure Boolean_StandardFormat()
    begin
        H.Same('Yes', Format(true, 0, '<Standard Format,0><Comma,,>'));
    end;
}

// What main answers and stays as it was.
codeunit 79802 "NB Comma Kept Tests"
{
    Subtype = Test;

    var
        H: Codeunit "NB Comma Helpers";

    // With a '.' both spellings write the same.
    [Test]
    procedure Time_LowerCaseSecondDecDot()
    begin
        H.Same('.789', Format(123456.789T, 0, '<second dec.><Comma,.>'));
    end;

    [Test]
    procedure Decimal_AfterDecimals()
    begin
        H.Same('1,234,5', Format(1234.5, 0, '<Sign><Integer Thousand><Decimals><Comma,,>'));
    end;

    [Test]
    procedure Decimal_BeforeDecimals()
    begin
        H.Same('1,234.5', Format(1234.5, 0, '<Sign><Integer Thousand><Comma,,><Decimals>'));
    end;

    // An element beside <Sign> after a decimals code names the decimal point, as on main.
    [Test]
    procedure Decimal_AfterSignAfterDecimals()
    begin
        H.Same('1234,5', Format(1234.5, 0, '<Integer><Decimals><Sign><Comma,,>'));
    end;

    [Test]
    procedure Decimal_PinnedString()
    begin
        H.Same('1234,5', Format(1234.5, 0, '<Sign><Integer><Decimals><Comma,,>'));
    end;

    [Test]
    procedure Decimal_IntegerThousandsCharacter()
    begin
        H.Same('1.234,5', Format(1234.5, 0, '<Integer><1000Character,.><Decimals><Comma,,>'));
    end;

    [Test]
    procedure Decimal_WithLength()
    begin
        H.Same('     1,234,5', Format(1234.5, 12, '<Sign><Integer Thousand><Decimals><Comma,,>'));
    end;

    // Without an element only <1000Character,.> is measured: another character keeps main's error.
    [Test]
    procedure Decimal_ThousandsCharacterOther()
    begin
        H.Same('error', H.Shown(-1234.5, '<Sign><Integer Thousand><1000Character, ><Decimals>'));
    end;

    [Test]
    procedure Decimal_StandardFormat3()
    begin
        H.Same('1,234.5 ', Format(1234.5, 0, '<Precision,1:1><Standard Format,3><Comma,,>'));
    end;

    [Test]
    procedure Integer_IntegerCode()
    begin
        H.Same('1,234', Format(1234, 0, '<Integer Thousand><Comma,,>'));
    end;

    [Test]
    procedure Integer_DecimalsCode()
    begin
        H.Same('error', H.Shown(1234, '<Sign><Integer Thousand><Comma,,><Decimals>'));
    end;

    [Test]
    procedure BigInteger_IntegerCode()
    begin
        H.Same('1,234,567', Format(1234567L, 0, '<Integer Thousand><Comma,,>'));
    end;

    [Test]
    procedure Time_SecondDecAtEnd()
    begin
        H.Same('59,123', Format(143059.123T, 0, '<Seconds,2><Second dec.><Comma,,>'));
    end;

    [Test]
    procedure Time_InvalidCodeText()
    begin
        H.Same('<Foo>', H.RefusedString(143059.123T, '<Foo><Comma,.>'));
    end;

    [Test]
    procedure DateTime_TextCodeText()
    begin
        H.Same('<Text>', H.RefusedString(CreateDateTime(20250615D, 143059.123T), '<Text><Comma,.>'));
    end;
}

// The shapes that stay refused.
codeunit 79804 "NB Comma Refused Tests"
{
    Subtype = Test;

    var
        H: Codeunit "NB Comma Helpers";

    [Test]
    procedure Decimal_NegativeToZero()
    begin
        H.Same('-0,00', Format(-0.001, 0, '<Precision,2:2><Sign><Integer Thousand><Decimals><Comma,,>'));
    end;

    [Test]
    procedure Decimal_FieldPlaces()
    var
        Row: Record "NB Comma Row";
    begin
        Row.Amount := 1234.5;
        H.Same('1,234,50', Format(Row.Amount, 0, '<Sign><Integer Thousand><Decimals><Comma,,>'));
    end;

    [Test]
    procedure Decimal_StandardFormat5()
    begin
        H.Same('1234,5', Format(1234.5, 0, '<Standard Format,5><Comma,,>'));
    end;

    [Test]
    procedure Date_ClosingDate()
    begin
        H.Same('2025', Format(ClosingDate(20250615D), 0, '<Year4><Comma,,>'));
    end;

    [Test]
    procedure Code_Element()
    var
        Value: Code[10];
    begin
        Value := 'ABC';
        H.Same('ABC', Format(Value, 0, '<Standard Format,0><Comma,,>'));
    end;

    [Test]
    procedure Region_Decimal()
    var
        Printed: Report "NB Comma Region";
    begin
        Printed.UseRequestPage(false);
        Printed.Run();
        H.Same('1.234,5 EUR', Printed.Result());
    end;

    [Test]
    procedure Region_TimeNumberCode()
    var
        Printed: Report "NB Comma Region";
    begin
        Printed.UseRequestPage(false);
        Printed.AsTime();
        Printed.Run();
        H.Same('<Integer>', Printed.Result());
    end;

    // XML format of a Duration writes a point, and whether the element names it is not measured; lower-case spelling.
    [Test]
    procedure Duration_XmlFormatLowerCase()
    var
        Took: Duration;
    begin
        Took := 3723004;
        H.Same('PT1H2M3,004S', Format(Took, 0, '<standard format,9><Comma,,>'));
    end;

    [Test]
    procedure UndefinedDate_UnmeasuredString()
    begin
        H.Same('<Integer><Comma,;>', H.RefusedString(0D, '<Integer><Comma,;>'));
    end;

    [Test]
    procedure Decimal_ThousandsCharacterTwoElements()
    begin
        H.Same('1,234,5', Format(1234.5, 0, '<Sign><Integer Thousand><1000Character,.><Decimals><Comma,,><Comma,;>'));
    end;
}

report 79805 "NB Comma Region"
{
    ProcessingOnly = true;
    UsageCategory = None;

    var
        H: Codeunit "NB Comma Helpers";
        Got: Text;
        TimeValue: Boolean;
        Spec: Text;
        SpecKind: Text;
        Region: Text;

    trigger OnPreReport()
    var
        Row: Record "NB Comma Row";
    begin
        CurrReport.FormatRegion := 'de-DE';
        if Region <> '' then
            CurrReport.FormatRegion := Region;
        case SpecKind of
            'decimal':
                Got := Format(1234.5, 0, Spec);
            'length':
                Got := Format(1234.5, 10, Spec);
            'field':
                begin
                    Row.Amount := 1234.5;
                    Got := Format(Row.Amount, 0, Spec);
                end;
            'time':
                Got := Format(123456.789T, 0, Spec);
            'datetime':
                Got := Format(CreateDateTime(20260315D, 123456.789T), 0, Spec);
            'timelength':
                Got := Format(123456.789T, 12, Spec);
            else
                if TimeValue then
                    Got := H.RefusedString(143059.123T, '<Integer><Comma,.>')
                else
                    Got := Format(1234.5, 0, '<Sign><Integer Thousand><Decimals> EUR<Comma,,>');
        end;
        // A report variable holds nothing after Run: the text comes back as the error.
        if SpecKind <> '' then
            Error('%1', Got);
    end;

    procedure AsTime()
    begin
        TimeValue := true;
    end;

    procedure Use(NewKind: Text; NewRegion: Text; NewSpec: Text)
    begin
        SpecKind := NewKind;
        Region := NewRegion;
        Spec := NewSpec;
    end;

    procedure Result(): Text
    begin
        exit(Got);
    end;
}

// <Second dec> with codes behind the element, in both spellings.
codeunit 79806 "NB Comma Second Dec Tests"
{
    Subtype = Test;

    var
        H: Codeunit "NB Comma Helpers";

    [Test]
    procedure SecondDec_CodeBehind()
    begin
        H.Same(',789:56', Format(123456.789T, 0, '<Second dec.><Comma,,>:<Seconds,2>'));
    end;

    [Test]
    procedure SecondDec_LowerCaseCodeBehind()
    begin
        H.Same(',789:56', Format(123456.789T, 0, '<second dec.><Comma,,>:<Seconds,2>'));
    end;

    [Test]
    procedure SecondDec_TwoCodes()
    begin
        H.Same(',78912.789', Format(123456.789T, 0, '<second dec.><Comma,,><Hours><second dec.>'));
    end;

    [Test]
    procedure SecondDec_BesideFiller()
    begin
        H.Same(',78912', Format(123456.789T, 0, '<Second dec.><Comma,,><Filler Character,0><Hours24,2>'));
    end;
}

// Under a report format region: the served strings and <Second dec>, and next to them the call that keeps main's answer.
codeunit 79807 "NB Comma Report Region Tests"
{
    Subtype = Test;

    var
        H: Codeunit "NB Comma Helpers";

    local procedure Under(Kind: Text; Region: Text; Spec: Text): Text
    var
        Printed: Report "NB Comma Region";
    begin
        Printed.UseRequestPage(false);
        Printed.Use(Kind, Region, Spec);
        asserterror Printed.Run();
        exit(GetLastErrorText());
    end;

    [Test]
    procedure German_PrecisionString()
    begin
        H.Same('1234,5', Under('decimal', 'de-DE', '<Comma,.><Precision,0:3><Sign><Integer><Decimals>'));
    end;

    [Test]
    procedure Swiss_PrecisionString()
    begin
        H.Same('1234,5', Under('decimal', 'fr-CH', '<Comma,.><Precision,0:3><Sign><Integer><Decimals>'));
    end;

    // The string's text is fitted to the Length, and <Precision> formats the stored value of a field.
    [Test]
    procedure German_PrecisionStringWithLength()
    begin
        H.Same('    1234,5', Under('length', 'de-DE', '<Comma,.><Precision,0:3><Sign><Integer><Decimals>'));
    end;

    [Test]
    procedure German_PrecisionStringFieldPlaces()
    begin
        H.Same('1234,5', Under('field', 'de-DE', '<Comma,.><Precision,0:3><Sign><Integer><Decimals>'));
    end;

    [Test]
    procedure German_SecondDecElement()
    begin
        H.Same(';789', Under('time', 'de-DE', '<second dec.><Comma,;>'));
    end;

    [Test]
    procedure German_SecondDecNoElement()
    begin
        H.Same(',789:56', Under('datetime', 'de-DE', '<Second dec.>:<Seconds,2>'));
    end;

    [Test]
    procedure Swiss_SecondDecNoElement()
    begin
        H.Same(',789:56', Under('time', 'fr-CH', '<Second dec.>:<Seconds,2>'));
    end;

    [Test]
    procedure German_SecondDecOtherSpelling()
    begin
        H.Same(',789:56', Under('time', 'de-DE', '<second dec.>:<Seconds,2>'));
    end;

    [Test]
    procedure OtherRegionSpelling_SecondDecAlone()
    begin
        H.Same(',789', Under('time', 'de-de', '<Second dec.>'));
    end;

    [Test]
    procedure German_SecondDecLengthLowerCase()
    begin
        H.Same('        ;789', Under('timelength', 'de-DE', '<second dec.><Comma,;>'));
    end;

    [Test]
    procedure German_SecondDecCanonicalBehind()
    begin
        H.Same(';789:56', Under('time', 'de-DE', '<Second dec.><Comma,;>:<Seconds,2>'));
    end;

    [Test]
    procedure German_SecondDecWidthElement()
    begin
        H.Same(';7890', Under('time', 'de-DE', '<Second dec,5><Comma,;>'));
    end;

    // Without a report region: the element at a Length shorter than the text, and a value the code writes no point for.
    [Test]
    procedure SecondDec_ShortLengthAndNoPoint()
    begin
        H.Same(';7', Format(123456.789T, 2, '<second dec.><Comma,;>'));
        H.Same('0000', Format(120500T, 0, '<Second dec,4><Comma,;>'));
    end;
}

codeunit 79803 "NB Comma Helpers"
{
    procedure Reported(Template: Text): Text
    var
        Values: List of [Decimal];
        Value: Decimal;
        Joined: Text;
    begin
        Values.AddRange(1234.5, -1234.5, 1234567.891, 5, 0);
        foreach Value in Values do
            Joined += '~' + Format(Value, 0, Template);
        exit(Joined.TrimStart('~'));
    end;

    procedure Shown(Value: Variant; Template: Text): Text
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
    procedure RefusedString(Value: Variant; Template: Text): Text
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

    procedure Same(Want: Text; Got: Text)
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
