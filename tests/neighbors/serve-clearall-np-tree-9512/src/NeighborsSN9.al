// Neighbor of the sale-tree ClearAll cell (corpus PR 1789; the ClearAll walk, assumption clear-all-walk): PlainCycle.
// Expected: refused on main and head. "SN9 Other".Back is a codeunit global no call made, whose type ("SN9 Mid") is on the
// path from the root: no probe of the ClearAll walk measures one, so the walk keeps main's refusal.

codeunit 91180 "SN9 Root"
{
    var
        Self: Codeunit "SN9 Root";
        Next: Codeunit "SN9 Mid";
        N: Integer;

    procedure Init(R: Codeunit "SN9 Root")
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

codeunit 91181 "SN9 Mid"
{
    var
        Next: Codeunit "SN9 Sess";
        M: Integer;
        Other: Codeunit "SN9 Other";

    procedure Wire(R: Codeunit "SN9 Root")
    begin
        M := 3;
        Next.Wire(R);
        Other.Wire(R);
    end;

    procedure Get(): Integer
    begin
        exit(M);
    end;
}

codeunit 91182 "SN9 Sess"
{
    SingleInstance = true;
    var
        Root: Codeunit "SN9 Root";
        S: Integer;

    procedure Wire(R: Codeunit "SN9 Root")
    begin
        Root := R;
        S := 7;
    end;

    procedure Get(): Integer
    begin
        exit(S);
    end;
}

codeunit 91183 "SN9 Other"
{
    var
        Back: Codeunit "SN9 Mid";
        M: Integer;

    procedure Wire(R: Codeunit "SN9 Root")
    begin
        M := 5;
    end;
}

codeunit 91199 "SN9 PlainCycle Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Root: Codeunit "SN9 Root";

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
