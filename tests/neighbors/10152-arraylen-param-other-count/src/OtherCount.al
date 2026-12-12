// Review round 1 of PR 10204, HIGH 1 and 2: an array parameter that holds an array of another element count, another rank,
// or four dimensions; a one-dimensional parameter. Main folds the declared length for a constant dimension and refuses a
// dimension that is not a constant; the head keeps both for every shape the probes do not measure.
codeunit 68160 "NAC Folds"
{
    Subtype = Test;

    [Test]
    procedure ConstDim_VarParam_Caller2x3()
    var
        M: array[2, 3] of Integer;
    begin
        if ConstFirstVar(M) <> 3 then
            Error('got %1', ConstFirstVar(M));
    end;

    [Test]
    procedure ConstDim_VarParam_Caller4x4()
    var
        M: array[4, 4] of Integer;
    begin
        if ConstFirstVar(M) <> 3 then
            Error('got %1', ConstFirstVar(M));
    end;

    [Test]
    procedure ConstDim_ValueParam_Caller2x3()
    var
        M: array[2, 3] of Integer;
    begin
        if ConstFirstValue(M) <> 3 then
            Error('got %1', ConstFirstValue(M));
    end;

    [Test]
    procedure ConstDim_OneDimParam_LongerCaller()
    var
        M: array[5] of Integer;
    begin
        if ConstOneDim(M) <> 3 then
            Error('got %1', ConstOneDim(M));
    end;

    [Test]
    procedure ConstDim_OneDimParam_ShorterCaller()
    var
        M: array[2] of Integer;
    begin
        if ConstOneDim(M) <> 3 then
            Error('got %1', ConstOneDim(M));
    end;

    [Test]
    procedure ConstDim_FourDimParam_OtherShape()
    var
        M: array[3, 2, 2, 2] of Integer;
    begin
        // The rule reads no rank: the caller's shape answers (3), as for 2 and 3 dimensions; main folds the declared 2.
        if ConstFirstFour(M) <> 3 then
            Error('got %1', ConstFirstFour(M));
    end;

    [Test]
    procedure RuntimeDim_OneDimParam_SmallerCaller()
    var
        M: array[2] of Integer;
    begin
        // BC answers the caller's length (ArrayLen_OneDimParam_SmallerArgument); main refuses.
        if RuntimeOneDim(M, 1) <> 2 then
            Error('got %1', RuntimeOneDim(M, 1));
    end;

    local procedure ConstFirstVar(var M: array[3, 4] of Integer): Integer
    begin
        exit(ArrayLen(M, 1));
    end;

    local procedure ConstFirstValue(M: array[3, 4] of Integer): Integer
    begin
        exit(ArrayLen(M, 1));
    end;

    local procedure ConstOneDim(var M: array[3] of Integer): Integer
    begin
        exit(ArrayLen(M, 1));
    end;

    local procedure ConstFirstFour(var M: array[2, 3, 2, 2] of Integer): Integer
    begin
        exit(ArrayLen(M, 1));
    end;

    local procedure RuntimeOneDim(var M: array[3] of Integer; D: Integer): Integer
    begin
        exit(ArrayLen(M, D));
    end;
}

