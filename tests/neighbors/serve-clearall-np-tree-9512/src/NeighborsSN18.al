// Neighbor of the sale-tree ClearAll cell (corpus PR 1789; the ClearAll walk, assumption clear-all-walk): SecondElementOpen.
// Shape: a second RecordRef array element open; only the first is measured. Served by the walk (clear-all-walk): it reads each RecordRef as main's tree cells do (no row read or written, only the node holds it), not the open elements or filters. The root is reset in place, the SingleInstance node keeps its state.

table 91378 "SN18 Rec"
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

codeunit 91360 "SN18 Root"
{
    var
        Self: Codeunit "SN18 Root";
        Next: Codeunit "SN18 Mid";
        N: Integer;

    procedure Init(R: Codeunit "SN18 Root")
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

codeunit 91361 "SN18 Mid"
{
    var
        Next: Codeunit "SN18 Sess";
        M: Integer;
        Refs: array[2] of RecordRef;

    procedure Wire(R: Codeunit "SN18 Root")
    begin
        M := 3;
        Refs[1].Open(Database::"SN18 Rec");
        Refs[1].Field(1).SetFilter('1..5');
        Refs[2].Open(Database::"SN18 Rec");
        Refs[2].Field(1).SetFilter('1..5');
        Next.Wire(R);
    end;

    procedure Get(): Integer
    begin
        exit(M);
    end;
}

codeunit 91362 "SN18 Sess"
{
    SingleInstance = true;
    var
        Root: Codeunit "SN18 Root";
        S: Integer;

    procedure Wire(R: Codeunit "SN18 Root")
    begin
        Root := R;
        S := 7;
    end;

    procedure Get(): Integer
    begin
        exit(S);
    end;
}

codeunit 91379 "SN18 SecondElementOpen Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Root: Codeunit "SN18 Root";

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
