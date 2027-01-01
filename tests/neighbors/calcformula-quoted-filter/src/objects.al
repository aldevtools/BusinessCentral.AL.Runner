table 83400 "NQ Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; W; Integer) { }
        field(3; O; Option) { OptionMembers = Alpha,Beta,Gamma; OptionCaption = 'First,Second,Third'; }
        field(4; B; Boolean) { }
        field(5; D; Date) { }
        field(6; Big; BigInteger) { }
        field(7; G; Guid) { }
    }
    keys
    {
        key(PK; "No.") { }
    }
}

table 83401 "NQ Head"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; CodeAny; Integer) { FieldClass = FlowField; CalcFormula = sum("NQ Row".W where("No." = filter('A?'))); }
        field(3; CodeLess; Integer) { FieldClass = FlowField; CalcFormula = sum("NQ Row".W where("No." = filter('<AB'))); }
        field(4; IntMore; Integer) { FieldClass = FlowField; CalcFormula = sum("NQ Row".W where(W = filter('>2'))); }
        field(5; IntParen; Integer) { FieldClass = FlowField; CalcFormula = sum("NQ Row".W where(W = filter('(1|2)'))); }
        field(6; IntBad; Integer) { FieldClass = FlowField; CalcFormula = sum("NQ Row".W where(W = filter('abc'))); }
        field(7; OptCaption; Integer) { FieldClass = FlowField; CalcFormula = sum("NQ Row".W where(O = filter('Second'))); }
        field(8; BoolOpenOr; Integer) { FieldClass = FlowField; CalcFormula = sum("NQ Row".W where(B = filter('Yes|'))); }
        field(9; DateOne; Integer) { FieldClass = FlowField; CalcFormula = sum("NQ Row".W where(D = filter('2026-01-15'))); }
        field(10; CodePlain; Integer) { FieldClass = FlowField; CalcFormula = sum("NQ Row".W where("No." = filter('AB'))); }
        field(11; CodeUnion; Integer) { FieldClass = FlowField; CalcFormula = sum("NQ Row".W where("No." = filter('A|B'))); }
        field(12; CodePercent; Integer) { FieldClass = FlowField; CalcFormula = sum("NQ Row".W where("No." = filter('A%|B'))); }
        field(13; BigUnion; Integer) { FieldClass = FlowField; CalcFormula = sum("NQ Row".W where(Big = filter('1|2'))); }
        field(14; BigMore; Integer) { FieldClass = FlowField; CalcFormula = sum("NQ Row".W where(Big = filter('>2'))); }
        field(15; IntAt; Integer) { FieldClass = FlowField; CalcFormula = sum("NQ Row".W where(W = filter('@4'))); }
        field(16; OptAt; Integer) { FieldClass = FlowField; CalcFormula = sum("NQ Row".W where(O = filter('@Beta'))); }
        field(17; DateAt; Integer) { FieldClass = FlowField; CalcFormula = sum("NQ Row".W where(D = filter('@2026-01-15'))); }
        field(18; IntOpen; Integer) { FieldClass = FlowField; CalcFormula = sum("NQ Row".W where(W = filter('(4'))); }
        field(19; DateNoDay; Integer) { FieldClass = FlowField; CalcFormula = sum("NQ Row".W where(D = filter('2026-13-01'))); }
        field(20; GuidRange; Integer) { FieldClass = FlowField; CalcFormula = sum("NQ Row".W where(G = filter('{00000000-0000-0000-0000-000000000001}..{00000000-0000-0000-0000-000000000002}'))); }
        field(21; GuidMore; Integer) { FieldClass = FlowField; CalcFormula = sum("NQ Row".W where(G = filter('>{00000000-0000-0000-0000-000000000001}'))); }
        field(22; BoolAt; Integer) { FieldClass = FlowField; CalcFormula = sum("NQ Row".W where(B = filter('@Yes'))); }
    }
    keys
    {
        key(PK; "No.") { }
    }
}

// A TableRelation's quoted filter text is not a CalcFormula's: it keeps main's reading.
table 83403 "NQ Link"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Ref; Code[20]) { TableRelation = "NQ Row"."No." where("No." = filter('A.*')); }
    }
    keys
    {
        key(PK; "No.") { }
    }
}

