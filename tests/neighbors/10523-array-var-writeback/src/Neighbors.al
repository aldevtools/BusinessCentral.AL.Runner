// Al-runner issue 10523: the write-back of a var argument looked at every cell of an array. It now skips an array whose
// element type no text fits. One test per element type next to that set: each passes an array as a var argument and
// reads back what the callee wrote, so a write-back that dropped or changed a cell shows.
codeunit 50500 "NAV Neighbors"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    local procedure PutByte(var A: array[300] of Byte; Pos: Integer)
    begin
        A[Pos] := Pos mod 256;
    end;

    local procedure PutInt(var A: array[10] of Integer; Pos: Integer)
    begin
        A[Pos] := Pos * 3;
    end;

    local procedure PutDec(var A: array[10] of Decimal; Pos: Integer)
    begin
        A[Pos] := Pos / 4;
    end;

    local procedure PutBool(var A: array[10] of Boolean; Pos: Integer)
    begin
        A[Pos] := true;
    end;

    local procedure PutText(var A: array[10] of Text[5]; Pos: Integer)
    begin
        A[Pos] := 'abcde';
    end;

    local procedure PutCode(var A: array[10] of Code[5]; Pos: Integer)
    begin
        A[Pos] := 'ab';
    end;

    local procedure PutVariant(var A: array[10] of Variant; Pos: Integer)
    begin
        A[Pos] := 'v';
    end;

    local procedure PutMatrix(var A: array[3, 3] of Integer; Row: Integer; Col: Integer)
    begin
        A[Row, Col] := Row * 10 + Col;
    end;

    local procedure PutDate(var A: array[10] of Date; Pos: Integer)
    begin
        A[Pos] := 20260101D;
    end;

    [Test]
    procedure ByteArrayVarCall()
    var
        A: array[300] of Byte;
        i: Integer;
        First: Integer;
        Mid: Integer;
        Last: Integer;
    begin
        for i := 1 to 300 do
            PutByte(A, i);
        First := A[1];
        Mid := A[255];
        Last := A[300];
        Check(Format(First) + ',' + Format(Mid) + ',' + Format(Last), '1,255,44');
    end;

    [Test]
    procedure IntegerArrayVarCall()
    var
        A: array[10] of Integer;
    begin
        PutInt(A, 4);
        Check(Format(A[3]) + ',' + Format(A[4]), '0,12');
    end;

    [Test]
    procedure DecimalArrayVarCall()
    var
        A: array[10] of Decimal;
    begin
        PutDec(A, 2);
        Check(Format(A[2]), '0.5');
    end;

    [Test]
    procedure BooleanArrayVarCall()
    var
        A: array[10] of Boolean;
    begin
        PutBool(A, 7);
        Check(Format(A[7]) + ',' + Format(A[6]), 'Yes,No');
    end;

    [Test]
    procedure DateArrayVarCall()
    var
        A: array[10] of Date;
    begin
        PutDate(A, 3);
        Check(Format(A[3], 0, 9), '2026-01-01');
    end;

    [Test]
    procedure TextArrayVarCall()
    var
        A: array[10] of Text[5];
    begin
        PutText(A, 2);
        Check(A[2], 'abcde');
    end;

    [Test]
    procedure CodeArrayVarCall()
    var
        A: array[10] of Code[5];
    begin
        PutCode(A, 2);
        Check(A[2], 'AB');
    end;

    [Test]
    procedure VariantArrayVarCall()
    var
        A: array[10] of Variant;
        T: Text;
    begin
        PutVariant(A, 2);
        T := A[2];
        Check(T, 'v');
    end;

    [Test]
    procedure TwoDimensionalIntegerArrayVarCall()
    var
        A: array[3, 3] of Integer;
    begin
        PutMatrix(A, 2, 3);
        Check(Format(A[2, 3]) + ',' + Format(A[3, 2]), '23,0');
    end;
}
