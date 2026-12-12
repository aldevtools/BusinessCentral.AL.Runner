// Fix round of PR 10204: indexing an array parameter that holds the caller's array of another shape (corpus PR 1900;
// al-runner issue 10215). One test per measured shape and per neighbor the gate does not serve.
codeunit 68160 "NAP Param Index"
{
    Subtype = Test;

    // Measured: var array[3, 4] called with array[4, 3] reads by the caller's coordinates.
    [Test]
    procedure Var2D_Transposed_Read()
    var
        A: array[4, 3] of Integer;
        I: Integer;
        J: Integer;
    begin
        for I := 1 to 4 do
            for J := 1 to 3 do
                A[I, J] := 100 * I + J;
        if ReadVar(A, 4, 1) <> 401 then
            Error('got %1', ReadVar(A, 4, 1));
    end;

    // Measured: an index past the caller's bound raises, even inside the declared bound.
    [Test]
    procedure Var2D_Transposed_PastCallerBound()
    var
        A: array[4, 3] of Integer;
        I: Integer;
        J: Integer;
    begin
        for I := 1 to 4 do
            for J := 1 to 3 do
                A[I, J] := 100 * I + J;
        asserterror ReadVar(A, 1, 4);
        if GetLastErrorCode() <> 'IndexOutOfBounds' then
            Error('code %1', GetLastErrorCode());
    end;

    // Measured: a var write changes the caller's element at the same coordinates.
    [Test]
    procedure Var2D_Reshaped_Write()
    var
        A: array[2, 6] of Integer;
    begin
        WriteVar(A, 1, 5);
        if A[1, 5] <> 9000 then
            Error('got %1', A[1, 5]);
    end;

    // Measured: a by-value parameter reads the caller's coordinates; a write stays in the copy.
    [Test]
    procedure Value2D_Reshaped_ReadAndWrite()
    var
        A: array[2, 6] of Integer;
        I: Integer;
        J: Integer;
    begin
        for I := 1 to 2 do
            for J := 1 to 6 do
                A[I, J] := 100 * I + J;
        if WriteValueReadBack(A, 2, 6) <> 9000 then
            Error('read back');
        if A[2, 6] <> 206 then
            Error('caller changed: %1', A[2, 6]);
    end;

    // Measured: array[4, 3, 2] passed to array[2, 3, 4].
    [Test]
    procedure Var3D_Reshaped_Read()
    var
        A: array[4, 3, 2] of Integer;
    begin
        A[4, 3, 2] := 432;
        if Read3D(A, 4, 3, 2) <> 432 then
            Error('got %1', Read3D(A, 4, 3, 2));
    end;

    // Neighbor: a parameter passed on to another parameter of the declared shape keeps the caller's array.
    [Test]
    procedure PassedOn_KeepsCallerShape()
    var
        A: array[4, 3] of Integer;
        I: Integer;
        J: Integer;
    begin
        for I := 1 to 4 do
            for J := 1 to 3 do
                A[I, J] := 100 * I + J;
        if PassOn(A) <> 401 then
            Error('got %1', PassOn(A));
    end;

    // Neighbor: the same shape as declared indexes as main (no assumption).
    [Test]
    procedure SameShape_AsMain()
    var
        A: array[3, 4] of Integer;
        I: Integer;
        J: Integer;
    begin
        for I := 1 to 3 do
            for J := 1 to 4 do
                A[I, J] := 100 * I + J;
        if ReadVar(A, 1, 4) <> 104 then
            Error('got %1', ReadVar(A, 1, 4));
    end;

    // Neighbor: a local variable is not a parameter; indexes as main.
    [Test]
    procedure Local2D_AsMain()
    var
        A: array[3, 4] of Integer;
    begin
        A[3, 4] := 34;
        if A[3, 4] <> 34 then
            Error('got %1', A[3, 4]);
        asserterror A[4, 1] := 1;
    end;

    // Neighbor: a row of a reshaped parameter is not measured; main's row (declared shape) is kept.
    [Test]
    procedure RowOfReshapedParam_AsMain()
    var
        A: array[4, 3] of Integer;
        I: Integer;
        J: Integer;
    begin
        for I := 1 to 4 do
            for J := 1 to 3 do
                A[I, J] := 100 * I + J;
        RowSum(A);
    end;

    // Neighbor: a caller array with another number of elements is not measured; main's result is kept.
    [Test]
    procedure OtherElementCount_AsMain()
    var
        A: array[2, 3] of Integer;
        I: Integer;
        J: Integer;
    begin
        for I := 1 to 2 do
            for J := 1 to 3 do
                A[I, J] := 100 * I + J;
        ReadVar(A, 1, 1);
    end;

    // The rule reads no rank: four dimensions index by the caller's shape too; main indexed by the declared shape.
    [Test]
    procedure FourDimParam_CallerShape()
    var
        A: array[3, 2, 2, 2] of Integer;
    begin
        A[2, 1, 2, 1] := 7;
        if Read4D(A, 2, 1, 2, 1) <> 7 then
            Error('got %1', Read4D(A, 2, 1, 2, 1));
    end;

    local procedure Read4D(var M: array[2, 2, 2, 3] of Integer; I: Integer; J: Integer; K: Integer; L: Integer): Integer
    begin
        exit(M[I, J, K, L]);
    end;

    local procedure ReadVar(var M: array[3, 4] of Integer; I: Integer; J: Integer): Integer
    begin
        exit(M[I, J]);
    end;

    local procedure WriteVar(var M: array[3, 4] of Integer; I: Integer; J: Integer)
    begin
        M[I, J] := 9000;
    end;

    local procedure WriteValueReadBack(M: array[3, 4] of Integer; I: Integer; J: Integer): Integer
    begin
        M[I, J] := 9000;
        exit(M[I, J]);
    end;

    local procedure Read3D(var M: array[2, 3, 4] of Integer; I: Integer; J: Integer; K: Integer): Integer
    begin
        exit(M[I, J, K]);
    end;

    local procedure PassOn(var M: array[3, 4] of Integer): Integer
    begin
        exit(ReadVar(M, 4, 1));
    end;

    local procedure RowSum(var M: array[3, 4] of Integer)
    begin
        TakeRow(M[1]);
    end;

    local procedure TakeRow(R: array[4] of Integer)
    begin
    end;
}