codeunit 83402 "NQ Tests"
{
    Subtype = Test;

    [Test]
    procedure RelationWildcardFilterValidates()
    var
        Head: Record "NQ Head";
        Link: Record "NQ Link";
    begin
        Setup(Head);
        Add('A.1', 16, 0, false, 20260301D, 5);
        Link.Validate(Ref, 'A.1');
        if Link.Ref <> 'A.1' then
            Error('Got %1', Link.Ref);
        asserterror Link.Validate(Ref, 'B');
        if GetLastErrorText() = '' then
            Error('A value outside the filter must raise');
    end;

    local procedure Setup(var Head: Record "NQ Head")
    var
        Row: Record "NQ Row";
    begin
        Head.DeleteAll();
        Row.DeleteAll();
        Add('A', 1, 0, true, 20260101D, 1);
        Add('AB', 2, 1, false, 20260115D, 2);
        Add('AC', 4, 2, true, 20260201D, 3);
        Add('B', 8, 0, false, 20260215D, 4);
        Head."No." := 'H';
        Head.Insert();
    end;

    local procedure Add(No: Code[20]; W: Integer; O: Option; B: Boolean; D: Date; Big: BigInteger)
    var
        Row: Record "NQ Row";
    begin
        Row."No." := No;
        Row.W := W;
        Row.O := O;
        Row.B := B;
        Row.D := D;
        Row.Big := Big;
        Evaluate(Row.G, '{00000000-0000-0000-0000-00000000000' + Format(Big) + '}');
        Row.Insert();
    end;

    local procedure Same(Expected: Integer; Actual: Integer)
    begin
        if Expected <> Actual then
            Error('Expected %1, got %2', Expected, Actual);
    end;

    local procedure Raised(Code: Text; Message: Text)
    begin
        if (GetLastErrorCode() <> Code) or (GetLastErrorText() <> Message) then
            Error('Got %1 %2', GetLastErrorCode(), GetLastErrorText());
    end;

    // The tests main runs come first: a refused test flags the ones after it.
    [Test]
    procedure DateWithoutOperator()
    var
        Head: Record "NQ Head";
    begin
        Setup(Head);
        Head.CalcFields(DateOne);
        Same(2, Head.DateOne);
    end;

    [Test]
    procedure CodeWithoutOperator()
    var
        Head: Record "NQ Head";
    begin
        Setup(Head);
        Head.CalcFields(CodePlain);
        Same(2, Head.CodePlain);
    end;

    [Test]
    procedure CodeUnionPinned()
    var
        Head: Record "NQ Head";
    begin
        Setup(Head);
        Head.CalcFields(CodeUnion);
        Same(9, Head.CodeUnion);
    end;

    [Test]
    procedure GuidRangeKeepsMain()
    var
        Head: Record "NQ Head";
    begin
        Setup(Head);
        Head.CalcFields(GuidRange);
        Same(3, Head.GuidRange);
    end;

    [Test]
    procedure CodePercentKeepsMain()
    var
        Head: Record "NQ Head";
    begin
        Setup(Head);
        Head.CalcFields(CodePercent);
        // Not measured: what main gives.
        Same(8, Head.CodePercent);
    end;

    [Test]
    procedure BigIntegerUnionKeepsMain()
    var
        Head: Record "NQ Head";
    begin
        Setup(Head);
        Head.CalcFields(BigUnion);
        Same(3, Head.BigUnion);
    end;

    [Test]
    procedure CodeQuestionMark()
    var
        Head: Record "NQ Head";
    begin
        Setup(Head);
        Head.CalcFields(CodeAny);
        Same(6, Head.CodeAny);
    end;

    [Test]
    procedure CodeLessThan()
    var
        Head: Record "NQ Head";
    begin
        Setup(Head);
        Head.CalcFields(CodeLess);
        Same(1, Head.CodeLess);
    end;

    [Test]
    procedure IntegerGreaterThan()
    var
        Head: Record "NQ Head";
    begin
        Setup(Head);
        Head.CalcFields(IntMore);
        Same(12, Head.IntMore);
    end;

    [Test]
    procedure IntegerParentheses()
    var
        Head: Record "NQ Head";
    begin
        Setup(Head);
        Head.CalcFields(IntParen);
        Same(3, Head.IntParen);
    end;

    [Test]
    procedure IntegerNotAValue()
    var
        Head: Record "NQ Head";
    begin
        Setup(Head);
        asserterror Head.CalcFields(IntBad);
        Raised('InvalidFilterExpression:Evaluate', 'The value "abc" can''t be evaluated into type Integer.');
    end;

    [Test]
    procedure OptionByCaption()
    var
        Head: Record "NQ Head";
    begin
        Setup(Head);
        Head.CalcFields(OptCaption);
        Same(2, Head.OptCaption);
    end;

    [Test]
    procedure BooleanTrailingOr()
    var
        Head: Record "NQ Head";
    begin
        Setup(Head);
        asserterror Head.CalcFields(BoolOpenOr);
        Raised('InvalidFilterExpression', 'The right side of ''|'' operators cannot be empty.');
    end;

    [Test]
    procedure IntegerAtSign()
    var
        Head: Record "NQ Head";
    begin
        Setup(Head);
        asserterror Head.CalcFields(IntAt);
        Raised('InvalidFilterExpression:Evaluate', 'The value "@4" can''t be evaluated into type Integer.');
    end;

    [Test]
    procedure OptionAtSign()
    var
        Head: Record "NQ Head";
    begin
        Setup(Head);
        asserterror Head.CalcFields(OptAt);
        Raised('InvalidFilterExpression:InvalidOptionString', '''@Beta'' is not an option. The existing options are: First,Second,Third');
    end;

    [Test]
    procedure DateAtSign()
    var
        Head: Record "NQ Head";
    begin
        Setup(Head);
        asserterror Head.CalcFields(DateAt);
        if GetLastErrorCode() <> 'InvalidFilterExpression:Evaluate' then
            Error('Got %1 %2', GetLastErrorCode(), GetLastErrorText());
    end;

    [Test]
    procedure IntegerOpenParenthesis()
    var
        Head: Record "NQ Head";
    begin
        Setup(Head);
        asserterror Head.CalcFields(IntOpen);
        Raised('InvalidFilterExpression', 'A '')'' is missing.');
    end;

    [Test]
    procedure DateNoDayRaises()
    var
        Head: Record "NQ Head";
    begin
        Setup(Head);
        asserterror Head.CalcFields(DateNoDay);
        if GetLastErrorCode() <> 'InvalidFilterExpression:Evaluate' then
            Error('Got %1 %2', GetLastErrorCode(), GetLastErrorText());
    end;

    [Test]
    procedure BigIntegerGreaterKeepsMain()
    var
        Head: Record "NQ Head";
    begin
        Setup(Head);
        Head.CalcFields(BigMore);
        Same(12, Head.BigMore);
    end;

    [Test]
    procedure GuidGreaterRefused()
    var
        Head: Record "NQ Head";
    begin
        Setup(Head);
        Head.CalcFields(GuidMore);
    end;

    [Test]
    procedure BooleanAtSignRefused()
    var
        Head: Record "NQ Head";
    begin
        Setup(Head);
        Head.CalcFields(BoolAt);
    end;
}
