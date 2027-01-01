// Validate on Text and Date sources, and filter('') per field type and path.
enum 83420 "NQV Blank"
{
    value(0; " ") { }
    value(1; A) { }
}

enum 83421 "NQV Member"
{
    value(0; Alpha) { }
    value(1; Beta) { }
}

table 83422 "NQV Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; T; Text[10]) { }
        field(3; DT; Date) { }
        field(4; W; Integer) { }
        field(5; B; Boolean) { }
        field(6; G; Guid) { }
        field(7; O; Option) { OptionMembers = " ",A,B; }
        field(8; E; Enum "NQV Blank") { }
        field(9; N; Enum "NQV Member") { }
        field(10; Amount; Decimal) { }
        field(11; C; Code[10]) { }
    }
    keys { key(PK; Id) { } }
}

table 83423 "NQV Head"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; TBang; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQV Row".Amount where(T = filter('!AB'))); }
        field(3; TUpper; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQV Row".Amount where(T = filter('A..C&<>A'))); }
        field(4; TUnion; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQV Row".Amount where(T = filter('C|B|AB'))); }
        field(5; TNot; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQV Row".Amount where(T = filter('<>AB'))); }
        field(6; DEq; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQV Row".Amount where(DT = filter('=2026-02-01'))); }
        field(7; DParen; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQV Row".Amount where(DT = filter('(2026-02-01..2026-03-01)'))); }
        field(8; DBlank; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQV Row".Amount where(DT = filter(' '))); }
        field(9; EInt; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQV Row".Amount where(W = filter(''))); }
        field(10; EBool; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQV Row".Amount where(B = filter(''))); }
        field(11; EGuid; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQV Row".Amount where(G = filter(''))); }
        field(12; EDate; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQV Row".Amount where(DT = filter(''))); }
        field(13; EOpt; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQV Row".Amount where(O = filter(''))); }
        field(14; EEnumNoBlank; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQV Row".Amount where(N = filter(''))); }
        field(15; EEnumBlank; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQV Row".Amount where(E = filter(''))); }
        field(16; OSpace; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQV Row".Amount where(O = filter(' '))); }
        field(17; TKeyOrder; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQV Row".Amount where(T = filter('C|b'))); }
        field(18; TBelow; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQV Row".Amount where(T = filter('A..C&<>a'))); }
        field(19; CHyphen; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQV Row".Amount where(C = filter('A-B|AA'))); }
        field(20; CFilter; Code[10]) { FieldClass = FlowFilter; }
        field(21; CFlow; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQV Row".Amount where(C = field(CFilter))); }
        field(22; QTouch; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQV Row".Amount where(C = filter('..A-B|AB'))); }
        field(23; QBelow; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQV Row".Amount where(C = filter('A-B..AC&<>AB'))); }
        field(24; QAbove; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQV Row".Amount where(C = filter('A..AB&<>A-B'))); }
        field(25; QUnder; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQV Row".Amount where(C = filter('..AB|A-B'))); }
        field(26; UTouch; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQV Row".Amount where(C = filter('AB' | ..'A-B'))); }
        field(27; UBelow; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQV Row".Amount where(C = filter('A-B'..'AC' & <> 'AB'))); }
        field(28; UUnder; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQV Row".Amount where(C = filter(..'AB' | 'A-B'))); }
        field(29; QParenAbove; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQV Row".Amount where(C = filter('(A-B..AB)&<>A-B'))); }
        field(30; QParenTouch; Decimal) { FieldClass = FlowField; CalcFormula = sum("NQV Row".Amount where(C = filter('(..A-B|AB)'))); }
    }
    keys { key(PK; "No.") { } }
}

codeunit 83424 "NQV Tests"
{
    Subtype = Test;

    local procedure Setup(var Head: Record "NQV Head")
    var
        Row: Record "NQV Row";
    begin
        GlobalLanguage(1033);
        Head.DeleteAll();
        Row.DeleteAll();
    end;

    local procedure Made(T: Text[10]; DT: Date)
    var
        Row: Record "NQV Row";
    begin
        Row.FindFirst();
        if (Row.Count() <> 1) or (Row.T <> T) or (Row.DT <> DT) or (Row.O <> 0) then
            Error('Got T=%1 DT=%2 O=%3 of %4 rows', Row.T, Row.DT, Row.O, Row.Count());
    end;

    local procedure Raised(Expected: Text)
    begin
        if GetLastErrorText() <> Expected then
            Error('Got %1', GetLastErrorText());
    end;

    [Test]
    procedure TextExclamationIsText()
    var
        Head: Record "NQV Head";
    begin
        Setup(Head);
        Head.Validate(TBang, 7);
        Made('!AB', 0D);
    end;

    [Test]
    procedure TextExcludedLowerBoundGivesTheUpper()
    var
        Head: Record "NQV Head";
    begin
        Setup(Head);
        Head.Validate(TUpper, 7);
        Made('C', 0D);
    end;

    [Test]
    procedure TextUnionGivesTheLowest()
    var
        Head: Record "NQV Head";
    begin
        Setup(Head);
        Head.Validate(TUnion, 7);
        Made('AB', 0D);
    end;

    [Test]
    procedure TextExclusionRaises()
    var
        Head: Record "NQV Head";
    begin
        Setup(Head);
        asserterror Head.Validate(TNot, 7);
        Raised('Cannot validate FlowField. The expression ''<>AB'' must be a single value or an inclusive range of permitted values such as A..Z.');
    end;

    [Test]
    procedure DateEquals()
    var
        Head: Record "NQV Head";
    begin
        Setup(Head);
        Head.Validate(DEq, 7);
        Made('', 20260201D);
    end;

    [Test]
    procedure DateRangeInParentheses()
    var
        Head: Record "NQV Head";
    begin
        Setup(Head);
        Head.Validate(DParen, 7);
        Made('', 20260201D);
    end;

    [Test]
    procedure DateBlanksWriteNoDate()
    var
        Head: Record "NQV Head";
    begin
        Setup(Head);
        Head.Validate(DBlank, 7);
        Made('', 0D);
    end;

    [Test]
    procedure EmptyOnDateWritesNoDate()
    var
        Head: Record "NQV Head";
    begin
        Setup(Head);
        Head.Validate(EDate, 7);
        Made('', 0D);
    end;

    [Test]
    procedure EmptyOnOptionWithBlankWritesIt()
    var
        Head: Record "NQV Head";
    begin
        Setup(Head);
        Head.Validate(EOpt, 7);
        Made('', 0D);
    end;

    [Test]
    procedure EmptyOnIntegerRaises()
    var
        Head: Record "NQV Head";
    begin
        Setup(Head);
        asserterror Head.Validate(EInt, 7);
        Raised('The value "" can''t be evaluated into type Integer.');
    end;

    [Test]
    procedure EmptyOnEnumWithoutBlankRaises()
    var
        Head: Record "NQV Head";
    begin
        Setup(Head);
        asserterror Head.Validate(EEnumNoBlank, 7);
        Raised(''''' is not an option. The existing options are: Alpha,Beta');
    end;

    [Test]
    procedure EmptyOnBooleanRaisesAtCalcFields()
    var
        Head: Record "NQV Head";
    begin
        Setup(Head);
        asserterror Head.CalcFields(EBool);
        Raised('The value "" can''t be evaluated into type Boolean.');
    end;

    [Test]
    procedure EmptyOnGuidRaisesAtAutoCalc()
    var
        Head: Record "NQV Head";
    begin
        Setup(Head);
        Head.Insert();
        Head.SetAutoCalcFields(EGuid);
        asserterror Head.Get(0);
        Raised('Invalid format of GUID string. The correct format of the GUID string is: CDEF7890-ABCD-0123-1234-567890ABCDEF where 0-9, A-F symbolizes hexadecimal digits.');
    end;

    // The refused tests come last: a refused test flags the ones after it.
    [Test]
    procedure EmptyOnEnumWithBlankAtValidate()
    var
        Head: Record "NQV Head";
    begin
        Setup(Head);
        Head.Validate(EEnumBlank, 7);
    end;

    [Test]
    procedure BlankOnOptionAtValidate()
    var
        Head: Record "NQV Head";
    begin
        Setup(Head);
        Head.Validate(OSpace, 7);
    end;

    [Test]
    procedure TextUnionFollowsTheKeyOrder()
    var
        Head: Record "NQV Head";
    begin
        Setup(Head);
        Head.Validate(TKeyOrder, 7);
        Made('b', 0D);
    end;

    [Test]
    procedure TextValueLeftOutBelowTheRange()
    var
        Head: Record "NQV Head";
    begin
        Setup(Head);
        Head.Validate(TBelow, 7);
        Made('A', 0D);
    end;

    [Test]
    procedure CodeUnionFollowsTheKeyOrder()
    var
        Head: Record "NQV Head";
        Row: Record "NQV Row";
    begin
        Setup(Head);
        Head.Validate(CHyphen, 7);
        Row.FindFirst();
        if Row.C <> 'AA' then
            Error('Got C=%1', Row.C);
    end;

    [Test]
    procedure CodeFlowFilterUnionFollowsTheKeyOrder()
    var
        Head: Record "NQV Head";
        Row: Record "NQV Row";
    begin
        Setup(Head);
        Head.SetFilter(CFilter, 'B|Ä');
        Head.Validate(CFlow, 7);
        Row.FindFirst();
        if Row.C <> 'Ä' then
            Error('Got C=%1', Row.C);
    end;

    local procedure Code(Expected: Code[10])
    var
        Row: Record "NQV Row";
    begin
        Row.FindFirst();
        if (Row.Count() <> 1) or (Row.C <> Expected) then
            Error('Got C=%1', Row.C);
    end;

    local procedure Flow(Filter: Text; Expected: Code[10])
    var
        Head: Record "NQV Head";
    begin
        Setup(Head);
        Head.SetFilter(CFilter, Filter);
        Head.Validate(CFlow, 7);
        Code(Expected);
    end;

    [Test]
    procedure CodeQuotedTouchingUnionGivesTheUpper()
    var
        Head: Record "NQV Head";
    begin
        Setup(Head);
        Head.Validate(QTouch, 7);
        Code('A-B');
    end;

    [Test]
    procedure CodeQuotedValueBelowInKeyOrder()
    var
        Head: Record "NQV Head";
    begin
        Setup(Head);
        Head.Validate(QBelow, 7);
        Code('A-B');
    end;

    [Test]
    procedure CodeQuotedValueAboveInKeyOrder()
    var
        Head: Record "NQV Head";
    begin
        Setup(Head);
        Head.Validate(QAbove, 7);
        Code('A');
    end;

    [Test]
    procedure CodeQuotedValueUnderTheUpperBound()
    var
        Head: Record "NQV Head";
    begin
        Setup(Head);
        Head.Validate(QUnder, 7);
        Code('AB');
    end;

    [Test]
    procedure CodeFilterTouchingUnionGivesTheUpper()
    var
        Head: Record "NQV Head";
    begin
        Setup(Head);
        Head.Validate(UTouch, 7);
        Code('A-B');
    end;

    [Test]
    procedure CodeFilterValueBelowInKeyOrder()
    var
        Head: Record "NQV Head";
    begin
        Setup(Head);
        Head.Validate(UBelow, 7);
        Code('A-B');
    end;

    [Test]
    procedure CodeFilterValueUnderTheUpperBound()
    var
        Head: Record "NQV Head";
    begin
        Setup(Head);
        Head.Validate(UUnder, 7);
        Code('AB');
    end;

    [Test]
    procedure CodeFlowFilterTouchingUnionGivesTheUpper()
    begin
        Flow('AB|..A-B', 'A-B');
    end;

    [Test]
    procedure CodeFlowFilterValueBelowInKeyOrder()
    begin
        Flow('A-B..AC&<>AB', 'A-B');
    end;

    [Test]
    procedure CodeFlowFilterValueUnderTheUpperBound()
    begin
        Flow('..AB|A-B', 'AB');
    end;

    [Test]
    procedure CodeParenthesizedValueAboveIsNotRun()
    var
        Head: Record "NQV Head";
    begin
        Setup(Head);
        Head.Validate(QParenAbove, 7);
        Code('AB');
    end;

    [Test]
    procedure CodeParenthesizedTouchingUnionIsNotRun()
    var
        Head: Record "NQV Head";
    begin
        Setup(Head);
        Head.Validate(QParenTouch, 7);
        Code('A-B');
    end;
}
