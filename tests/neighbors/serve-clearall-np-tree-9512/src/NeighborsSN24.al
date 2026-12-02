// Neighbor of the sale-tree ClearAll cell (corpus PR 1789; the ClearAll walk, assumption clear-all-walk): ServedOpenFiltered.
// Shape: an open filtered first element: closed by the ClearAll (ClearSharedCodeunitTreeKinds.al:272-273, :285-286). Served. The root is reset in place, the SingleInstance node keeps its state.

table 91498 "SN24 Rec"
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

codeunit 91480 "SN24 Root"
{
    var
        Self: Codeunit "SN24 Root";
        Next: Codeunit "SN24 Mid";
        N: Integer;

    procedure Init(R: Codeunit "SN24 Root")
    begin
        Self := R;
        Next.Wire(R);
    end;

    procedure SetN(V: Integer)
    begin
        N := V;
    end;

    procedure MidIsOpen(): Boolean
    begin
        exit(Next.IsOpen());
    end;

    procedure GetN(): Integer
    begin
        exit(N);
    end;
}

codeunit 91481 "SN24 Mid"
{
    var
        Next: Codeunit "SN24 Sess";
        M: Integer;
        Refs: array[2] of RecordRef;

    procedure Wire(R: Codeunit "SN24 Root")
    begin
        M := 3;
        Refs[1].Open(Database::"SN24 Rec");
        Refs[1].Field(1).SetFilter('1..5');
        Next.Wire(R);
    end;

    procedure IsOpen(): Boolean
    begin
        exit(Refs[1].Number() <> 0);
    end;

    procedure Get(): Integer
    begin
        exit(M);
    end;
}

codeunit 91482 "SN24 Sess"
{
    SingleInstance = true;
    var
        Root: Codeunit "SN24 Root";
        S: Integer;

    procedure Wire(R: Codeunit "SN24 Root")
    begin
        Root := R;
        S := 7;
    end;

    procedure Get(): Integer
    begin
        exit(S);
    end;
}

codeunit 91499 "SN24 ServedOpenFiltered Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Root: Codeunit "SN24 Root";

    [Test]
    procedure Test_ClearAll()
    begin
        Root.Init(Root);
        Root.SetN(5);
        ClearAll();
        if Root.GetN() <> 0 then
            Error('N not reset: %1', Root.GetN());
        if Root.MidIsOpen() then
            Error('RecordRef element still open');
    end;
}
