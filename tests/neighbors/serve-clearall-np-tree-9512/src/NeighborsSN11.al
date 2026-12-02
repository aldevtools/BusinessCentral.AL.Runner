// Neighbor of the sale-tree ClearAll cell (corpus PR 1789; the ClearAll walk, assumption clear-all-walk): VariantHolder.
// Expected: the root (and every non-SingleInstance node) is reset in place, the SingleInstance node keeps its state.

codeunit 91220 "SN11 Root"
{
    var
        Self: Codeunit "SN11 Root";
        Next: Codeunit "SN11 Mid";
        N: Integer;

    procedure Init(R: Codeunit "SN11 Root")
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

codeunit 91221 "SN11 Mid"
{
    var
        Next: Codeunit "SN11 Sess";
        M: Integer;

    procedure Wire(R: Codeunit "SN11 Root")
    begin
        M := 3;
        Next.Wire(R);
    end;

    procedure Get(): Integer
    begin
        exit(M);
    end;
}

codeunit 91222 "SN11 Sess"
{
    SingleInstance = true;
    var
        Root: Codeunit "SN11 Root";
        S: Integer;

    procedure Wire(R: Codeunit "SN11 Root")
    begin
        Root := R;
        S := 7;
    end;

    procedure Get(): Integer
    begin
        exit(S);
    end;
}

codeunit 91239 "SN11 VariantHolder Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Root: Codeunit "SN11 Root";
        V: Variant;

    [Test]
    procedure Test_ClearAll()
    begin
        Root.Init(Root);
        Root.SetN(5);
        V := Root;
        ClearAll();
        if Root.GetN() <> 0 then
            Error('N not reset: %1', Root.GetN());
    end;
}
