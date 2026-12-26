table 50100 "ADN Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Number; Integer) { }
        field(3; Choice; Option) { OptionMembers = A,B,C,D; }
        field(4; Kind; Enum "ADN Kind") { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

enum 50100 "ADN Kind"
{
    Extensible = false;

    value(0; Zero) { }
    value(1; One) { }
    value(5; Five) { }
    value(1000; Thousand) { }
}

page 50100 "ADN Card"
{
    PageType = Card;
    SourceTable = "ADN Row";

    layout
    {
        area(Content)
        {
            field(Number; Rec.Number) { }
            field(Choice; Rec.Choice) { }
            field(Kind; Rec.Kind) { }
            field(Negative; Negative) { }
            field(Big; Big) { }
            field(Dec; Dec) { }
            field(Flag; Flag) { }
            field(Moment; Moment) { }
        }
    }

    trigger OnOpenPage()
    begin
        Negative := -1;
        Big := 3000000000L;
        Dec := 1000;
        Flag := true;
        Moment := 102030T;
    end;

    var
        Negative: Option A,B;
        Big: BigInteger;
        Dec: Decimal;
        Flag: Boolean;
        Moment: Time;
}

codeunit 50100 "ADN Tests"
{
    Subtype = Test;

    local procedure Open(var Card: TestPage "ADN Card"; Number: Integer; Choice: Option A,B,C,D; Kind: Enum "ADN Kind")
    var
        Row: Record "ADN Row";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Number := Number;
        Row.Choice := Choice;
        Row.Kind := Kind;
        Row.Insert();
        Card.OpenView();
    end;

    local procedure Check(Actual: Date; Expected: Date)
    begin
        if Actual <> Expected then
            Error('got %1', Format(Actual, 0, 9));
    end;

    [Test]
    procedure FieldBoundInteger()
    var
        Card: TestPage "ADN Card";
    begin
        Open(Card, 1000, 0, "ADN Kind"::Zero);
        Check(Card.Number.AsDate(), ClosingDate(DMY2Date(14, 5, 1)));
    end;

    [Test]
    procedure FieldBoundIntegerBetweenSamples()
    var
        Card: TestPage "ADN Card";
    begin
        Open(Card, 1500001, 0, "ADN Kind"::Zero);
        Check(Card.Number.AsDate(), DMY2Date(6, 6, 2053));
    end;

    [Test]
    procedure OptionOrdinalOne()
    var
        Card: TestPage "ADN Card";
    begin
        Open(Card, 0, 1, "ADN Kind"::Zero);
        Check(Card.Choice.AsDate(), DMY2Date(2, 1, 1));
    end;

    [Test]
    procedure NegativeInteger()
    var
        Card: TestPage "ADN Card";
    begin
        Open(Card, -5, 0, "ADN Kind"::Zero);
        Check(Card.Number.AsDate(), 0D);
    end;

    [Test]
    procedure BigIntegerPastInt32()
    var
        Card: TestPage "ADN Card";
    begin
        Open(Card, 0, 0, "ADN Kind"::Zero);
        Check(Card.Big.AsDate(), 0D);
    end;

    [Test]
    procedure ZeroStaysBlank()
    var
        Card: TestPage "ADN Card";
    begin
        Open(Card, 0, 0, "ADN Kind"::Zero);
        Check(Card.Number.AsDate(), 0D);
    end;

    [Test]
    procedure DecimalStillRaises()
    var
        Card: TestPage "ADN Card";
    begin
        Open(Card, 0, 0, "ADN Kind"::Zero);
        Check(Card.Dec.AsDate(), 0D);
    end;

    [Test]
    procedure BooleanStillRaises()
    var
        Card: TestPage "ADN Card";
    begin
        Open(Card, 0, 0, "ADN Kind"::Zero);
        Check(Card.Flag.AsDate(), 0D);
    end;

    [Test]
    procedure EnumOrdinalFive()
    var
        Card: TestPage "ADN Card";
    begin
        Open(Card, 0, 0, "ADN Kind"::Five);
        Check(Card.Kind.AsDate(), 0D);
    end;

    [Test]
    procedure TimeAsDateTime()
    var
        Card: TestPage "ADN Card";
    begin
        Open(Card, 0, 0, "ADN Kind"::Zero);
        if Card.Moment.AsDateTime() <> CreateDateTime(DMY2Date(2, 1, 1), 102030T) then
            Error('got %1', Format(Card.Moment.AsDateTime(), 0, 9));
    end;

    [Test]
    procedure OptionOrdinalThreeStillRefused()
    var
        Card: TestPage "ADN Card";
    begin
        Open(Card, 0, 3, "ADN Kind"::Zero);
        Check(Card.Choice.AsDate(), 0D);
    end;

    [Test]
    procedure OptionOrdinalTwoStillRefused()
    var
        Card: TestPage "ADN Card";
    begin
        Open(Card, 0, 2, "ADN Kind"::Zero);
        Check(Card.Choice.AsDate(), DMY2Date(2, 1, 1));
    end;

    [Test]
    procedure EnumOrdinalThousandStillRefused()
    var
        Card: TestPage "ADN Card";
    begin
        Open(Card, 0, 0, "ADN Kind"::Thousand);
        Check(Card.Kind.AsDate(), ClosingDate(DMY2Date(14, 5, 1)));
    end;

    [Test]
    procedure EnumOrdinalOneStillRefused()
    var
        Card: TestPage "ADN Card";
    begin
        Open(Card, 0, 0, "ADN Kind"::One);
        Check(Card.Kind.AsDate(), 0D);
    end;

    [Test]
    procedure NegativeOptionStillRefused()
    var
        Card: TestPage "ADN Card";
    begin
        Open(Card, 0, 0, "ADN Kind"::Zero);
        Check(Card.Negative.AsDate(), 0D);
    end;
}
