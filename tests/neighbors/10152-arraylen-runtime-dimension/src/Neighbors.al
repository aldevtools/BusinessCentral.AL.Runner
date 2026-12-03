// The shapes next to the reporter's repro (al-runner issue 10152).
codeunit 68154 "NAL Neighbors"
{
    Subtype = Test;

    var
        G2: array[2, 5] of Code[10];

    [Test]
    procedure ThreeDim_Text_EveryDimension()
    var
        T: array[2, 3, 4] of Text;
        D: Integer;
        Got: Text;
    begin
        for D := 1 to 3 do
            Got += Format(ArrayLen(T, D));
        if Got <> '234' then
            Error('got %1', Got);
    end;

    [Test]
    procedure TwoDim_DimMinusOne_ErrorText()
    var
        A2: array[3, 4] of Integer;
        D: Integer;
    begin
        D := -1;
        asserterror D := ArrayLen(A2, D);
        if GetLastErrorText() <> 'The value of ARRAYLEN parameter 2 is outside of the permitted range. The current value is: -1. The permitted range is: from 1 to 2.' then
            Error('text %1', GetLastErrorText());
        if GetLastErrorCode() <> 'OutsidePermittedRange' then
            Error('code %1', GetLastErrorCode());
    end;

    [Test]
    procedure OneDim_DimTwo_ErrorText()
    var
        A1: array[5] of Integer;
        D: Integer;
    begin
        D := 2;
        asserterror D := ArrayLen(A1, D);
        if GetLastErrorText() <> 'The value of ARRAYLEN parameter 2 is outside of the permitted range. The current value is: 2. The permitted range is: from 1 to 1.' then
            Error('text %1', GetLastErrorText());
    end;

    [Test]
    procedure Record_DimAsParameter()
    begin
        if RecLen(2) <> 3 then
            Error('got %1', RecLen(2));
    end;

    [Test]
    procedure Code_DimAsExpression()
    var
        C: array[5, 2] of Code[20];
        D: Integer;
    begin
        D := 1;
        if ArrayLen(C, D + 1) <> 2 then
            Error('got %1', ArrayLen(C, D + 1));
    end;

    [Test]
    procedure Global_RuntimeDim()
    var
        D: Integer;
    begin
        D := 2;
        if ArrayLen(G2, D) <> 5 then
            Error('got %1', ArrayLen(G2, D));
    end;

    [Test]
    procedure OneDimVarParam_SmallerArgument_RuntimeDim()
    var
        Small: array[2] of Integer;
    begin
        if LenOfOneDim(Small, 1) <> 2 then
            Error('got %1', LenOfOneDim(Small, 1));
    end;

    [Test]
    procedure DecimalDim_AbsWhole()
    var
        A3: array[2, 3, 4] of Text;
    begin
        // collections/ArrayLenRuntimeDim.al ArrayLen_DimForms `expr abs`: 4 on BC
        if ArrayLen(A3, Abs(-3)) <> 4 then
            Error('got %1', ArrayLen(A3, Abs(-3)));
    end;

    [Test]
    procedure DecimalDim_AbsOutside()
    var
        A2: array[3, 4] of Integer;
    begin
        // Abs(-3) is typed Decimal but holds an Integer when the call runs (Abs keeps the type of its argument), so it
        // raises as the Integer dimension 3 of a 2-D array does (collections/ArrayLenRuntimeDim.al ArrayLen_DimForms `expr d+2`)
        asserterror if ArrayLen(A2, Abs(-3)) = 0 then;
        if GetLastErrorText() <> 'The value of ARRAYLEN parameter 2 is outside of the permitted range. The current value is: 3. The permitted range is: from 1 to 2.' then
            Error('text %1', GetLastErrorText());
    end;

    [Test]
    procedure ConstDim_OutOfRange_Unchanged()
    var
        A2: array[3, 4] of Integer;
        A1: array[5] of Integer;
        S: Integer;
    begin
        asserterror S := ArrayLen(A2, 3);
        if GetLastErrorText() <> 'The value of ARRAYLEN parameter 2 is outside of the permitted range. The current value is: 3. The permitted range is: from 1 to 2.' then
            Error('text %1', GetLastErrorText());
        if ArrayLen(A2, 2) <> 4 then
            Error('const in range');
        if ArrayLen(A1, 1) <> 5 then
            Error('const 1d');
    end;

    local procedure RecLen(Dim: Integer): Integer
    var
        R: array[2, 3] of Record "NAL Row";
    begin
        exit(ArrayLen(R, Dim));
    end;

    local procedure LenOfOneDim(var A: array[3] of Integer; Dim: Integer): Integer
    begin
        exit(ArrayLen(A, Dim));
    end;
}

