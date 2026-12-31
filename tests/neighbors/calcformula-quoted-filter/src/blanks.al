// Blank contents, an operator without a value, an empty side, the session language and Validate on the sum.
enum 83410 "NQB Blank"
{
    value(0; " ") { }
    value(1; A) { }
}

table 83411 "NQB Row"
{
    fields
    {
        field(1; Id; Integer) { AutoIncrement = true; }
        field(2; C; Code[10]) { }
        field(3; T; Text[10]) { }
        field(4; O; Option) { OptionMembers = " ",A,B; }
        field(5; E; Enum "NQB Blank") { }
        field(6; W; Integer) { }
        field(7; B; Boolean) { }
        field(8; Amount; Decimal) { }
    }
    keys
    {
        key(PK; Id) { }
    }
}

table 83412 "NQB Head"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; CodeBlank; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQB Row".Amount where(C = filter(' '))); }
        field(3; TextBlank; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQB Row".Amount where(T = filter('  '))); }
        field(4; OptBlank; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQB Row".Amount where(O = filter(' '))); }
        field(5; OptEmpty; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQB Row".Amount where(O = filter(''))); }
        field(6; EnumBlank; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQB Row".Amount where(E = filter(' '))); }
        field(7; TextTrail; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQB Row".Amount where(T = filter('A '))); }
        field(8; IntOuter; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQB Row".Amount where(W = filter(' 1 '))); }
        field(9; CodeFrom; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQB Row".Amount where(C = filter('>=B'))); }
        field(10; CodeGe; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQB Row".Amount where(C = filter('>='))); }
        field(11; LeftOr; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQB Row".Amount where(C = filter('|A'))); }
        field(12; IntBlank; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQB Row".Amount where(W = filter(' '))); }
        field(13; CodeLong; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQB Row".Amount where(C = filter('12345678901'))); }
        field(14; BoolEq; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQB Row".Amount where(B = filter('=Yes'))); }
        field(20; VRange; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQB Row".Amount where(T = filter('>=A&<=C'))); }
        field(21; VTwo; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQB Row".Amount where(T = filter('A&B'))); }
    }
    keys
    {
        key(PK; "No.") { }
    }
}

codeunit 83413 "NQB Tests"
{
    Subtype = Test;

    local procedure Setup(var Head: Record "NQB Head")
    var
        Row: Record "NQB Row";
    begin
        Head.DeleteAll();
        Row.DeleteAll();
        Add('', 0, 0, false, 1);
        Add('A', 1, 1, true, 2);
        Add('B', 2, 2, false, 4);
        Head.Insert();
    end;

    local procedure Add(C: Code[10]; O: Option; W: Integer; B: Boolean; Amount: Decimal)
    var
        Row: Record "NQB Row";
    begin
        Row.Id := 0;
        Row.C := C;
        Row.T := C;
        Row.O := O;
        Row.W := W;
        Row.B := B;
        Row.Amount := Amount;
        Row.Insert();
    end;

    local procedure Same(Expected: Decimal; Actual: Decimal)
    begin
        if Expected <> Actual then
            Error('Expected %1, got %2', Expected, Actual);
    end;

    local procedure Raised(Message: Text)
    begin
        if GetLastErrorText() <> Message then
            Error('Got %1 %2', GetLastErrorCode(), GetLastErrorText());
    end;

    [Test]
    procedure BlankContentsKeepTheirRows()
    var
        Head: Record "NQB Head";
    begin
        Setup(Head);
        Head.CalcFields(CodeBlank, TextBlank, OptBlank, OptEmpty, EnumBlank, TextTrail);
        Same(1, Head.CodeBlank);
        Same(1, Head.TextBlank);
        Same(1, Head.OptBlank);
        Same(1, Head.OptEmpty);
        Same(7, Head.EnumBlank);
        Same(2, Head.TextTrail);
    end;

    [Test]
    procedure RowsUnder1031()
    var
        Head: Record "NQB Head";
        Language: Integer;
    begin
        Setup(Head);
        Language := GlobalLanguage();
        GlobalLanguage(1031);
        Head.CalcFields(CodeFrom);
        GlobalLanguage(Language);
        Same(4, Head.CodeFrom);
    end;

    [Test]
    procedure OuterBlanksOfANumberGo()
    var
        Head: Record "NQB Head";
    begin
        Setup(Head);
        Head.CalcFields(IntOuter);
        Same(2, Head.IntOuter);
    end;

    [Test]
    procedure OperatorWithoutValueRaises()
    var
        Head: Record "NQB Head";
    begin
        Setup(Head);
        asserterror Head.CalcFields(CodeGe);
        Raised('A value is expected after the ''>=''.');
    end;

    [Test]
    procedure EmptySideRaises()
    var
        Head: Record "NQB Head";
    begin
        Setup(Head);
        asserterror Head.CalcFields(LeftOr);
        Raised('The left side of ''|'' operators cannot be empty.');
    end;

    [Test]
    procedure BlankIsNoIntegerRaises()
    var
        Head: Record "NQB Head";
    begin
        Setup(Head);
        asserterror Head.CalcFields(IntBlank);
        Raised('The value " " can''t be evaluated into type Integer.');
    end;

    [Test]
    procedure TooLongRaisesUnder1031()
    var
        Head: Record "NQB Head";
    begin
        Setup(Head);
        GlobalLanguage(1031);
        asserterror Head.CalcFields(CodeLong);
        Raised('The length of the string is 11, but it must be less than or equal to 10 characters. Value: 12345678901');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure ValidateRangeGivesTheLowestValue()
    var
        Head: Record "NQB Head";
        Row: Record "NQB Row";
    begin
        Setup(Head);
        Head.Validate(VRange, 100);
        Row.FindLast();
        if Row.T <> 'A' then
            Error('Got %1', Row.T);
    end;

    [Test]
    procedure ValidateTwoValuesRaises()
    var
        Head: Record "NQB Head";
    begin
        Setup(Head);
        asserterror Head.Validate(VTwo, 100);
        Raised('Cannot validate FlowField. The expression ''A&B'' must be a single value or an inclusive range of permitted values such as A..Z.');
    end;

    // The refused tests come last: a refused test flags the ones after it.
    [Test]
    procedure OperatorWithoutValueUnder1031()
    var
        Head: Record "NQB Head";
    begin
        Setup(Head);
        GlobalLanguage(1031);
        asserterror Head.CalcFields(CodeGe);
    end;

    [Test]
    procedure EmptySideUnder1031()
    var
        Head: Record "NQB Head";
    begin
        Setup(Head);
        GlobalLanguage(1031);
        asserterror Head.CalcFields(LeftOr);
    end;

    [Test]
    procedure BlankIsNoIntegerUnder1031()
    var
        Head: Record "NQB Head";
    begin
        Setup(Head);
        GlobalLanguage(1031);
        asserterror Head.CalcFields(IntBlank);
    end;

    [Test]
    procedure BooleanOperatorUnder1031()
    var
        Head: Record "NQB Head";
    begin
        Setup(Head);
        GlobalLanguage(1031);
        Head.CalcFields(BoolEq);
    end;

    [Test]
    procedure OperatorUnder1036()
    var
        Head: Record "NQB Head";
    begin
        Setup(Head);
        GlobalLanguage(1036);
        Head.CalcFields(CodeFrom);
    end;

    [Test]
    procedure ValidateTwoValuesUnder1031()
    var
        Head: Record "NQB Head";
    begin
        Setup(Head);
        GlobalLanguage(1031);
        asserterror Head.Validate(VTwo, 100);
    end;
}
