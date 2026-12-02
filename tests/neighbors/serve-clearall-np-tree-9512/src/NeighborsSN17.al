// Neighbor of the sale-tree ClearAll cell (corpus PR 1789; the ClearAll walk, assumption clear-all-walk): ClosedRecordRef.
// Expected: the root (and every non-SingleInstance node) is reset in place, the SingleInstance node keeps its state.

table 91358 "SN17 Rec"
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

codeunit 91340 "SN17 Root"
{
    var
        Self: Codeunit "SN17 Root";
        Next: Codeunit "SN17 Mid";
        N: Integer;

    procedure Init(R: Codeunit "SN17 Root")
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

codeunit 91341 "SN17 Mid"
{
    var
        Next: Codeunit "SN17 Sess";
        M: Integer;
        Refs: array[2] of RecordRef;

    procedure Wire(R: Codeunit "SN17 Root")
    begin
        M := 3;
        Next.Wire(R);
    end;

    procedure Get(): Integer
    begin
        exit(M);
    end;
}

codeunit 91342 "SN17 Sess"
{
    SingleInstance = true;
    var
        Root: Codeunit "SN17 Root";
        S: Integer;

    procedure Wire(R: Codeunit "SN17 Root")
    begin
        Root := R;
        S := 7;
    end;

    procedure Get(): Integer
    begin
        exit(S);
    end;
}

codeunit 91359 "SN17 ClosedRecordRef Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Root: Codeunit "SN17 Root";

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
