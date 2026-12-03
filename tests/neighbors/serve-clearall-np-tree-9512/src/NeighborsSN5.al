// Neighbor of the sale-tree ClearAll cell (corpus PR 1789; the ClearAll walk, assumption clear-all-walk): TableNo.
// Expected: the root (and every non-SingleInstance node) is reset in place, the SingleInstance node keeps its state.

table 91118 "SN5 Rec"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 91100 "SN5 Root"
{
    var
        Self: Codeunit "SN5 Root";
        Next: Codeunit "SN5 Mid";
        N: Integer;

    procedure Init(R: Codeunit "SN5 Root")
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

codeunit 91101 "SN5 Mid"
{
    TableNo = "SN5 Rec";
    var
        Next: Codeunit "SN5 Sess";
        M: Integer;

    trigger OnRun()
    begin
    end;

    procedure Wire(R: Codeunit "SN5 Root")
    begin
        M := 3;
        Next.Wire(R);
    end;

    procedure Get(): Integer
    begin
        exit(M);
    end;
}

codeunit 91102 "SN5 Sess"
{
    SingleInstance = true;
    var
        Root: Codeunit "SN5 Root";
        S: Integer;

    procedure Wire(R: Codeunit "SN5 Root")
    begin
        Root := R;
        S := 7;
    end;

    procedure Get(): Integer
    begin
        exit(S);
    end;
}

codeunit 91119 "SN5 TableNo Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Root: Codeunit "SN5 Root";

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
