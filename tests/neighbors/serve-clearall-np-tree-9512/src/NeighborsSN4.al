// Neighbor of the sale-tree ClearAll cell (corpus PR 1789; the ClearAll walk, assumption clear-all-walk): TwoSi.
// Expected: the root (and every non-SingleInstance node) is reset in place, the SingleInstance node keeps its state.

codeunit 91080 "SN4 Root"
{
    var
        Self: Codeunit "SN4 Root";
        Next: Codeunit "SN4 Mid";
        N: Integer;

    procedure Init(R: Codeunit "SN4 Root")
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

codeunit 91081 "SN4 Mid"
{
    SingleInstance = true;
    var
        Next: Codeunit "SN4 Sess";
        M: Integer;

    procedure Wire(R: Codeunit "SN4 Root")
    begin
        M := 3;
        Next.Wire(R);
    end;

    procedure Get(): Integer
    begin
        exit(M);
    end;
}

codeunit 91082 "SN4 Sess"
{
    SingleInstance = true;
    var
        Root: Codeunit "SN4 Root";
        S: Integer;

    procedure Wire(R: Codeunit "SN4 Root")
    begin
        Root := R;
        S := 7;
    end;

    procedure Get(): Integer
    begin
        exit(S);
    end;
}

codeunit 91099 "SN4 TwoSi Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Root: Codeunit "SN4 Root";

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
