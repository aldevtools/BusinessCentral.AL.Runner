interface "R Source"
{
    procedure Values(): array[2] of Integer;
}

codeunit 50300 "R Provider" implements "R Source"
{
    var
        Ints: array[3] of Integer;

    procedure Seed()
    begin
        Ints[1] := 5;
        Ints[2] := 7;
        Ints[3] := 9;
    end;

    procedure GetInts(): array[3] of Integer
    begin
        exit(Ints);
    end;

    procedure GetTexts() Result: array[2] of Text[10]
    begin
        Result[1] := 'ab';
        Result[2] := 'cd';
    end;

    procedure GetGrid() Result: array[2, 3] of Integer
    begin
        Result[2, 3] := 23;
    end;

    procedure Values() Result: array[2] of Integer
    begin
        Result[1] := 41;
        Result[2] := 42;
    end;
}

codeunit 50310 "R Tests"
{
    Subtype = Test;

    local procedure LocalInts() Result: array[2] of Integer
    begin
        Result[1] := 1;
        Result[2] := 2;
    end;

    [Test]
    procedure MethodResult()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        if P.GetInts()[2] <> 7 then Error('method %1', P.GetInts()[2]);
    end;

    [Test]
    procedure LocalProcedureResult()
    begin
        if LocalInts()[2] <> 2 then Error('local %1', LocalInts()[2]);
    end;

    [Test]
    procedure InterfaceResult()
    var
        P: Codeunit "R Provider";
        S: Interface "R Source";
    begin
        S := P;
        if S.Values()[1] <> 41 then Error('interface %1', S.Values()[1]);
    end;

    [Test]
    procedure TextResult()
    var
        P: Codeunit "R Provider";
    begin
        if P.GetTexts()[2] <> 'cd' then Error('text %1', P.GetTexts()[2]);
    end;

    [Test]
    procedure InArithmetic()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        if P.GetInts()[1] + P.GetInts()[3] <> 14 then Error('sum');
    end;

    [Test]
    procedure IndexFromVariable()
    var
        P: Codeunit "R Provider";
        I: Integer;
    begin
        P.Seed();
        I := 3;
        if P.GetInts()[I] <> 9 then Error('variable index');
    end;

    [Test]
    procedure IndexOutOfRange()
    var
        P: Codeunit "R Provider";
        I: Integer;
    begin
        P.Seed();
        I := 4;
        if P.GetInts()[I] = 0 then;
    end;

}

codeunit 50311 "R Refused Tests"
{
    Subtype = Test;

    [Test]
    procedure TwoDimensionResult()
    var
        P: Codeunit "R Provider";
    begin
        if P.GetGrid()[2, 3] <> 23 then Error('grid %1', P.GetGrid()[2, 3]);
    end;

    [Test]
    procedure ElementAssignLeavesProvider()
    var
        P: Codeunit "R Provider";
    begin
        P.Seed();
        P.GetInts()[2] := 99;
        if P.GetInts()[2] <> 7 then Error('provider changed %1', P.GetInts()[2]);
    end;
}
