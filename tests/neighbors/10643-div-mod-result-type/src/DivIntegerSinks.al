// A `Dec div X` result handed to a builtin parameter that reads an Integer (review round 1, HIGH 1): the value is the one main gave.
codeunit 72995 "NB10643 Div Integer Sinks"
{
    Subtype = Test;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    [Test]
    procedure DivSink_Format_Length()
    var
        D: Decimal;
    begin
        D := 6;
        Expect('  5', Format(5, D div 2));
    end;

    [Test]
    procedure DivSink_Format_LengthParen()
    var
        D: Decimal;
    begin
        D := 6;
        Expect('  5', Format(5, (D div 2)));
    end;

    [Test]
    procedure DivSink_StrCheckSum_Modulus()
    var
        D: Decimal;
    begin
        D := 14;
        Expect(Format(StrCheckSum('1234', '1234', 7)), Format(StrCheckSum('1234', '1234', D div 2)));
    end;

    [Test]
    procedure DivSink_CopyStr_Position_And_Length()
    var
        D: Decimal;
    begin
        D := 4;
        Expect('bc', CopyStr('abcdef', D div 2, D div 2));
    end;

    [Test]
    procedure DivSink_RecRef_Field()
    var
        R: RecordRef;
        D: Decimal;
    begin
        D := 4;
        R.Open(Database::"NB10643 Amount");
        Expect('Amount', R.Field(D div 2).Name);
    end;

    [Test]
    procedure DivSink_RecRef_FieldExist()
    var
        R: RecordRef;
        D: Decimal;
    begin
        D := 4;
        R.Open(Database::"NB10643 Amount");
        if not R.FieldExist(D div 2) then
            Error('field 2 must exist');
    end;

    [Test]
    procedure DivSink_Randomize_Seed()
    var
        D: Decimal;
    begin
        D := 10;
        Randomize(D div 2);
        Randomize(5);
    end;

    [Test]
    procedure DivSink_Date_Plus()
    var
        D: Decimal;
        Day: Date;
    begin
        D := 4;
        Day := 20260101D + (D div 2);
        Expect('20260103', Format(Day, 0, '<Year4><Month,2><Day,2>'));
    end;

    [Test]
    procedure DivSink_OptionAssign()
    var
        D: Decimal;
        O: Option A,B,C;
    begin
        D := 4;
        O := D div 2;
        Expect('C', Format(O));
    end;

    [Test]
    procedure DivSink_List_Index()
    var
        L: List of [Text];
        D: Decimal;
    begin
        D := 4;
        L.Add('a');
        L.Add('b');
        Expect('b', L.Get(D div 2));
    end;

    [Test]
    procedure DivSink_UserProcedure_IntegerParam()
    var
        D: Decimal;
    begin
        D := 4;
        Expect('2', Format(Twice(D div 4)));
    end;

    // Round 2, HIGH 1: the quotient inside a larger expression that is the Integer argument.
    [Test]
    procedure DivSink_Format_Length_Sum()
    var
        D: Decimal;
    begin
        D := 4;
        Expect('  5', Format(5, D div 2 + 1));
    end;

    [Test]
    procedure DivSink_Format_Length_Product()
    var
        D: Decimal;
    begin
        D := 3;
        Expect(' 5', Format(5, (D div 2) * 2));
    end;

    [Test]
    procedure DivSink_Format_Length_Abs()
    var
        D: Decimal;
    begin
        D := 6;
        Expect('  5', Format(5, Abs(D div 2)));
    end;

    [Test]
    procedure DivSink_Format_Length_Conditional()
    var
        D: Decimal;
    begin
        D := 6;
        Expect('  5', Format(5, true ? D div 2 : 1));
    end;

    [Test]
    procedure DivSink_Format_Length_NegatedNegative()
    var
        D: Decimal;
    begin
        D := 6;
        Expect('  5', Format(5, -(0 - D div 2)));
    end;

    [Test]
    procedure DivSink_RecRef_Field_Sum()
    var
        R: RecordRef;
        D: Decimal;
    begin
        D := 2;
        R.Open(Database::"NB10643 Amount");
        Expect('Amount', R.Field(D div 2 + 1).Name);
    end;

    // Round 2, HIGH 2: the unflagged Format shape is the four expressions of the two corpus cases; these keep the mark.
    [Test]
    procedure DivFormat_Parameter_By_Two()
    begin
        Expect('3', FormatHalf(7.9));
    end;

    local procedure FormatHalf(P: Decimal): Text
    begin
        exit(Format(P div 2));
    end;

    [Test]
    procedure DivFormat_ReturnValue_By_Two()
    begin
        ReturnHalf();
    end;

    local procedure ReturnHalf() R: Decimal
    begin
        R := 7.9;
        Expect('3', Format(R div 2));
    end;

    [Test]
    procedure DivFormat_LocalVar_By_Three()
    var
        D: Decimal;
    begin
        D := 7.9;
        Expect('2', Format(D div 3));
    end;

    [Test]
    procedure DivFormat_LocalVar_By_MinusTwo()
    var
        D: Decimal;
    begin
        D := 7.9;
        Expect('-3', Format(D div -2));
    end;

    [Test]
    procedure DivFormat_Literal_By_Half()
    begin
        Expect('15', Format(7.9 div 0.5));
    end;

    // Review of the flag comparison with main: the clean corpus cases Decimal_Basic, Decimal_DivByZero and Y7409_* pin these three
    // shapes without a mark; the rows beside them keep it.
    [Test]
    procedure DivFormat_DecimalLocal_By_DecimalLocal()
    var
        A: Decimal;
        B: Decimal;
    begin
        A := 10.5;
        B := 3;
        Expect('3', Format(A div B));
    end;

    [Test]
    procedure DivFormat_DecimalLocal_By_Parameter()
    begin
        Expect('3', FormatBy(10.5, 3));
    end;

    local procedure FormatBy(A: Decimal; B: Decimal): Text
    begin
        exit(Format(A div B));
    end;

    [Test]
    procedure DivAssign_DecimalLocal_ByZero()
    var
        A: Decimal;
        Z: Decimal;
        R: Decimal;
    begin
        A := 10;
        asserterror R := A div Z;
        Expect('Attempted to divide by zero.', GetLastErrorText());
    end;

    [Test]
    procedure DivAssign_DecimalLocal_Quotient()
    var
        A: Decimal;
        B: Decimal;
        R: Decimal;
    begin
        A := 10.5;
        B := 3;
        R := A div B;
        Expect('3', Format(R));
    end;

    [Test]
    procedure DivAssign_Variant()
    var
        A: Decimal;
        B: Decimal;
        V: Variant;
    begin
        A := 10.5;
        B := 3;
        V := A div B;
        Expect('3', Format(V));
    end;

    [Test]
    procedure DivNext_IntegerByAbs()
    var
        R: Record "NB10643 Amount";
        Step: Integer;
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
        R.Id := 2;
        R.Insert();
        R.FindFirst();
        Step := 1;
        Expect('1', Format(R.Next(Step div Abs(Step))));
        Expect('2', Format(R.Id));
    end;

    [Test]
    procedure DivNext_IntegerByAbsOfDecimal()
    var
        R: Record "NB10643 Amount";
        Step: Integer;
        D: Decimal;
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
        R.Id := 2;
        R.Insert();
        R.FindFirst();
        Step := 1;
        D := 1;
        Expect('1', Format(R.Next(Step div Abs(D))));
    end;

    [Test]
    procedure DivNext_IntegerByLiteral()
    var
        R: Record "NB10643 Amount";
        Step: Integer;
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
        R.Id := 2;
        R.Insert();
        R.FindFirst();
        Step := 1;
        Expect('1', Format(R.Next(Step div 1.0)));
    end;

    local procedure Twice(I: Integer): Integer
    begin
        exit(I * 2);
    end;
}
