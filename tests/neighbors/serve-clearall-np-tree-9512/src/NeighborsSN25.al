// Neighbor of the sale-tree ClearAll cell (corpus PR 1789; the ClearAll walk, assumption clear-all-walk): SessionViaHelper. Shape: a local helper of the test codeunit calls the session routine that runs the ClearAll (the shape of Setup() calling Sess.Construct(), ClearSharedCodeunitSaleTree.al Tree_ClearAllSameTest). Served.
// Expected: the root (and every non-SingleInstance node) is reset in place, the SingleInstance node keeps its state.

table 91518 "SN25 Rec"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 91500 "SN25 Root"
{
    var
        Self: Codeunit "SN25 Root";
        Next: Codeunit "SN25 Mid";
        N: Integer;

    procedure Init(R: Codeunit "SN25 Root")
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

codeunit 91501 "SN25 Mid"
{
    var
        Next: Codeunit "SN25 Sess";
        M: Integer;
        Refs: array[2] of RecordRef;

    procedure Wire(R: Codeunit "SN25 Root")
    begin
        M := 3;
        Next.Wire(R);
    end;

    procedure Get(): Integer
    begin
        exit(M);
    end;
}

codeunit 91502 "SN25 Sess"
{
    SingleInstance = true;
    var
        Root: Codeunit "SN25 Root";
        S: Integer;

    procedure Wire(R: Codeunit "SN25 Root")
    begin
        Root := R;
        S := 7;
    end;

    procedure Reset()
    begin
        ClearAll();
    end;

    procedure Get(): Integer
    begin
        exit(S);
    end;
}

codeunit 91519 "SN25 SessionViaHelper Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Root: Codeunit "SN25 Root";
        Sess: Codeunit "SN25 Sess";
        Wrap: Codeunit "SN25 Wrap";

    local procedure ViaHelper()
    begin
        Sess.Reset();
    end;

    [Test]
    procedure Test_ClearAll()
    begin
        Root.Init(Root);
        Root.SetN(5);
        ViaHelper();
        if Root.GetN() <> 0 then
            Error('N not reset: %1', Root.GetN());
    end;
}

codeunit 91505 "SN25 Wrap"
{
    procedure CallIt(var S: Codeunit "SN25 Sess")
    begin
        S.Reset();
    end;
}
