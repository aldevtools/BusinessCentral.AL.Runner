// Neighbor of the sale-tree ClearAll cell (corpus PR 1789; the ClearAll walk, assumption clear-all-walk): LoadedRow.
// Shape: an open RecordRef element that wrote a row. Refused as on main; no cell measures it. The root is reset in place, the SingleInstance node keeps its state.

table 91418 "SN20 Rec"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Code; Code[20]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 91400 "SN20 Root"
{
    var
        Self: Codeunit "SN20 Root";
        Next: Codeunit "SN20 Mid";
        N: Integer;

    procedure Init(R: Codeunit "SN20 Root")
    begin
        Self := R;
        Next.Wire(R);
    end;

    procedure SetN(V: Integer)
    begin
        N := V;
    end;

    procedure GetN(): Integer
    begin
        exit(N);
    end;
}

codeunit 91401 "SN20 Mid"
{
    var
        Next: Codeunit "SN20 Sess";
        M: Integer;
        Refs: array[2] of RecordRef;

    procedure Wire(R: Codeunit "SN20 Root")
    begin
        M := 3;
        Refs[1].Open(Database::"SN20 Rec");
        Refs[1].Field(1).Value := 1;
        Refs[1].Insert();
        Refs[1].Field(1).SetFilter('1..5');
        Next.Wire(R);
    end;

    procedure Get(): Integer
    begin
        exit(M);
    end;
}

codeunit 91402 "SN20 Sess"
{
    SingleInstance = true;
    var
        Root: Codeunit "SN20 Root";
        S: Integer;

    procedure Wire(R: Codeunit "SN20 Root")
    begin
        Root := R;
        S := 7;
    end;

    procedure Get(): Integer
    begin
        exit(S);
    end;
}

codeunit 91419 "SN20 LoadedRow Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Root: Codeunit "SN20 Root";

    [Test]
    procedure Test_ClearAll()
    begin
        Root.Init(Root);
        Root.SetN(5);
        ClearAll();
        if Root.GetN() <> 0 then
            Error('N not reset: %1', Root.GetN());
    end;
}
