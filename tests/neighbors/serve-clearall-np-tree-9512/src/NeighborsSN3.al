// Neighbor of the sale-tree ClearAll cell (corpus PR 1789; the ClearAll walk, assumption clear-all-walk): SiDepth3.
// Expected: the root (and every non-SingleInstance node) is reset in place, the SingleInstance node keeps its state.

codeunit 91060 "SN3 Root"
{
    var
        Self: Codeunit "SN3 Root";
        Next: Codeunit "SN3 A";
        N: Integer;

    procedure Init(R: Codeunit "SN3 Root")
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

codeunit 91061 "SN3 A"
{
    var
        Next: Codeunit "SN3 B";
        M: Integer;

    procedure Wire(R: Codeunit "SN3 Root")
    begin
        M := 3;
        Next.Wire(R);
    end;

    procedure Get(): Integer
    begin
        exit(M);
    end;
}

codeunit 91062 "SN3 B"
{
    var
        Next: Codeunit "SN3 Sess";
        M: Integer;

    procedure Wire(R: Codeunit "SN3 Root")
    begin
        M := 3;
        Next.Wire(R);
    end;

    procedure Get(): Integer
    begin
        exit(M);
    end;
}

codeunit 91063 "SN3 Sess"
{
    SingleInstance = true;
    var
        Root: Codeunit "SN3 Root";
        S: Integer;

    procedure Wire(R: Codeunit "SN3 Root")
    begin
        Root := R;
        S := 7;
    end;

    procedure Get(): Integer
    begin
        exit(S);
    end;
}

codeunit 91079 "SN3 SiDepth3 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Root: Codeunit "SN3 Root";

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
