// Neighbor of the sale-tree ClearAll cell (corpus PR 1789; the ClearAll walk, assumption clear-all-walk): DateGlobal.
// Expected: the root (and every non-SingleInstance node) is reset in place, the SingleInstance node keeps its state.

codeunit 91160 "SN8 Root"
{
    var
        Self: Codeunit "SN8 Root";
        Next: Codeunit "SN8 Mid";
        N: Integer;

    procedure Init(R: Codeunit "SN8 Root")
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

codeunit 91161 "SN8 Mid"
{
    var
        Next: Codeunit "SN8 Sess";
        M: Integer;
        D: Date;

    procedure Wire(R: Codeunit "SN8 Root")
    begin
        M := 3;
        Next.Wire(R);
    end;

    procedure Get(): Integer
    begin
        exit(M);
    end;
}

codeunit 91162 "SN8 Sess"
{
    SingleInstance = true;
    var
        Root: Codeunit "SN8 Root";
        S: Integer;

    procedure Wire(R: Codeunit "SN8 Root")
    begin
        Root := R;
        S := 7;
    end;

    procedure Get(): Integer
    begin
        exit(S);
    end;
}

codeunit 91179 "SN8 DateGlobal Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Root: Codeunit "SN8 Root";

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
