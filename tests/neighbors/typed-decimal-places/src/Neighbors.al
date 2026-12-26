// Shapes next to the measured ones: each keeps main's result, or names the assumption it now runs through.
table 63290 "TDN Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Plain; Decimal) { }
        field(3; Type4; Decimal)
        {
            DecimalPlaces = 3 : 3;
            AutoFormatType = 4;
            AutoFormatExpression = 'x';
        }
        field(4; Type10Plain; Decimal)
        {
            DecimalPlaces = 3 : 3;
            AutoFormatType = 10;
            AutoFormatExpression = 'no precision';
        }
        field(5; Words; Text[50]) { }
        field(6; Whole; Integer) { }
        field(7; Big; BigInteger) { }
        field(8; Three; Decimal) { DecimalPlaces = 3 : 3; }
        field(9; AmountDp; Decimal)
        {
            DecimalPlaces = 3 : 3;
            AutoFormatType = 1;
        }
        field(10; MinimumOnly; Decimal) { DecimalPlaces = 3 :; }
        field(11; Bounded; Decimal) { MaxValue = 10; }
        field(12; Narrow; Decimal) { DecimalPlaces = 0 : 2; }
        field(13; Type5; Decimal)
        {
            DecimalPlaces = 3 : 3;
            AutoFormatType = 5;
            AutoFormatExpression = 'x';
        }
    }
}

page 63290 "TDN Card"
{
    PageType = Card;
    SourceTable = "TDN Row";
    layout
    {
        area(Content)
        {
            field(Plain; Rec.Plain) { }
            field(Type4; Rec.Type4) { }
            field(Type10Plain; Rec.Type10Plain) { }
            field(Words; Rec.Words) { }
            field(Whole; Rec.Whole) { }
            field(Big; Rec.Big) { }
            field(AmountDp; Rec.AmountDp) { }
            field(MinimumOnly; Rec.MinimumOnly) { }
            field(Bounded; Rec.Bounded) { }
            field(Wide; Rec.Narrow) { DecimalPlaces = 0 : 5; }
            field(VDec; VDec) { }
            field(Type5; Rec.Type5) { }
            field(VInt; VInt) { }
            field(Other; Other.Three) { }
        }
    }
    var
        VDec: Decimal;
        VInt: Integer;
        Other: Record "TDN Row";
}

page 63292 "TDN Card No Source"
{
    PageType = Card;
    layout
    {
        area(Content)
        {
            field(RecordVar; Row.Three) { }
        }
    }
    var
        Row: Record "TDN Row";
}

page 63291 "TDN Worksheet No Source"
{
    PageType = Worksheet;
    layout
    {
        area(Content)
        {
            field(RecordVar; Row.Three) { }
        }
    }
    var
        Row: Record "TDN Row";
}

