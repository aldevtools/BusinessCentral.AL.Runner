// Neighbor of the sale-tree ClearAll cell (corpus PR 1789; the ClearAll walk, assumption clear-all-walk): PlainOwner.
// Expected: the root (and every non-SingleInstance node) is reset in place, the SingleInstance node keeps its state.

codeunit 91260 "SN13 Root"
{
    var
        Self: Codeunit "SN13 Root";
        Next: Codeunit "SN13 Mid";
        N: Integer;

    procedure Init(R: Codeunit "SN13 Root")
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

codeunit 91261 "SN13 Mid"
{
    var
        Next: Codeunit "SN13 Sess";
        M: Integer;

    procedure Wire(R: Codeunit "SN13 Root")
    begin
        M := 3;
        Next.Wire(R);
    end;

    procedure Get(): Integer
    begin
        exit(M);
    end;
}

codeunit 91262 "SN13 Sess"
{
    SingleInstance = true;
    var
        Root: Codeunit "SN13 Root";
        S: Integer;

    procedure Wire(R: Codeunit "SN13 Root")
    begin
        Root := R;
        S := 7;
    end;

    procedure Get(): Integer
    begin
        exit(S);
    end;
}

codeunit 91277 "SN13 Owner"
{
    var
        Root: Codeunit "SN13 Root";

    procedure Take(R: Codeunit "SN13 Root")
    begin
        Root := R;
    end;

    procedure Wipe()
    begin
        ClearAll();
    end;
}

codeunit 91279 "SN13 PlainOwner Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Root: Codeunit "SN13 Root";
        Owner: Codeunit "SN13 Owner";

    [Test]
    procedure Test_ClearAll()
    begin
        Root.Init(Root);
        Root.SetN(5);
        Owner.Take(Root);
        Owner.Wipe();
        if Root.GetN() <> 0 then
            Error('N not reset: %1', Root.GetN());
    end;
}
