// Neighbor of the sale-tree ClearAll cell (corpus PR 1789; the ClearAll walk, assumption clear-all-walk): Uncalled.
// Expected: the root (and every non-SingleInstance node) is reset in place, the SingleInstance node keeps its state.

codeunit 91300 "SN15 Root"
{
    var
        Self: Codeunit "SN15 Root";
        Next: Codeunit "SN15 Mid";
        N: Integer;

    procedure Init(R: Codeunit "SN15 Root")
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

codeunit 91301 "SN15 Mid"
{
    var
        Next: Codeunit "SN15 Sess";
        M: Integer;

    procedure Wire(R: Codeunit "SN15 Root")
    begin
        M := 3;
        Next.Wire(R);
    end;

    procedure Get(): Integer
    begin
        exit(M);
    end;
}

codeunit 91302 "SN15 Sess"
{
    SingleInstance = true;
    var
        Root: Codeunit "SN15 Root";
        S: Integer;

    procedure Wire(R: Codeunit "SN15 Root")
    begin
        Root := R;
        S := 7;
    end;

    procedure Get(): Integer
    begin
        exit(S);
    end;
}

codeunit 91319 "SN15 Uncalled Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Root: Codeunit "SN15 Root";

    [Test]
    procedure Test_ClearAll()
    begin
        ClearAll();
        if Root.GetN() <> 0 then
            Error('N not reset: %1', Root.GetN());
    end;
}