codeunit 63290 "TDN Neighbors"
{
    Subtype = Test;

    local procedure Open(var Card: TestPage "TDN Card")
    var
        Row: Record "TDN Row";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        GlobalLanguage(1033);
        Card.OpenEdit();
    end;

    local procedure Expect(Want: Text; Got: Text)
    begin
        if Want <> Got then
            Error('want <%1> got <%2>', Want, Got);
    end;

    [Test]
    procedure UnmeasuredLanguage_TooManyPlaces()
    var
        Card: TestPage "TDN Card";
    begin
        Open(Card);
        GlobalLanguage(1040);
        Card.Plain.SetValue('1.234');
        GlobalLanguage(1033);
        Expect('1,234', Card.Plain.Value().Replace('.', ','));
    end;

    [Test]
    procedure UnmeasuredLanguage_Bound()
    var
        Card: TestPage "TDN Card";
    begin
        Open(Card);
        GlobalLanguage(1040);
        asserterror Card.Bounded.SetValue('99');
        GlobalLanguage(1033);
        Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure UnmeasuredLanguage_PageVariable()
    var
        Card: TestPage "TDN Card";
    begin
        Open(Card);
        GlobalLanguage(1040);
        asserterror Card.VDec.SetValue('abc');
        GlobalLanguage(1033);
        Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure French_TooManyPlaces()
    var
        Card: TestPage "TDN Card";
    begin
        Open(Card);
        GlobalLanguage(1036);
        asserterror Card.Plain.SetValue('1.234');
        GlobalLanguage(1033);
        Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure Danish_TooManyPlaces()
    var
        Card: TestPage "TDN Card";
    begin
        Open(Card);
        GlobalLanguage(1030);
        asserterror Card.Plain.SetValue('1.234');
        GlobalLanguage(1033);
        Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure BigInteger_1031_Separators()
    var
        Card: TestPage "TDN Card";
    begin
        Open(Card);
        GlobalLanguage(1031);
        Card.Big.SetValue('1,234');
        GlobalLanguage(1033);
        Error('%1', Card.Big.Value());
    end;

    [Test]
    procedure TextControl_ManyPlaces()
    var
        Card: TestPage "TDN Card";
    begin
        Open(Card);
        Card.Words.SetValue('1.23456');
        Expect('1.23456', Card.Words.Value());
    end;

    [Test]
    procedure Filter_ManyPlaces()
    var
        Card: TestPage "TDN Card";
    begin
        Open(Card);
        Card.Filter.SetFilter(Plain, '0..1.23456');
        Expect('0..1.23456', Card.Filter.GetFilter(Plain));
    end;

    [Test]
    procedure AssertEquals_ManyPlaces()
    var
        Card: TestPage "TDN Card";
    begin
        Open(Card);
        Card.Plain.SetValue('1.5');
        asserterror Card.Plain.AssertEquals('1.50001');
        Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure AutoFormatType4_BesideDecimalPlaces()
    var
        Card: TestPage "TDN Card";
    begin
        Open(Card);
        Card.Type4.SetValue(1.5);
        Error('%1', Card.Type4.Value());
    end;

    [Test]
    procedure AutoFormatType10_WithoutPrecision()
    var
        Card: TestPage "TDN Card";
    begin
        Open(Card);
        Card.Type10Plain.SetValue(1.5);
        Error('%1', Card.Type10Plain.Value());
    end;

    [Test]
    procedure WorksheetNoSource_RecordVariable()
    var
        Sheet: TestPage "TDN Worksheet No Source";
    begin
        Sheet.OpenEdit();
        Sheet.RecordVar.SetValue(1.5);
        Error('%1', Sheet.RecordVar.Value());
    end;

    [Test]
    procedure Integer_PlainNumber()
    var
        Card: TestPage "TDN Card";
    begin
        Open(Card);
        Card.Whole.SetValue('1234');
        Error('%1', Card.Whole.Value());
    end;

    [Test]
    procedure Code_TooManyPlaces()
    var
        Card: TestPage "TDN Card";
        Entry: Code[10];
    begin
        Open(Card);
        Entry := '1.234';
        asserterror Card.Plain.SetValue(Entry);
        Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure ValueAssign_TooManyPlaces()
    var
        Card: TestPage "TDN Card";
    begin
        Open(Card);
        asserterror Card.Plain.Value := '1.234';
        Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure RefusedSentence_PartOfACalculation()
    var
        Card: TestPage "TDN Card";
    begin
        Open(Card);
        asserterror Card.Plain.SetValue('5-3E2');
        Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure RefusedSentence_DivisionByZero()
    var
        Card: TestPage "TDN Card";
    begin
        Open(Card);
        asserterror Card.Plain.SetValue('1/0');
        Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure RefusedSentence_AsBefore()
    var
        Card: TestPage "TDN Card";
    begin
        Open(Card);
        asserterror Card.Plain.SetValue('abc');
        Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure Calculation_TwoOperators()
    var
        Card: TestPage "TDN Card";
    begin
        Open(Card);
        Card.Plain.SetValue('1+2*3');
        Error('%1', Card.Plain.Value());
    end;

    [Test]
    procedure ExponentAccepted_NowRefused()
    var
        Card: TestPage "TDN Card";
    begin
        Open(Card);
        asserterror Card.Plain.SetValue('1E3');
        Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure DecimalHandedOver_Rounded()
    var
        Card: TestPage "TDN Card";
    begin
        Open(Card);
        Card.Plain.SetValue(1.234);
        Error('%1', Card.Plain.Value());
    end;

    [Test]
    procedure TextInVariant_Parentheses()
    var
        Card: TestPage "TDN Card";
        Entry: Variant;
    begin
        Open(Card);
        Entry := '(1.5)';
        asserterror Card.Plain.SetValue(Entry);
        Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure Bound_ThreePlaces()
    var
        Card: TestPage "TDN Card";
    begin
        Open(Card);
        asserterror Card.Bounded.SetValue('-1.234+100');
        Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure Bound_TypedWithZeros()
    var
        Card: TestPage "TDN Card";
    begin
        Open(Card);
        asserterror Card.Bounded.SetValue('99.000');
        Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure Integer_Separators()
    var
        Card: TestPage "TDN Card";
    begin
        Open(Card);
        Card.Whole.SetValue('1,234');
        Error('%1', Card.Whole.Value());
    end;

    [Test]
    procedure BigInteger_ParenthesesInVariant()
    var
        Card: TestPage "TDN Card";
        Entry: Variant;
    begin
        Open(Card);
        Entry := '(5)';
        asserterror Card.Big.SetValue(Entry);
        Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure Dutch_TooManyPlaces()
    var
        Card: TestPage "TDN Card";
    begin
        Open(Card);
        GlobalLanguage(1043);
        asserterror Card.Plain.SetValue('1.234');
        GlobalLanguage(1033);
        Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure German_NotAPart()
    var
        Card: TestPage "TDN Card";
    begin
        Open(Card);
        GlobalLanguage(1031);
        asserterror Card.Plain.SetValue('abc');
        GlobalLanguage(1033);
        Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure PageVariable_CardReason()
    var
        Card: TestPage "TDN Card";
    begin
        Open(Card);
        asserterror Card.VDec.SetValue('abc');
        Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure CardNoSource_RecordVariable()
    var
        Sheet: TestPage "TDN Card No Source";
    begin
        Sheet.OpenEdit();
        Sheet.RecordVar.SetValue(1.5);
        Error('%1', Sheet.RecordVar.Value());
    end;

    [Test]
    procedure AutoFormat1_BesideDecimalPlaces()
    var
        Card: TestPage "TDN Card";
    begin
        Open(Card);
        Card.AmountDp.SetValue(1.5);
        Error('%1', Card.AmountDp.Value());
    end;

    [Test]
    procedure MinimumOnly_Places()
    var
        Card: TestPage "TDN Card";
    begin
        Open(Card);
        Card.MinimumOnly.SetValue(1.5);
        Error('%1', Card.MinimumOnly.Value());
    end;

    [Test]
    procedure ControlPlaces_AboveFieldMaximum()
    var
        Card: TestPage "TDN Card";
    begin
        Open(Card);
        Card.Wide.SetValue(1.23456);
        Error('%1', Card.Wide.Value());
    end;

    [Test]
    procedure AutoFormatType5_BesideDecimalPlaces()
    var
        Card: TestPage "TDN Card";
    begin
        Open(Card);
        asserterror Card.Type5.SetValue('1.123456');
        Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure EighteenDigits_PlainText()
    var
        Card: TestPage "TDN Card";
    begin
        Open(Card);
        Card.Wide.SetValue('1.123456000000000000001');
        Error('%1', Card.Wide.Value());
    end;

    [Test]
    procedure EmptyVariant_Integer()
    var
        Card: TestPage "TDN Card";
        Entry: Variant;
    begin
        Open(Card);
        Entry := '';
        asserterror Card.Whole.SetValue(Entry);
        Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure EmptyVariant_BigInteger()
    var
        Card: TestPage "TDN Card";
        Entry: Variant;
    begin
        Open(Card);
        Entry := '';
        asserterror Card.Big.SetValue(Entry);
        Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure EmptyVariant_IntegerVariable()
    var
        Card: TestPage "TDN Card";
        Entry: Variant;
    begin
        Open(Card);
        Entry := '';
        asserterror Card.VInt.SetValue(Entry);
        Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure TypedBlank_Integer()
    var
        Card: TestPage "TDN Card";
    begin
        Open(Card);
        Card.Whole.SetValue(' ');
        Error('%1', Card.Whole.Value());
    end;

    [Test]
    procedure SourceCard_RecordVariable()
    var
        Card: TestPage "TDN Card";
    begin
        Open(Card);
        asserterror Card.Other.SetValue('1.2345');
        Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure NoRow_IntegerText()
    var
        Row: Record "TDN Row";
        Card: TestPage "TDN Card";
    begin
        Row.DeleteAll();
        Commit();
        Card.OpenEdit();
        asserterror Card.Whole.SetValue('abc');
        Error('%1', GetLastErrorText());
    end;
}
