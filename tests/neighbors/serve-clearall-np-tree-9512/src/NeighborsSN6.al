// Neighbor of the sale-tree ClearAll cell (corpus PR 1789; the ClearAll walk, assumption clear-all-walk): Interface.
// Expected: the root (and every non-SingleInstance node) is reset in place, the SingleInstance node keeps its state.

interface "SN6 Face"
{
    procedure Get(): Integer;
}

codeunit 91120 "SN6 Root"
{
    var
        Self: Codeunit "SN6 Root";
        Next: Codeunit "SN6 Mid";
        N: Integer;

    procedure Init(R: Codeunit "SN6 Root")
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

codeunit 91121 "SN6 Mid" implements "SN6 Face"
{
    var
        Next: Codeunit "SN6 Sess";
        M: Integer;

    procedure Wire(R: Codeunit "SN6 Root")
    begin
        M := 3;
        Next.Wire(R);
    end;

    procedure Get(): Integer
    begin
        exit(M);
    end;
}

codeunit 91122 "SN6 Sess"
{
    SingleInstance = true;
    var
        Root: Codeunit "SN6 Root";
        S: Integer;

    procedure Wire(R: Codeunit "SN6 Root")
    begin
        Root := R;
        S := 7;
    end;

    procedure Get(): Integer
    begin
        exit(S);
    end;
}

codeunit 91139 "SN6 Interface Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Root: Codeunit "SN6 Root";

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
