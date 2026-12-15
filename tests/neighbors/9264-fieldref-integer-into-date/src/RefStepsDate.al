// The steps through a RecordRef before FieldRef.Value := X or FieldRef.Value(X) with X an Integer on a Date field of the primary key
// (al-runner issue 9264). Measured_: the cells of corpus PR 2276 (at 71073498), FvcIntegerIntoPkDateKeyRouteWrites.al:4026-6309, on
// the Date field alone in the primary key of a table with no other key: main refuses them from BC 28, head serves them. Refused_: a
// step or a layout no cell has, refused on main and head.
table 50413 "FND InitValue Row"
{
    fields
    {
        field(1; Id; Integer) { InitValue = 9; }
        field(2; D2; Date) { }
        field(3; N; Integer) { }
    }
    keys
    {
        key(PK; D2) { Clustered = true; }
    }
}

codeunit 50388 "FND Ref Steps"
{
    Subtype = Test;

    var
        Lib: Codeunit "FND Lib";

    [TryFunction]
    local procedure TryAssign(var FR: FieldRef; X: Integer)
    begin
        FR.Value := X;
    end;

    // The Integer X by := X in a used TryFunction.
    local procedure Write(var FR: FieldRef; X: Integer; After: Text)
    var
        Ok: Boolean;
    begin
        ClearLastError();
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText(Format(X)), FR, After);
    end;

    local procedure InsertRows()
    var
        Row: Record "FND Stored Row";
    begin
        Row.DeleteAll();
        InsertRow(1, 20260115D, 20);
        InsertRow(2, 20260216D, 30);
        InsertRow(3, 20260317D, 10);
    end;

    local procedure InsertRow(Id: Integer; D2: Date; N: Integer)
    var
        Row: Record "FND Stored Row";
    begin
        Row.Id := Id;
        Row.D2 := D2;
        Row.N := N;
        Row.Insert();
    end;

    [Test]
    procedure Measured_FieldIndex_Opened()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Date Key Row");
        FR := RR.FieldIndex(1);
        Write(FR, 1, '');
    end;

    [Test]
    procedure Measured_FieldIndex_FindFirst()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertRows();
        RR.Open(Database::"FND Stored Row");
        RR.Field(1).SetRange(2);
        RR.FindFirst();
        FR := RR.FieldIndex(2);
        Write(FR, 1, '2026-02-16');
    end;

    [Test]
    procedure Measured_SecondWrite_FindFirst()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertRows();
        RR.Open(Database::"FND Stored Row");
        RR.Field(1).SetRange(2);
        RR.FindFirst();
        FR := RR.Field(2);
        Write(FR, 1, '2026-02-16');
        Write(FR, 31, '2026-02-16');
    end;

    [Test]
    procedure Measured_EarlyFieldRef_FindFirst()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertRows();
        RR.Open(Database::"FND Stored Row");
        FR := RR.Field(2);
        RR.Field(1).SetRange(2);
        RR.FindFirst();
        Write(FR, 1, '2026-02-16');
    end;

    [Test]
    procedure Measured_EarlyFieldRef_FindSetNext()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertRows();
        RR.Open(Database::"FND Stored Row");
        FR := RR.Field(2);
        RR.FindSet();
        RR.Next();
        Write(FR, 1, '2026-02-16');
    end;

    [Test]
    procedure Refused_NextZero()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertRows();
        RR.Open(Database::"FND Stored Row");
        RR.FindSet();
        RR.Next(0);
        FR := RR.Field(2);
        Write(FR, 1, '2026-01-15');
    end;

    [Test]
    procedure Refused_NextTwo()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertRows();
        RR.Open(Database::"FND Stored Row");
        RR.FindSet();
        RR.Next(2);
        FR := RR.Field(2);
        Write(FR, 1, '2026-03-17');
    end;

    [Test]
    procedure Refused_NextAtTheEnd()
    var
        Row: Record "FND Stored Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        Row.DeleteAll();
        InsertRow(1, 20260115D, 20);
        RR.Open(Database::"FND Stored Row");
        RR.FindSet();
        if RR.Next() <> 0 then
            Error('Next found a second row');
        FR := RR.Field(2);
        Write(FR, 1, '2026-01-15');
    end;

    [Test]
    procedure Refused_FindSetForUpdate()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertRows();
        RR.Open(Database::"FND Stored Row");
        RR.FindSet(true);
        RR.Next();
        FR := RR.Field(2);
        Write(FR, 1, '2026-02-16');
    end;

    [Test]
    procedure Refused_DateWrittenAfterGetTable()
    var
        Row: Record "FND Stored Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertRows();
        Row.Get(20260216D);
        RR.GetTable(Row);
        RR.Field(2).Value := 20260301D;
        FR := RR.Field(2);
        Write(FR, 1, '2026-03-01');
    end;

    [Test]
    procedure Refused_FieldWrittenAfterGetTable()
    var
        Row: Record "FND Stored Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertRows();
        Row.Get(20260216D);
        RR.GetTable(Row);
        RR.Field(3).Value := 7;
        FR := RR.Field(2);
        Write(FR, 1, '2026-02-16');
    end;

    [Test]
    procedure Refused_InitValue()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND InitValue Row");
        RR.Init();
        FR := RR.Field(2);
        Write(FR, 1, '');
    end;

    [Test]
    procedure Refused_InitValueAndIdWritten()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND InitValue Row");
        RR.Init();
        RR.Field(1).Value := 9;
        FR := RR.Field(2);
        Write(FR, 1, '');
    end;

    [Test]
    procedure Refused_OtherIntegerWritten()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND Stored Row");
        RR.Init();
        RR.Field(3).Value := 9;
        FR := RR.Field(2);
        Write(FR, 1, '');
    end;

    [Test]
    procedure Refused_FieldIndex_ThirdOfFour()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"FND PK4 Third Row");
        FR := RR.FieldIndex(2);
        Write(FR, 1, '');
    end;

    [Test]
    procedure Refused_FieldIndex_KeyCurrent()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertStateRow();
        RR.Open(Database::"FND State Row");
        RR.CurrentKeyIndex(2);
        RR.Field(1).SetRange(2);
        RR.FindFirst();
        FR := RR.FieldIndex(2);
        Write(FR, 1, '2026-02-16');
    end;

    [Test]
    procedure Refused_EarlyFieldRef_KeyCurrent()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        InsertStateRow();
        RR.Open(Database::"FND State Row");
        RR.CurrentKeyIndex(2);
        FR := RR.Field(2);
        RR.Field(1).SetRange(2);
        RR.FindFirst();
        Write(FR, 1, '2026-02-16');
    end;

    [Test]
    procedure Refused_EarlyKeyRef_FindFirst()
    var
        RR: RecordRef;
        KR: KeyRef;
        FR: FieldRef;
    begin
        InsertRows();
        RR.Open(Database::"FND Stored Row");
        KR := RR.KeyIndex(1);
        RR.Field(1).SetRange(2);
        RR.FindFirst();
        FR := KR.FieldIndex(1);
        Write(FR, 1, '2026-02-16');
    end;

    local procedure InsertStateRow()
    var
        Row: Record "FND State Row";
    begin
        Row.DeleteAll();
        Row.Id := 2;
        Row.D2 := 20260216D;
        Row.N := 20;
        Row.Insert();
    end;
}
