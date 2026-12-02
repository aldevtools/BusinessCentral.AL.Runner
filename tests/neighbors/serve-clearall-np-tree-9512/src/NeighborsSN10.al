// Neighbor of the sale-tree ClearAll cell (corpus PR 1789; the ClearAll walk, assumption clear-all-walk): Depth5.
// Expected: the root (and every non-SingleInstance node) is reset in place, the SingleInstance node keeps its state.

codeunit 91200 "SN10 Root"
{
    var
        Self: Codeunit "SN10 Root";
        Next: Codeunit "SN10 Mid";
        N: Integer;

    procedure Init(R: Codeunit "SN10 Root")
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

codeunit 91201 "SN10 Mid"
{
    var
        Next: Codeunit "SN10 Sess";
        M: Integer;

    procedure Wire(R: Codeunit "SN10 Root")
    begin
        M := 3;
        Next.Wire(R);
    end;

    procedure Get(): Integer
    begin
        exit(M);
    end;
}

codeunit 91202 "SN10 Sess"
{
    SingleInstance = true;
    var
        Root: Codeunit "SN10 Root";
        S: Integer;
        T: Codeunit "SN10 T3";

    procedure Wire(R: Codeunit "SN10 Root")
    begin
        Root := R;
        S := 7;
        T.Wire(R);
    end;

    procedure Get(): Integer
    begin
        exit(S);
    end;
}

codeunit 91203 "SN10 T3"
{
    var
        Next: Codeunit "SN10 T4";
        M: Integer;

    procedure Wire(R: Codeunit "SN10 Root")
    begin
        M := 4;
        Next.Wire(R);
    end;
}

codeunit 91204 "SN10 T4"
{
    var
        Next: Codeunit "SN10 T5";
        M: Integer;

    procedure Wire(R: Codeunit "SN10 Root")
    begin
        M := 4;
        Next.Wire(R);
    end;
}

codeunit 91205 "SN10 T5"
{
    var
        M: Integer;

    procedure Wire(R: Codeunit "SN10 Root")
    begin
        M := 4;
    end;
}

codeunit 91219 "SN10 Depth5 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Root: Codeunit "SN10 Root";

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
