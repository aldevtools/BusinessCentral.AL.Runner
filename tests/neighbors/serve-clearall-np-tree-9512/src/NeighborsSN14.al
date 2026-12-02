// Neighbor of the sale-tree ClearAll cell (corpus PR 1789; the ClearAll walk, assumption clear-all-walk): Helper.
// Expected: the root (and every non-SingleInstance node) is reset in place, the SingleInstance node keeps its state.

codeunit 91280 "SN14 Root"
{
    var
        Self: Codeunit "SN14 Root";
        Next: Codeunit "SN14 Mid";
        N: Integer;

    procedure Init(R: Codeunit "SN14 Root")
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

codeunit 91281 "SN14 Mid"
{
    var
        Next: Codeunit "SN14 Sess";
        M: Integer;

    procedure Wire(R: Codeunit "SN14 Root")
    begin
        M := 3;
        Next.Wire(R);
    end;

    procedure Get(): Integer
    begin
        exit(M);
    end;
}

codeunit 91282 "SN14 Sess"
{
    SingleInstance = true;
    var
        Root: Codeunit "SN14 Root";
        S: Integer;

    procedure Wire(R: Codeunit "SN14 Root")
    begin
        Root := R;
        S := 7;
    end;

    procedure Get(): Integer
    begin
        exit(S);
    end;
}

codeunit 91299 "SN14 Helper Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Root: Codeunit "SN14 Root";

    local procedure Wipe()
    begin
        ClearAll();
    end;

    [Test]
    procedure Test_ClearAll()
    begin
        Root.Init(Root);
        Root.SetN(5);
        Wipe();
        if Root.GetN() <> 0 then
            Error('N not reset: %1', Root.GetN());
    end;
}
