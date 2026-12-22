// Neighbor of the sale-tree ClearAll cell (corpus PR 1789; the ClearAll walk, assumption clear-all-walk): TextBuilder.
// Expected: the root (and every non-SingleInstance node) is reset in place, the SingleInstance node keeps its state.

codeunit 91140 "SN7 Root"
{
    var
        Self: Codeunit "SN7 Root";
        Next: Codeunit "SN7 Mid";
        N: Integer;

    procedure Init(R: Codeunit "SN7 Root")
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

codeunit 91141 "SN7 Mid"
{
    var
        Next: Codeunit "SN7 Sess";
        M: Integer;
        B: TextBuilder;

    procedure Wire(R: Codeunit "SN7 Root")
    begin
        M := 3;
        Next.Wire(R);
    end;

    procedure Get(): Integer
    begin
        exit(M);
    end;
}

codeunit 91142 "SN7 Sess"
{
    SingleInstance = true;
    var
        Root: Codeunit "SN7 Root";
        S: Integer;

    procedure Wire(R: Codeunit "SN7 Root")
    begin
        Root := R;
        S := 7;
    end;

    procedure Get(): Integer
    begin
        exit(S);
    end;
}

codeunit 91159 "SN7 TextBuilder Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Root: Codeunit "SN7 Root";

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
