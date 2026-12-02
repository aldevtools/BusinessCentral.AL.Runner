// Neighbor of the sale-tree ClearAll cell (corpus PR 1789; the ClearAll walk, assumption clear-all-walk): SessionViaWrapper. Shape: a routine of another codeunit calls the session routine that runs the ClearAll. Refused as on main; no cell measures it.
// Expected: the root (and every non-SingleInstance node) is reset in place, the SingleInstance node keeps its state.

table 91538 "SN26 Rec"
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

codeunit 91520 "SN26 Root"
{
    var
        Self: Codeunit "SN26 Root";
        Next: Codeunit "SN26 Mid";
        N: Integer;

    procedure Init(R: Codeunit "SN26 Root")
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

codeunit 91521 "SN26 Mid"
{
    var
        Next: Codeunit "SN26 Sess";
        M: Integer;
        Refs: array[2] of RecordRef;

    procedure Wire(R: Codeunit "SN26 Root")
    begin
        M := 3;
        Next.Wire(R);
    end;

    procedure Get(): Integer
    begin
        exit(M);
    end;
}

codeunit 91522 "SN26 Sess"
{
    SingleInstance = true;
    var
        Root: Codeunit "SN26 Root";
        S: Integer;

    procedure Wire(R: Codeunit "SN26 Root")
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

codeunit 91539 "SN26 SessionViaWrapper Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Root: Codeunit "SN26 Root";
        Sess: Codeunit "SN26 Sess";
        Wrap: Codeunit "SN26 Wrap";

    local procedure ViaHelper()
    begin
        Sess.Reset();
    end;

    [Test]
    procedure Test_ClearAll()
    begin
        Root.Init(Root);
        Root.SetN(5);
        Wrap.CallIt(Sess);
        if Root.GetN() <> 0 then
            Error('N not reset: %1', Root.GetN());
    end;
}

codeunit 91525 "SN26 Wrap"
{
    procedure CallIt(var S: Codeunit "SN26 Sess")
    begin
        S.Reset();
    end;
}
