// An interface argument with a later argument that does something: which of the two comes first. The outcome text is the
// one of Cells.al.
interface "IWide Try" extends "IShape Try"
{
    procedure Width(): Integer;
}

codeunit 77235 "NB TA Later Tests"
{
    Subtype = Test;

    var
        GlobalShape: Interface "IShape Try";
        Ran: Boolean;
        Ended: Boolean;
        Trace: Text;
        Outcome: Text;

    [Test]
    procedure Later_Plain()
    var
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror Finish(PlainShapeNumber(Shape, Traced(2)) = 3);
        Check('raised|2;|Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Later_PlainStatement()
    var
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror PlainShapeNumber(Shape, Traced(2));
        Check('raised|2;|Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Later_PlainOtherCodeunit()
    var
        Other: Codeunit "NB TA Other";
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror Finish(Other.PlainOtherNumber(Shape, Traced(2)) = 3);
        Check('raised|2;|Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Later_PlainVariant()
    var
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror Finish(PlainVariantNumber(Shape, Traced(2)) = 3);
        Check('raised||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Later_TryVariant()
    var
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror Finish(TryVariantNumber(Shape, Traced(2)));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Later_TryStatement()
    var
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror
        begin
            TryShapeNumber(Shape, Traced(2));
            Finish(true);
        end;
        Check('raised|2;|Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Later_TryRaises()
    var
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror Finish(TryShapeNumber(Shape, Raises()));
        Check('No|No|r;|The argument raises|Dialog');
    end;

    [Test]
    procedure Later_TryDividesByZero()
    var
        Shape: Interface "IShape Try";
        Zero: Integer;
    begin
        Start();
        asserterror Finish(TryShapeNumber(Shape, 1 div Zero));
        Check('raised||Attempted to divide by zero.|AL:DivideByZero');
    end;

    [Test]
    procedure Later_PlainRaises()
    var
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror Finish(PlainShapeNumber(Shape, Raises()) = 3);
        Check('raised|r;|The argument raises|Dialog');
    end;

    [Test]
    procedure Later_TryFormat()
    var
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror Finish(TryTextNumber(Format(Shape), Traced(2)));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Later_TryArrayElement()
    var
        Shapes: array[2] of Interface "IShape Try";
    begin
        Start();
        asserterror Finish(TryShapeNumber(Shapes[2], Traced(2)));
        Check('No|No|2;|Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Later_TryFunctionResult()
    begin
        Start();
        asserterror Finish(TryShapeNumber(NeverAssigned(), Traced(2)));
        Check('No|No|n;2;|Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Later_TrySetsTheVariable()
    begin
        Start();
        Clear(GlobalShape);
        asserterror Finish(TryShapeNumber(GlobalShape, SetsGlobal()));
        Check('Yes|Yes|set;s4;||');
    end;

    [Test]
    procedure Later_TryClearsTheVariable()
    var
        Square: Codeunit "NB TA Square";
    begin
        Start();
        GlobalShape := Square;
        asserterror Finish(TryShapeNumber(GlobalShape, ClearsGlobal()));
        Check('No|No|clear;|Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Later_PlainSetsTheVariable()
    begin
        Start();
        Clear(GlobalShape);
        asserterror Finish(PlainShapeNumber(GlobalShape, SetsGlobal()) = 3);
        Check('Yes|No|set;p;s4;||');
    end;

    [Test]
    procedure Later_PlainClearsTheVariable()
    var
        Square: Codeunit "NB TA Square";
    begin
        Start();
        GlobalShape := Square;
        asserterror Finish(PlainShapeNumber(GlobalShape, ClearsGlobal()) = 3);
        Check('raised|clear;|Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Later_Assigned_IsServed()
    var
        Square: Codeunit "NB TA Square";
        Shape: Interface "IShape Try";
    begin
        Start();
        Shape := Square;
        asserterror Finish(TryShapeNumber(Shape, Traced(2)));
        Check('Yes|Yes|2;s4;||');
    end;

    // ---- not measured on BC: the expected text is what main gives
    [Test]
    procedure NotMeasured_TableProcedure()
    var
        Row: Record "NB TA Row";
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror Finish(Row.PlainRowNumber(Shape, Traced(2)) = 3);
        Check('raised||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure NotMeasured_ExtendedInterface()
    var
        Wide: Interface "IWide Try";
    begin
        Start();
        asserterror Finish(PlainShapeNumber(Wide, Traced(2)) = 3);
        Check('raised||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure NotMeasured_DictionaryValue()
    var
        Square: Codeunit "NB TA Square";
        Shapes: Dictionary of [Integer, Interface "IShape Try"];
        Shape: Interface "IShape Try";
    begin
        Start();
        Shape := Square;
        Shapes.Add(1, Shape);
        asserterror Finish(PlainShapeNumber(Shapes.Get(1), Traced(2)) = 3);
        Check('Yes|No|2;p;s4;||');
    end;

    [TryFunction]
    local procedure TryShapeNumber(Shape: Interface "IShape Try"; N: Integer)
    begin
        Ran := true;
        Trace += 's' + Format(Shape.Sides()) + ';';
    end;

    [TryFunction]
    local procedure TryVariantNumber(V: Variant; N: Integer)
    begin
        Ran := true;
    end;

    [TryFunction]
    local procedure TryTextNumber(T: Text; N: Integer)
    begin
        Ran := true;
    end;

    local procedure PlainShapeNumber(Shape: Interface "IShape Try"; N: Integer): Integer
    begin
        Trace += 'p;';
        Trace += 's' + Format(Shape.Sides()) + ';';
        exit(3);
    end;

    local procedure PlainVariantNumber(V: Variant; N: Integer): Integer
    begin
        Trace += 'p;';
        exit(3);
    end;

    local procedure NeverAssigned(): Interface "IShape Try"
    begin
        Trace += 'n;';
    end;

    local procedure SetsGlobal(): Integer
    var
        Square: Codeunit "NB TA Square";
    begin
        Trace += 'set;';
        GlobalShape := Square;
    end;

    local procedure ClearsGlobal(): Integer
    begin
        Trace += 'clear;';
        Clear(GlobalShape);
    end;

    local procedure Raises(): Integer
    begin
        Trace += 'r;';
        Error('The argument raises');
    end;

    local procedure Traced(N: Integer): Integer
    begin
        Trace += Format(N) + ';';
        exit(N);
    end;

    local procedure YesNo(B: Boolean): Text
    begin
        if B then
            exit('Yes');
        exit('No');
    end;

    local procedure Start()
    begin
        ClearLastError();
        Ran := false;
        Ended := false;
        Trace := '';
        Outcome := '';
    end;

    local procedure Finish(Ok: Boolean)
    begin
        Ended := true;
        Outcome := YesNo(Ok) + '|' + YesNo(Ran) + '|' + Trace + '|' + GetLastErrorText() + '|' + GetLastErrorCode();
        Error('end');
    end;

    local procedure Check(Expected: Text)
    begin
        if not Ended then
            Outcome := 'raised|' + Trace + '|' + GetLastErrorText() + '|' + GetLastErrorCode();
        if Outcome <> Expected then
            Error('%1', Outcome);
    end;
}
