// The reporter's repro of al-runner issue 10152, unchanged: each procedure a [Test] of its own.
codeunit 68150 "NAL Repro InRange"
{
    Subtype = Test;

    [Test]
    procedure InRange()
    var
        A2: array[3, 4] of Integer;
        D: Integer;
    begin
        D := 2;
        Error('V:[%1]', ArrayLen(A2, D));
    end;
}

codeunit 68151 "NAL Repro DimMissing"
{
    Subtype = Test;

    [Test]
    procedure DimMissing()
    var
        A2: array[3, 4] of Integer;
        D: Integer;
        S: Integer;
    begin
        D := 3;
        asserterror S := ArrayLen(A2, D);
        Error('V:[err]');
    end;
}

codeunit 68152 "NAL Repro DimZero"
{
    Subtype = Test;

    [Test]
    procedure DimZero()
    var
        A2: array[3, 4] of Integer;
        D: Integer;
        S: Integer;
    begin
        D := 0;
        asserterror S := ArrayLen(A2, D);
        Error('V:[err]');
    end;
}

codeunit 68153 "NAL Repro OneDim"
{
    Subtype = Test;

    [Test]
    procedure OneDim()
    var
        A1: array[5] of Integer;
        D: Integer;
        S: Integer;
    begin
        D := 2;
        asserterror S := ArrayLen(A1, D);
        Error('V:[err]');
    end;
}
