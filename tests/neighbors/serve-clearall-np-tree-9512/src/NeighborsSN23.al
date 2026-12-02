// Neighbor of the sale-tree ClearAll cell (corpus PR 1789; the ClearAll walk, assumption clear-all-walk): ScalarRecordRef.
// Shape: an open RecordRef global that is no array element. Served by the walk (clear-all-walk): it reads each RecordRef as main's tree cells do (no row read or written, only the node holds it), not the open elements or filters. The root is reset in place, the SingleInstance node keeps its state.

table 91478 "SN23 Rec"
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

codeunit 91460 "SN23 Root"
{
    var
        Self: Codeunit "SN23 Root";
        Next: Codeunit "SN23 Mid";
        N: Integer;

    procedure Init(R: Codeunit "SN23 Root")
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

codeunit 91461 "SN23 Mid"
{
    var
        Next: Codeunit "SN23 Sess";
        M: Integer;
        Single: RecordRef;

    procedure Wire(R: Codeunit "SN23 Root")
    begin
        M := 3;
        Single.Open(Database::"SN23 Rec");
        Single.Field(1).SetFilter('1..5');
        Next.Wire(R);
    end;

    procedure Get(): Integer
    begin
        exit(M);
    end;
}

codeunit 91462 "SN23 Sess"
{
    SingleInstance = true;
    var
        Root: Codeunit "SN23 Root";
        S: Integer;

    procedure Wire(R: Codeunit "SN23 Root")
    begin
        Root := R;
        S := 7;
    end;

    procedure Get(): Integer
    begin
        exit(S);
    end;
}

codeunit 91479 "SN23 ScalarRecordRef Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Root: Codeunit "SN23 Root";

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
