// Neighbor of the sale-tree ClearAll cell (corpus PR 1789; the ClearAll walk, assumption clear-all-walk): SessionDirect. Shape: the test method calls the session routine that runs the ClearAll (ClearSharedCodeunitSaleTree.al Tree_SessionClearAll). Served.
// Expected: the root (and every non-SingleInstance node) is reset in place, the SingleInstance node keeps its state.

table 91558 "SN27 Rec"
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

codeunit 91540 "SN27 Root"
{
    var
        Self: Codeunit "SN27 Root";
        Next: Codeunit "SN27 Mid";
        N: Integer;

    procedure Init(R: Codeunit "SN27 Root")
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

codeunit 91541 "SN27 Mid"
{
    var
        Next: Codeunit "SN27 Sess";
        M: Integer;
        Refs: array[2] of RecordRef;

    procedure Wire(R: Codeunit "SN27 Root")
    begin
        M := 3;
        Next.Wire(R);
    end;

    procedure Get(): Integer
    begin
        exit(M);
    end;
}

codeunit 91542 "SN27 Sess"
{
    SingleInstance = true;
    var
        Root: Codeunit "SN27 Root";
        S: Integer;

    procedure Wire(R: Codeunit "SN27 Root")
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

codeunit 91559 "SN27 SessionDirect Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Root: Codeunit "SN27 Root";
        Sess: Codeunit "SN27 Sess";
        Wrap: Codeunit "SN27 Wrap";

    local procedure ViaHelper()
    begin
        Sess.Reset();
    end;

    [Test]
    procedure Test_ClearAll()
    begin
        Root.Init(Root);
        Root.SetN(5);
        Sess.Reset();
        if Root.GetN() <> 0 then
            Error('N not reset: %1', Root.GetN());
    end;
}

codeunit 91545 "SN27 Wrap"
{
    procedure CallIt(var S: Codeunit "SN27 Sess")
    begin
        S.Reset();
    end;
}
