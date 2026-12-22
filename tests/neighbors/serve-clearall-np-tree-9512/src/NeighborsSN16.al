// Neighbor of the sale-tree ClearAll cell (corpus PR 1789; the ClearAll walk, assumption clear-all-walk): OpenRecordRef.
// Expected: keeps main's answer. The first array element is open with no filter; no cell measures that state (every measured open element has one field filter).

table 91338 "SN16 Rec"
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

codeunit 91320 "SN16 Root"
{
    var
        Self: Codeunit "SN16 Root";
        Next: Codeunit "SN16 Mid";
        N: Integer;

    procedure Init(R: Codeunit "SN16 Root")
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

codeunit 91321 "SN16 Mid"
{
    var
        Next: Codeunit "SN16 Sess";
        M: Integer;
        Refs: array[2] of RecordRef;

    procedure Wire(R: Codeunit "SN16 Root")
    begin
        M := 3;
        Refs[1].Open(Database::"SN16 Rec");
        Next.Wire(R);
    end;

    procedure Get(): Integer
    begin
        exit(M);
    end;
}

codeunit 91322 "SN16 Sess"
{
    SingleInstance = true;
    var
        Root: Codeunit "SN16 Root";
        S: Integer;

    procedure Wire(R: Codeunit "SN16 Root")
    begin
        Root := R;
        S := 7;
    end;

    procedure Get(): Integer
    begin
        exit(S);
    end;
}

codeunit 91339 "SN16 OpenRecordRef Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Root: Codeunit "SN16 Root";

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
