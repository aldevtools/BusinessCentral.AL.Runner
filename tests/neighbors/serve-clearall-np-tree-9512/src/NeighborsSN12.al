// Neighbor of the sale-tree ClearAll cell (corpus PR 1789; the ClearAll walk, assumption clear-all-walk): TestAlias.
// Expected: the root (and every non-SingleInstance node) is reset in place, the SingleInstance node keeps its state.

codeunit 91240 "SN12 Root"
{
    var
        Self: Codeunit "SN12 Root";
        Next: Codeunit "SN12 Mid";
        N: Integer;

    procedure Init(R: Codeunit "SN12 Root")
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

codeunit 91241 "SN12 Mid"
{
    var
        Next: Codeunit "SN12 Sess";
        M: Integer;

    procedure Wire(R: Codeunit "SN12 Root")
    begin
        M := 3;
        Next.Wire(R);
    end;

    procedure Get(): Integer
    begin
        exit(M);
    end;
}

codeunit 91242 "SN12 Sess"
{
    SingleInstance = true;
    var
        Root: Codeunit "SN12 Root";
        S: Integer;

    procedure Wire(R: Codeunit "SN12 Root")
    begin
        Root := R;
        S := 7;
    end;

    procedure Get(): Integer
    begin
        exit(S);
    end;
}

codeunit 91259 "SN12 TestAlias Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Root: Codeunit "SN12 Root";
        Root2: Codeunit "SN12 Root";

    [Test]
    procedure Test_ClearAll()
    begin
        Root.Init(Root);
        Root.SetN(5);
        Root2 := Root;
        ClearAll();
        if Root.GetN() <> 0 then
            Error('N not reset: %1', Root.GetN());
    end;
}
