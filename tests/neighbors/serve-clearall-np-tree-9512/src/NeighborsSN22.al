// Neighbor of the sale-tree ClearAll cell (corpus PR 1789; the ClearAll walk, assumption clear-all-walk): SharedWithVariant.
// Shape: an open RecordRef element a Variant global shares; in the cells only the element holds its record. Keeps main's answer: ClearSharedCodeunitTreeKinds.al (corpus PR 1789) measures array[3] of RecordRef, one open, one filter.

table 91458 "SN22 Rec"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Code; Code[20]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 91440 "SN22 Root"
{
    var
        Self: Codeunit "SN22 Root";
        Next: Codeunit "SN22 Mid";
        N: Integer;

    procedure Init(R: Codeunit "SN22 Root")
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

codeunit 91441 "SN22 Mid"
{
    var
        Next: Codeunit "SN22 Sess";
        M: Integer;
        Refs: array[2] of RecordRef;
        V: Variant;

    procedure Wire(R: Codeunit "SN22 Root")
    begin
        M := 3;
        Refs[1].Open(Database::"SN22 Rec");
        Refs[1].Field(1).SetFilter('1..5');
        V := Refs[1];
        Next.Wire(R);
    end;

    procedure Get(): Integer
    begin
        exit(M);
    end;
}

codeunit 91442 "SN22 Sess"
{
    SingleInstance = true;
    var
        Root: Codeunit "SN22 Root";
        S: Integer;

    procedure Wire(R: Codeunit "SN22 Root")
    begin
        Root := R;
        S := 7;
    end;

    procedure Get(): Integer
    begin
        exit(S);
    end;
}

codeunit 91459 "SN22 SharedWithVariant Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Root: Codeunit "SN22 Root";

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
