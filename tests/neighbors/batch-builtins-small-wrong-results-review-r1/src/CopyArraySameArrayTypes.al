// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/system/system-copyarray-method
// Scope: in-scope
// Fixtures used: Probe Observer (69160)
// BC versions: 27.5, 28.5, 29.0

// Area: CopyArray with one array as destination and source, for element types that hold a reference or a state.
table 59969 "LT CopyArray Type Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[50]) { }
        field(3; Data; Blob) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

interface "LT CopyArray IState"
{
    procedure SetV(x: Integer);
    procedure GetV(): Integer;
}

codeunit 59971 "LT CopyArray IState Impl" implements "LT CopyArray IState"
{
    var
        V: Integer;

    procedure SetV(x: Integer)
    begin
        V := x;
    end;

    procedure GetV(): Integer
    begin
        exit(V);
    end;
}

codeunit 59972 "LT CopyArray Self Types"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Check(Actual: Text; Expected: Text)
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('result', Actual);
        Observer.Expect('result', Expected);
        Observer.Verify();
    end;

    [Test]
    procedure JSONOBJECT_P1()
    var
        A: array[2] of JsonObject;
        B: JsonObject;
        T1, T2, T3 : Text;
    begin
        A[1].Add('x', 1);
        A[2].Add('q', 9);
        B := A[1];
        CopyArray(A, A, 1);
        B.Add('y', 2);
        A[1].WriteTo(T1);
        B.WriteTo(T2);
        A[2].WriteTo(T3);
        Check(StrSubstNo('%1|%2|%3', T1, T2, T3), '{"x":1,"y":2}|{"x":1,"y":2}|{"q":9}');
    end;

    [Test]
    procedure VARIANT_RECORD_P1()
    var
        Row, Back, BackB : Record "LT CopyArray Type Row" temporary;
        A: array[2] of Variant;
        B: Variant;
    begin
        Row.Id := 1;
        Row.Name := 'one';
        Row.Insert();
        A[1] := Row;
        A[2] := 5;
        B := A[1];
        CopyArray(A, A, 1);
        Row.Name := 'later';
        Back := A[1];
        BackB := B;
        Check(StrSubstNo('%1|%2,%3,%4|%5,%6|%7', A[1].IsRecord(), Back.Id, Back.Name, Back.Count(), BackB.Name, BackB.Count(), Format(A[2])), 'Yes|1,one,0|one,0|5');
    end;

    [Test]
    procedure VARIANT_LIST_P1()
    var
        L, Back : List of [Text];
        A: array[2] of Variant;
    begin
        L.Add('x');
        A[1] := L;
        A[2] := 5;
        CopyArray(A, A, 1);
        L.Add('y');
        Back := A[1];
        Check(StrSubstNo('%1,%2', L.Count(), Back.Count()), '2,2');
    end;

    [Test]
    procedure RECORDREF_P1()
    var
        A: array[2] of RecordRef;
        B: RecordRef;
        F: FieldRef;
    begin
        Seed();
        A[1].Open(Database::"LT CopyArray Type Row");
        F := A[1].Field(1);
        F.SetRange(1);
        A[1].FindFirst();
        B := A[1];
        CopyArray(A, A, 1);
        F := B.Field(2);
        F.Value := 'viaB';
        Check(StrSubstNo('%1,%2,%3,%4|%5,%6', A[1].Number() <> 0, Format(A[1].Field(2).Value()), A[1].GetFilters(), A[1].Count(), B.Count(), A[2].Number()), 'Yes,viaB,Id: 1,1|1,0');
    end;

    [Test]
    procedure INTERFACE_P1()
    var
        S1, S2 : Codeunit "LT CopyArray IState Impl";
        A: array[2] of Interface "LT CopyArray IState";
        B: Interface "LT CopyArray IState";
    begin
        S1.SetV(11);
        S2.SetV(22);
        A[1] := S1;
        A[2] := S2;
        B := A[1];
        CopyArray(A, A, 1);
        B.SetV(33);
        Check(StrSubstNo('%1,%2,%3,%4', A[1].GetV(), B.GetV(), S1.GetV(), A[2].GetV()), '33,33,33,22');
    end;

    local procedure Seed()
    var
        Row: Record "LT CopyArray Type Row";
        OutS: OutStream;
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to 3 do begin
            Row.Init();
            Row.Id := I;
            Row.Name := 'n' + Format(I);
            Clear(Row.Data);
            if I = 1 then begin
                Row.Data.CreateOutStream(OutS);
                OutS.WriteText('stored');
            end;
            Row.Insert();
        end;
    end;

    [Test]
    procedure RECORD_STORED_FILTER_MARK_P1()
    var
        A: array[2] of Record "LT CopyArray Type Row";
        Filters: Text;
        Cnt, Marked : Integer;
        IsMarked: Boolean;
    begin
        Seed();
        A[1].Get(1);
        A[1].Mark(true);
        A[1].SetRange(Id, 1, 2);
        A[1].Name := 'changed';
        A[2].Get(3);
        CopyArray(A, A, 1);
        Filters := A[1].GetFilters();
        Cnt := A[1].Count();
        IsMarked := A[1].Mark();
        A[1].MarkedOnly(true);
        Marked := A[1].Count();
        Check(StrSubstNo('%1,%2,%3,%4,%5,%6|%7,%8', A[1].Id, A[1].Name, Filters, Cnt, IsMarked, Marked, A[2].Id, A[2].Name), '1,changed,Id: 1..2,2,Yes,1|3,n3');
    end;

    local procedure ReadBlob(var Row: Record "LT CopyArray Type Row") T: Text
    var
        InS: InStream;
    begin
        Row.Data.CreateInStream(InS);
        InS.ReadText(T);
    end;

    [Test]
    procedure RECORD_BLOB_LOADED_P1()
    var
        A: array[2] of Record "LT CopyArray Type Row";
    begin
        Seed();
        A[1].Get(1);
        A[1].CalcFields(Data);
        A[2].Get(2);
        CopyArray(A, A, 1);
        Check(StrSubstNo('%1,%2,%3|%4,%5', A[1].Id, A[1].Data.HasValue(), ReadBlob(A[1]), A[2].Id, A[2].Data.HasValue()), '1,Yes,stored|2,No');
    end;

    [Test]
    procedure RECORD_BLOB_UNSAVED_P1()
    var
        A: array[2] of Record "LT CopyArray Type Row";
        OutS: OutStream;
    begin
        A[1].Id := 7;
        A[1].Data.CreateOutStream(OutS);
        OutS.WriteText('unsaved');
        CopyArray(A, A, 1);
        Check(StrSubstNo('%1,%2,%3', A[1].Id, A[1].Data.HasValue(), ReadBlob(A[1])), '7,Yes,unsaved');
    end;
}