table 68155 "NAL Row"
{
    fields
    {
        field(1; Id; Integer) { }
    }
}

// Array parameters, procedure results and dimension types (corpus PR 1881, ArrayLenShapes.al; al-runner issue 10205).
codeunit 68156 "NAL Shapes"
{
    Subtype = Test;

    [Test]
    procedure TwoDimVarParam_RuntimeDim()
    var
        M: array[3, 4] of Integer;
    begin
        if LenOfTwoDim(M, 2) <> 4 then
            Error('got %1', LenOfTwoDim(M, 2));
    end;

    [Test]
    procedure BigIntegerDim()
    var
        A2: array[3, 4] of Integer;
        D: BigInteger;
    begin
        D := 2;
        if ArrayLen(A2, D) <> 4 then
            Error('got %1', ArrayLen(A2, D));
    end;

    [Test]
    procedure DecimalValueDim()
    var
        A3: array[2, 3, 4] of Text;
        D: Decimal;
    begin
        D := 3;
        if ArrayLen(A3, D) <> 4 then
            Error('got %1', ArrayLen(A3, D));
    end;

    [Test]
    procedure ConstDim_TransposedVarParam()
    var
        M: array[4, 3] of Integer;
    begin
        // main folds the parameter's declared shape and answers 3
        if ConstFirstVar(M) <> 4 then
            Error('got %1', ConstFirstVar(M));
    end;

    [Test]
    procedure ConstDim_ReshapedValueParam()
    var
        M: array[2, 6] of Integer;
    begin
        if ConstSecondValue(M) <> 6 then
            Error('got %1', ConstSecondValue(M));
    end;

    [Test]
    procedure ConstDim_SameShapeParam()
    var
        M: array[3, 4] of Integer;
    begin
        if ConstFirstVar(M) <> 3 then
            Error('got %1', ConstFirstVar(M));
    end;

    [Test]
    procedure ConstDim_TransposedParam_OutOfRange()
    var
        M: array[4, 3] of Integer;
    begin
        asserterror ConstThirdVar(M);
        if GetLastErrorText() <> 'The value of ARRAYLEN parameter 2 is outside of the permitted range. The current value is: 3. The permitted range is: from 1 to 2.' then
            Error('text %1', GetLastErrorText());
    end;

    [Test]
    procedure ParamPassedOn_KeepsCallerShape()
    var
        M: array[4, 3] of Integer;
    begin
        if PassOn(M) <> 4 then
            Error('got %1', PassOn(M));
    end;

    [Test]
    procedure ThreeDimParam_Reshaped_RuntimeDim()
    var
        M: array[4, 3, 2] of Integer;
        D: Integer;
        Got: Text;
    begin
        for D := 1 to 3 do
            Got += Format(LenOfThreeDim(M, D));
        if Got <> '432' then
            Error('got %1', Got);
    end;

    [Test]
    procedure Result2D_RuntimeDim()
    var
        D: Integer;
    begin
        D := 2;
        if ArrayLen(Res2(), D) <> 4 then
            Error('got %1', ArrayLen(Res2(), D));
        D := 0;
        asserterror D := ArrayLen(Res2(), D);
        if GetLastErrorText() <> 'The value of ARRAYLEN parameter 2 is outside of the permitted range. The current value is: 0. The permitted range is: from 1 to 2.' then
            Error('text %1', GetLastErrorText());
    end;

    [Test]
    procedure DecimalFractionDim_ConversionCast()
    var
        A2: array[3, 4] of Integer;
        V: Decimal;
    begin
        V := 2.5;
        asserterror V := ArrayLen(A2, V);
        if GetLastErrorText() <> 'Overflow under conversion of Microsoft.Dynamics.Nav.Runtime.Decimal18 value 2.5 to System.Int32.' then
            Error('text %1', GetLastErrorText());
        if GetLastErrorCode() <> 'ConversionCast' then
            Error('code %1', GetLastErrorCode());
    end;

    [Test]
    procedure ConstDecimalDim()
    var
        A2: array[3, 4] of Integer;
    begin
        if ArrayLen(A2, 2.0) <> 4 then
            Error('got %1', ArrayLen(A2, 2.0));
    end;

    [Test]
    procedure BigIntegerFarDim_ConversionCast()
    var
        A2: array[3, 4] of Integer;
        V: BigInteger;
    begin
        V := 4294967298L;
        asserterror V := ArrayLen(A2, V);
        if GetLastErrorText() <> 'Overflow under conversion of System.Int64 value 4294967298 to System.Int32.' then
            Error('text %1', GetLastErrorText());
    end;

    [Test]
    procedure CharOptionEnumDims()
    var
        A2: array[3, 4] of Integer;
        C: Char;
        O: Option Zero,One,Two,Three;
        E: Enum "NAL Dim Enum";
    begin
        C := 2;
        O := O::One;
        E := E::Two;
        if Format(ArrayLen(A2, C)) + Format(ArrayLen(A2, O)) + Format(ArrayLen(A2, E)) <> '434' then
            Error('got %1 %2 %3', ArrayLen(A2, C), ArrayLen(A2, O), ArrayLen(A2, E));
    end;

    local procedure LenOfTwoDim(var M: array[3, 4] of Integer; Dim: Integer): Integer
    begin
        exit(ArrayLen(M, Dim));
    end;

    local procedure LenOfThreeDim(var M: array[2, 3, 4] of Integer; Dim: Integer): Integer
    begin
        exit(ArrayLen(M, Dim));
    end;

    local procedure ConstFirstVar(var M: array[3, 4] of Integer): Integer
    begin
        exit(ArrayLen(M, 1));
    end;

    local procedure ConstThirdVar(var M: array[3, 4] of Integer): Integer
    begin
        exit(ArrayLen(M, 3));
    end;

    local procedure ConstSecondValue(M: array[3, 4] of Integer): Integer
    begin
        exit(ArrayLen(M, 2));
    end;

    local procedure PassOn(var M: array[4, 3] of Integer): Integer
    begin
        exit(ConstFirstVar(M));
    end;

    local procedure Res2() Result: array[3, 4] of Integer
    begin
    end;
}

// Shapes the runner refuses. A codeunit of their own, so that the tests above do not run after a refused test.
codeunit 68157 "NAL Still Refused"
{
    Subtype = Test;

    [Test]
    procedure ByteDim()
    var
        A2: array[3, 4] of Integer;
        B: Byte;
    begin
        B := 2;
        if ArrayLen(A2, B) <> 4 then
            Error('got %1', ArrayLen(A2, B));
    end;

    [Test]
    procedure RowRuntimeDim()
    var
        A3: array[2, 3, 4] of Integer;
        D: Integer;
    begin
        D := 2;
        if ArrayLen(A3[1], D) <> 4 then
            Error('got %1', ArrayLen(A3[1], D));
    end;

    [Test]
    procedure WholeDecimalBeyondInteger()
    var
        A2: array[3, 4] of Integer;
        V: Decimal;
    begin
        V := 3000000000;
        asserterror V := ArrayLen(A2, V);
    end;
}

enum 68158 "NAL Dim Enum"
{
    Extensible = false;
    value(0; Zero) { }
    value(1; One) { }
    value(2; Two) { }
    value(3; Three) { }
}
