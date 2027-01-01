// Each test writes what its call did: `<result>|<body ran>|<trace>|<text>|<code>` when the error was trapped, and
// `raised|<trace>|<text>|<code>` when it left the statement.
table 77230 "NB TA Row"
{
    TableType = Temporary;

    fields
    {
        field(1; "No."; Integer)
        {
        }
    }

    [TryFunction]
    procedure TryRow(Shape: Interface "IShape Try")
    begin
    end;

    procedure PlainRowNumber(Shape: Interface "IShape Try"; N: Integer): Integer
    begin
        exit(3);
    end;
}

codeunit 77231 "NB TA Square" implements "IShape Try"
{
    procedure Sides(): Integer
    begin
        exit(4);
    end;
}

codeunit 77232 "NB TA Other"
{
    [TryFunction]
    procedure TryOther(Shape: Interface "IShape Try"; var Ran: Boolean)
    begin
        Ran := true;
    end;

    procedure PlainOther(Shape: Interface "IShape Try"): Integer
    begin
        exit(3);
    end;

    procedure PlainOtherNumber(Shape: Interface "IShape Try"; N: Integer): Integer
    begin
        exit(3);
    end;
}

codeunit 77233 "NB TA Tests"
{
    Subtype = Test;

    var
        GlobalShape: Interface "IShape Try";
        Ran: Boolean;
        Ended: Boolean;
        Trace: Text;
        Outcome: Text;

    // ---- the reporter's cells
    [Test]
    procedure Local_IgnoringBody()
    var
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror Finish(TryIgnore(Shape));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Local_UsingBody()
    var
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror Finish(TryUse(Shape));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Assigned_IsServed()
    var
        Square: Codeunit "NB TA Square";
        Shape: Interface "IShape Try";
    begin
        Start();
        Shape := Square;
        asserterror Finish(TryUse(Shape));
        Check('Yes|Yes|||');
    end;

    [Test]
    procedure OtherCodeunit()
    var
        Other: Codeunit "NB TA Other";
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror Finish(Other.TryOther(Shape, Ran));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure ArrayElement()
    var
        Shapes: array[2] of Interface "IShape Try";
    begin
        Start();
        asserterror Finish(TryIgnore(Shapes[2]));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure EarlierArgumentCalls()
    var
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror Finish(TryNumberShape(Traced(1), Shape));
        Check('No|No|1;|Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Statement_Raises()
    var
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror
        begin
            TryIgnore(Shape);
            Finish(true);
        end;
        Check('raised||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure ByVar_UsingBody()
    var
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror Finish(TryVar(Shape));
        Check('No|Yes||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure PlainProcedure_Raises()
    var
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror Finish(Plain(Shape) = 3);
        Check('raised||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure DivisionByZero_Raises()
    var
        Zero: Integer;
    begin
        Start();
        asserterror Finish(TryNumber(1 div Zero));
        Check('raised||Attempted to divide by zero.|AL:DivideByZero');
    end;

    // ---- other sources of the unset interface
    [Test]
    procedure LaterArgumentCalls()
    var
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror Finish(TryShapeNumber(Shape, Traced(2)));
        Check('No|No|2;|Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure FunctionResult_NeverAssigned()
    begin
        Start();
        asserterror Finish(TryIgnore(NeverAssigned()));
        Check('No|No|n;|Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure FunctionResult_ExitOfUnset()
    begin
        Start();
        asserterror Finish(TryIgnore(ExitsUnset()));
        Check('No|No|e;|Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure GlobalVariable()
    begin
        Start();
        asserterror Finish(TryIgnore(GlobalShape));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure ClearedVariable()
    var
        Square: Codeunit "NB TA Square";
        Shape: Interface "IShape Try";
    begin
        Start();
        Shape := Square;
        Clear(Shape);
        asserterror Finish(TryIgnore(Shape));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure VariantParameter()
    var
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror Finish(TryVariant(Shape));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure TableProcedure()
    var
        Row: Record "NB TA Row";
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror Finish(Row.TryRow(Shape));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    // ---- other places of the call
    [Test]
    procedure InIf()
    var
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror
            if TryIgnore(Shape) then
                Finish(true)
            else
                Finish(false);
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure InIfNot()
    var
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror
            if not TryIgnore(Shape) then
                Finish(false)
            else
                Finish(true);
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure InExpression_Or()
    var
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror Finish(TryIgnore(Shape) or (Traced(3) = 4));
        Check('No|No|3;|Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure InExpression_And()
    var
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror Finish(TryIgnore(Shape) and (Traced(3) = 3));
        Check('No|No|3;|Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure InExit()
    var
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror Finish(ExitsTry(Shape));
        Check('No|No|x;|Interface not initialized|InvalidOperation');
    end;

    // No BC value (BC on Linux crashes the test): main's answer.
    [Test]
    procedure NotMeasured_ArgumentOfTryFunction()
    var
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror Finish(TryBoolean(TryIgnore(Shape)));
        Check('raised||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Nested_InPlain()
    var
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror Finish(PlainBoolean(TryIgnore(Shape)));
        Check('No|No|b No;|Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Nested_ThroughProcedure()
    var
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror Finish(TryBoolean(ExitsTry(Shape)));
        Check('Yes|Yes|x;b No;|Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Nested_Statement()
    var
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror
        begin
            TryBoolean(TryIgnore(Shape));
            Finish(true);
        end;
        Check('Yes|Yes|b No;|Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure InsideTryFunctionBody()
    begin
        Start();
        asserterror Finish(TryOuter());
        Check('Yes|No|o No;|Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure RepeatedCall()
    var
        Shape: Interface "IShape Try";
        I: Integer;
    begin
        Start();
        for I := 1 to 3 do
            if not TryIgnore(Shape) then
                Trace += Format(I) + ';';
        asserterror Finish(TryIgnore(Shape));
        Check('No|No|1;2;3;|Interface not initialized|InvalidOperation');
    end;

    // ---- the read sits deeper in the argument
    [Test]
    procedure Deeper_PlainProcedureOfArgument()
    var
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror Finish(TryNumber(Plain(Shape)));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Deeper_OtherCodeunitProcedure()
    var
        Other: Codeunit "NB TA Other";
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror Finish(TryNumber(Other.PlainOther(Shape)));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Deeper_Format()
    var
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror Finish(TryText(Format(Shape)));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Deeper_CallOnUnset()
    var
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror Finish(TryNumber(Shape.Sides()));
        Check('No|No||Interface not initialized|InvalidOperation');
    end;

    [Test]
    procedure Deeper_ListContains()
    var
        Shapes: List of [Interface "IShape Try"];
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror Finish(TryBoolean(Shapes.Contains(Shape)));
        Check('No|No||The function is not supported on lists of type ''Microsoft.Dynamics.Nav.Runtime.NavInterfaceHandle''.|NotSupportedOperation');
    end;

    // ---- other errors of the argument expression itself: BC's value; main and the head both still raise the ones BC traps
    [Test]
    procedure Error_Modulo()
    var
        Zero: Integer;
    begin
        Start();
        asserterror Finish(TryNumber(1 mod Zero));
        Check('raised||Attempted to divide by zero.|AL:DivideByZero');
    end;

    [Test]
    procedure Error_DecimalDivision()
    var
        Zero: Decimal;
    begin
        Start();
        asserterror Finish(TryDecimal(1 / Zero));
        Check('raised||Attempted to divide by zero.|AL:DivideByZero');
    end;

    [Test]
    procedure Error_IntegerOverflow()
    var
        Big: Integer;
    begin
        Start();
        Big := 2147483647;
        asserterror Finish(TryNumber(Big + 1));
        Check('raised||Arithmetic operation resulted in an overflow.|AL:Overflow');
    end;

    [Test]
    procedure Error_ArrayIndex()
    var
        Numbers: array[2] of Integer;
        I: Integer;
    begin
        Start();
        I := 3;
        asserterror Finish(TryNumber(Numbers[I]));
        Check('No|No||Index out of bounds.|IndexOutOfBounds');
    end;

    [Test]
    procedure Error_ListGet()
    var
        Numbers: List of [Integer];
    begin
        Start();
        asserterror Finish(TryNumber(Numbers.Get(3)));
        Check('No|No||An invalid argument was passed to a ''List'' data type method.|ArgumentOutOfRange');
    end;

    [Test]
    procedure Error_DictionaryGet()
    var
        Numbers: Dictionary of [Text, Integer];
    begin
        Start();
        asserterror Finish(TryNumber(Numbers.Get('x')));
        Check('No|No||The given key was not present in the dictionary.|KeyNotFound');
    end;

    [Test]
    procedure Error_CopyStr()
    var
        I: Integer;
    begin
        Start();
        asserterror Finish(TryText(CopyStr('abc', I)));
        Check('No|No||The value of COPYSTR parameter 2 is outside of the permitted range. The current value is: 0. The permitted range is: from 1 to 2048.|OutsidePermittedRange');
    end;

    [Test]
    procedure Error_SelectStr()
    begin
        Start();
        asserterror Finish(TryText(SelectStr(5, 'a,b')));
        Check('No|No||The SELECTSTR comma-string a,b does not contain a value for index 5.|InvalidStringFormat');
    end;

    [Test]
    procedure Error_Date()
    begin
        Start();
        asserterror Finish(TryDate(DMY2Date(32, 1, 2020)));
        Check('No|No||The value of DMY2Date parameter 1 is outside of the permitted range. The current value is: 32. The permitted range is: from 1 to 31.|OutsidePermittedRange');
    end;

    [Test]
    procedure Error_VariantIntoInteger()
    var
        V: Variant;
    begin
        Start();
        V := 'abc';
        asserterror Finish(TryNumber(V));
        Check('No|No||The expression Variant cannot be type-converted to a Integer value.|TypeConversion:Format');
    end;

    [Test]
    procedure Error_RecordRefClosed()
    var
        Ref: RecordRef;
    begin
        Start();
        asserterror Finish(TryNumber(Ref.Count()));
        Check('No|No||The record is not open.|RecordNotOpened');
    end;

    [Test]
    procedure Error_JsonNull()
    var
        Token: JsonToken;
    begin
        Start();
        asserterror Finish(TryNumber(Token.AsValue().AsInteger()));
        Check('No|No||Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavJsonValue to System.Int32.|Conversion');
    end;

    [Test]
    procedure Error_InterfaceCast()
    var
        Shape: Interface "IShape Try";
    begin
        Start();
        asserterror Finish(TryIgnore(Shape as "IShape Try"));
        Check('No|No||The expression cannot be the target interface.|UnableToCast');
    end;

    // ---- helpers
    [TryFunction]
    local procedure TryIgnore(Shape: Interface "IShape Try")
    begin
        Ran := true;
    end;

    [TryFunction]
    local procedure TryUse(Shape: Interface "IShape Try")
    begin
        Ran := true;
        if Shape.Sides() = 0 then;
    end;

    [TryFunction]
    local procedure TryVar(var Shape: Interface "IShape Try")
    begin
        Ran := true;
        if Shape.Sides() = 0 then;
    end;

    [TryFunction]
    local procedure TryNumberShape(N: Integer; Shape: Interface "IShape Try")
    begin
        Ran := true;
    end;

    [TryFunction]
    local procedure TryShapeNumber(Shape: Interface "IShape Try"; N: Integer)
    begin
        Ran := true;
    end;

    [TryFunction]
    local procedure TryVariant(V: Variant)
    begin
        Ran := true;
    end;

    [TryFunction]
    local procedure TryNumber(N: Integer)
    begin
        Ran := true;
    end;

    [TryFunction]
    local procedure TryDecimal(D: Decimal)
    begin
        Ran := true;
    end;

    [TryFunction]
    local procedure TryText(T: Text)
    begin
        Ran := true;
    end;

    [TryFunction]
    local procedure TryDate(D: Date)
    begin
        Ran := true;
    end;

    [TryFunction]
    local procedure TryBoolean(B: Boolean)
    begin
        Ran := true;
        Trace += 'b ' + YesNo(B) + ';';
    end;

    [TryFunction]
    local procedure TryOuter()
    var
        Shape: Interface "IShape Try";
        Ok: Boolean;
    begin
        Ok := TryIgnore(Shape);
        Trace += 'o ' + YesNo(Ok) + ';';
    end;

    local procedure PlainBoolean(B: Boolean): Boolean
    begin
        Trace += 'b ' + YesNo(B) + ';';
        exit(B);
    end;

    local procedure ExitsTry(var Shape: Interface "IShape Try"): Boolean
    begin
        Trace += 'x;';
        exit(TryIgnore(Shape));
    end;

    local procedure NeverAssigned(): Interface "IShape Try"
    begin
        Trace += 'n;';
    end;

    local procedure ExitsUnset(): Interface "IShape Try"
    var
        Shape: Interface "IShape Try";
    begin
        Trace += 'e;';
        exit(Shape);
    end;

    local procedure Plain(Shape: Interface "IShape Try"): Integer
    begin
        Trace += 'p;';
        exit(3);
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
