// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/system/system-copyarray-method
// Scope: in-scope
// Fixtures used: Probe Observer (69160)
// BC versions: 27.5, 28.5, 29.0

// Area: CopyArray with one array as destination and source.
table 59963 "LT CopyArray Self Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[50]) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 59961 "LT CopyArray Self State"
{
    var
        V: Integer;

    procedure SetV(x: Integer)
    begin
        V := x;
    end;

    procedure GetV(): Integer
    begin
        exit(V);
    end;
}

codeunit 59962 "LT CopyArray Self"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Both(var X: array[3] of Integer; var Y: array[3] of Integer; Pos: Integer; Len: Integer)
    begin
        CopyArray(X, Y, Pos, Len);
    end;

    local procedure Ints(var A: array[3] of Integer)
    begin
        A[1] := 7;
        A[2] := 8;
        A[3] := 9;
    end;

    local procedure J(var A: array[3] of Integer): Text
    begin
        exit(StrSubstNo('%1,%2,%3', A[1], A[2], A[3]));
    end;

    [TryFunction]
    local procedure Self(var A: array[3] of Integer; Pos: Integer; Len: Integer)
    begin
        if Len = -99 then
            CopyArray(A, A, Pos)
        else
            CopyArray(A, A, Pos, Len);
    end;

    local procedure Check(Actual: Text; Expected: Text)
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('result', Actual);
        Observer.Expect('result', Expected);
        Observer.Verify();
    end;

    local procedure Cell(Pos: Integer; Len: Integer; Expected: Text)
    var
        A: array[3] of Integer;
        Ok: Boolean;
    begin
        Ints(A);
        ClearLastError();
        Ok := Self(A, Pos, Len);
        Check(StrSubstNo('%1|%2|%3', Ok, J(A), GetLastErrorText()), Expected);
    end;

    [Test]
    procedure INT_P1()
    begin
        Cell(1, -99, 'Yes|7,8,9|');
    end;

    [Test]
    procedure INT_P1L3()
    begin
        Cell(1, 3, 'Yes|7,8,9|');
    end;

    [Test]
    procedure INT_P2()
    begin
        Cell(2, -99, 'No|7,8,9|CopyArray: The length parameter 2 does not match the length of the destination array 3.');
    end;

    [Test]
    procedure INT_P1L2()
    begin
        Cell(1, 2, 'No|7,8,9|CopyArray: The length parameter 2 does not match the length of the destination array 3.');
    end;

    [Test]
    procedure INT_P2L2()
    begin
        Cell(2, 2, 'No|7,8,9|CopyArray: The length parameter 2 does not match the length of the destination array 3.');
    end;

    [Test]
    procedure INT_VARALIAS()
    var
        A: array[3] of Integer;
    begin
        Ints(A);
        Both(A, A, 1, 3);
        Check(J(A), '7,8,9');
    end;

    [Test]
    procedure TXT_P1()
    var
        A: array[2] of Text;
    begin
        A[1] := 'a';
        A[2] := 'b';
        CopyArray(A, A, 1);
        Check(StrSubstNo('%1,%2', A[1], A[2]), 'a,b');
    end;

    [Test]
    procedure REC_P1()
    var
        A: array[2] of Record "LT CopyArray Self Row" temporary;
    begin
        A[1].Id := 1;
        A[1].Name := 'one';
        A[1].Insert();
        A[1].Name := 'changed';
        A[1].SetRange(Id, 1);
        A[2].Id := 2;
        A[2].Name := 'two';
        A[2].Insert();
        CopyArray(A, A, 1);
        Check(StrSubstNo('%1,%2,%3,%4|%5,%6,%7', A[1].Id, A[1].Name, A[1].GetFilters(), A[1].Count(), A[2].Id, A[2].Name, A[2].Count()), '1,changed,Id: 1,1|2,two,2');
    end;

    [Test]
    procedure CU_P1()
    var
        A: array[2] of Codeunit "LT CopyArray Self State";
    begin
        A[1].SetV(11);
        A[2].SetV(22);
        CopyArray(A, A, 1);
        Check(StrSubstNo('%1,%2', A[1].GetV(), A[2].GetV()), '11,22');
    end;

    [Test]
    procedure INT_P2L3()
    begin
        Cell(2, 3, 'No|7,8,9|CopyArray: The source index 1 is outside the valid range 0..3.');
    end;
}
