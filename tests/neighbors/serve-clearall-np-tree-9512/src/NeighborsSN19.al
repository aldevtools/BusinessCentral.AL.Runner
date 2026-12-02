// Neighbor of the sale-tree ClearAll cell (corpus PR 1789; the ClearAll walk, assumption clear-all-walk): TwoFilters.
// Shape: an open RecordRef element with two filters. Served by the walk (clear-all-walk): it reads each RecordRef as main's tree cells do (no row read or written, only the node holds it), not the open elements or filters. The root is reset in place, the SingleInstance node keeps its state.

table 91398 "SN19 Rec"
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

codeunit 91380 "SN19 Root"
{
    var
        Self: Codeunit "SN19 Root";
        Next: Codeunit "SN19 Mid";
        N: Integer;

    procedure Init(R: Codeunit "SN19 Root")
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

codeunit 91381 "SN19 Mid"
{
    var
        Next: Codeunit "SN19 Sess";
        M: Integer;
        Refs: array[2] of RecordRef;

    procedure Wire(R: Codeunit "SN19 Root")
    begin
        M := 3;
        Refs[1].Open(Database::"SN19 Rec");
        Refs[1].Field(1).SetFilter('1..5');
        Refs[1].Field(2).SetFilter('A*');
        Next.Wire(R);
    end;

    procedure Get(): Integer
    begin
        exit(M);
    end;
}

codeunit 91382 "SN19 Sess"
{
    SingleInstance = true;
    var
        Root: Codeunit "SN19 Root";
        S: Integer;

    procedure Wire(R: Codeunit "SN19 Root")
    begin
        Root := R;
        S := 7;
    end;

    procedure Get(): Integer
    begin
        exit(S);
    end;
}

codeunit 91399 "SN19 TwoFilters Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Root: Codeunit "SN19 Root";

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
