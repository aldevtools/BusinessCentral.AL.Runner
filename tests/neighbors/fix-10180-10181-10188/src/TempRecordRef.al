// Neighbors of record_into_recordref.rs (corpus PR 1889, RecordToRecordRefTemp.al). One fact flipped per test: the record kind,
// the conversion site (assignment, by-value parameter, Variant), the source state.
table 71883 "NSR Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 71884 "NSR Buffer"
{
    TableType = Temporary;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 71885 "NSR Temp RecordRef"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    local procedure CountOf(RR: RecordRef): Integer
    begin
        exit(RR.Count());
    end;

    local procedure InsertThrough(RR: RecordRef; Id: Integer)
    begin
        RR.Init();
        RR.Field(1).Value := Id;
        RR.Insert();
    end;

    [Test]
    procedure Normal_Assign_Unchanged()
    var
        Rec: Record "NSR Row";
        RR: RecordRef;
    begin
        Rec.DeleteAll();
        Rec.Id := 1;
        Rec.Insert();
        RR := Rec;
        Check(Format(RR.IsTemporary()) + Format(RR.Count()), 'No1');
    end;

    [Test]
    procedure TempVar_InVariant_ToRecordRef()
    var
        Rec: Record "NSR Row" temporary;
        RR: RecordRef;
        V: Variant;
    begin
        V := Rec;
        asserterror RR := V;
        Check(GetLastErrorCode(), 'TypeConversion');
    end;

    [Test]
    procedure TempVar_GetTable_Unchanged()
    var
        Rec: Record "NSR Row" temporary;
        RR: RecordRef;
    begin
        Rec.Id := 1;
        Rec.Insert();
        RR.GetTable(Rec);
        Check(Format(RR.Count()), '1');
    end;
    [Test]
    procedure TempVar_Assign_SharesTable()
    var
        Rec: Record "NSR Row" temporary;
        RR: RecordRef;
    begin
        Rec.Id := 1;
        Rec.Insert();
        RR := Rec;
        InsertThrough(RR, 2);
        Check(Format(RR.IsTemporary()) + Format(Rec.Count()), 'Yes2');
    end;

    [Test]
    procedure TempTable_Param_Count()
    var
        Rec: Record "NSR Buffer";
    begin
        Rec.Id := 1;
        Rec.Insert();
        Check(Format(CountOf(Rec)), '1');
    end;

    [Test]
    procedure TempVar_Param_InsertSeenByRecord()
    var
        Rec: Record "NSR Row" temporary;
    begin
        InsertThrough(Rec, 5);
        Check(Format(Rec.Count()), '1');
    end;

}

codeunit 71886 "NSR Rollback"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    local procedure Seed(var Rec: Record "NSR Row")
    begin
        Rec.DeleteAll();
        Rec.Id := 1;
        Rec.Insert();
    end;

    [Test]
    procedure Normal_AsserterrorError_RollsBack()
    var
        Rec: Record "NSR Row";
    begin
        Seed(Rec);
        asserterror Error('x');
        Check(Format(Rec.Count()), '0');
    end;

    [Test]
    procedure Normal_AsserterrorVariantConversion_RollsBack()
    var
        Rec: Record "NSR Row";
        RR: RecordRef;
        V: Variant;
    begin
        Seed(Rec);
        V := Rec;
        asserterror RR := V;
        Check(Format(Rec.Count()), '0');
    end;
}