// Each of these refuses on main and on the head (a dimension that is not a constant, a shape no probe measures), so they have
// no entry. A codeunit of its own keeps a refusal from reaching the tests above.
codeunit 68161 "NAC Refusals"
{
    Subtype = Test;

    [Test]
    procedure RuntimeDim_VarParam_Caller2x3()
    var
        M: array[2, 3] of Integer;
    begin
        if RuntimeVar(M, 1) = 0 then
            Error('never');
    end;

    [Test]
    procedure RuntimeDim_ValueParam_Caller4x4()
    var
        M: array[4, 4] of Integer;
    begin
        if RuntimeValue(M, 1) = 0 then
            Error('never');
    end;

    [Test]
    procedure RuntimeDim_FourDimParam()
    var
        M: array[2, 3, 2, 2] of Integer;
    begin
        // The caller's array has the declared shape; the call runs for a rank no cell measures (main refuses).
        if RuntimeFour(M, 1) <> 2 then
            Error('got %1', RuntimeFour(M, 1));
    end;

    [Test]
    procedure RuntimeDim_FourDimLocal()
    var
        L: array[2, 3, 2, 2] of Integer;
        D: Integer;
    begin
        D := 1;
        if ArrayLen(L, D) <> 2 then
            Error('got %1', ArrayLen(L, D));
    end;

    local procedure RuntimeVar(var M: array[3, 4] of Integer; D: Integer): Integer
    begin
        exit(ArrayLen(M, D));
    end;

    local procedure RuntimeValue(M: array[3, 4] of Integer; D: Integer): Integer
    begin
        exit(ArrayLen(M, D));
    end;

    local procedure RuntimeFour(var M: array[2, 3, 2, 2] of Integer; D: Integer): Integer
    begin
        exit(ArrayLen(M, D));
    end;
}

// HIGH 3: a variable or a procedure result answers its declared shape, for a constant and for another dimension (BC does not
// compile `L := M` between arrays of another shape: must-not-compile 4019 on corpus PR 1900; the runner still accepts it).
codeunit 68162 "NAC Held"
{
    Subtype = Test;

    var
        G: array[3, 4] of Integer;

    [Test]
    procedure LocalAssignedFromReshaped_RuntimeDim()
    var
        M: array[4, 3] of Integer;
    begin
        // main refuses a dimension that is not a constant; the head answers the declared shape
        if LocalCopy(M, 1) <> 3 then
            Error('got %1', LocalCopy(M, 1));
    end;

    [Test]
    procedure GlobalAssignedFromReshaped_RuntimeDim()
    var
        M: array[4, 3] of Integer;
        D: Integer;
    begin
        G := M;
        D := 1;
        if ArrayLen(G, D) <> 3 then
            Error('got %1', ArrayLen(G, D));
    end;

    [Test]
    procedure ResultOfReshaped_RuntimeDim()
    var
        M: array[4, 3] of Integer;
        D: Integer;
    begin
        D := 1;
        if ArrayLen(Result(M), D) <> 3 then
            Error('got %1', ArrayLen(Result(M), D));
    end;

    local procedure LocalCopy(var M: array[3, 4] of Integer; D: Integer): Integer
    var
        L: array[3, 4] of Integer;
    begin
        L := M;
        exit(ArrayLen(L, D));
    end;

    local procedure Result(var M: array[3, 4] of Integer): array[3, 4] of Integer
    begin
        exit(M);
    end;
}

// A constant dimension of a variable folds the declared length, as on main. A codeunit of its own: on main the codeunit above
// refuses tests, and a pass after a refused step is flagged there.
codeunit 68164 "NAC HeldConst"
{
    Subtype = Test;

    [Test]
    procedure LocalAssignedFromReshaped_ConstDim()
    var
        M: array[4, 3] of Integer;
    begin
        if LocalCopyConst(M) <> 3 then
            Error('got %1', LocalCopyConst(M));
    end;

    local procedure LocalCopyConst(var M: array[3, 4] of Integer): Integer
    var
        L: array[3, 4] of Integer;
    begin
        L := M;
        exit(ArrayLen(L, 1));
    end;
}

// MED 1: dimensions the AL0133 check does not measure (`false`, `''`, `'ab'`) keep main's lowering refusal.
codeunit 68163 "NAC Literals"
{
    Subtype = Test;

    [Test]
    procedure FalseDim()
    var
        A: array[3, 4] of Integer;
    begin
        if ArrayLen(A, false) = 0 then
            Error('never');
    end;

    [Test]
    procedure EmptyTextDim()
    var
        A: array[3, 4] of Integer;
    begin
        if ArrayLen(A, '') = 0 then
            Error('never');
    end;

    [Test]
    procedure TwoCharTextDim()
    var
        A: array[3, 4] of Integer;
    begin
        if ArrayLen(A, 'ab') = 0 then
            Error('never');
    end;
}
