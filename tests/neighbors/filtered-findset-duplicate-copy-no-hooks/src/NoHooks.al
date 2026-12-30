table 59480 "REC Batch Copy Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Kind; Integer) { }
        field(2; Scope; Integer) { }
        field(3; Bucket; Code[20]) { }
        field(4; Slot; Code[10]) { }
        field(5; Qty; Integer) { }
    }

    keys
    {
        key(PK; Kind, Scope, Bucket, Slot) { Clustered = true; }
    }
}

codeunit 59482 "Filtered Copy Without Hooks"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FilteredFindSet_Copy_SavesAfter25Writes()
    var
        Source: Record "REC Batch Copy Row";
        Target: Record "REC Batch Copy Row";
    begin
        Prepare(Source);
        Target.Copy(Source);
        SaveTarget(Target);
        Target.Get(2, 7, 'TARGET', '1');
        Target.TestField(Qty, 101);
    end;

    [Test]
    procedure FilteredFindSet_ByValue_SavesAfter25Writes()
    var
        Source: Record "REC Batch Copy Row";
        Target: Record "REC Batch Copy Row";
    begin
        Prepare(Source);
        SaveByValue(Source);
        Target.Get(2, 7, 'TARGET', '1');
        Target.TestField(Qty, 101);
    end;

    [Test]
    procedure FilteredFindSet_GetTable_SavesAfter25Writes()
    var
        Source: Record "REC Batch Copy Row";
        Target: Record "REC Batch Copy Row";
        Ref: RecordRef;
    begin
        Prepare(Source);
        Ref.GetTable(Source);
        Ref.Field(1).Value := 2;
        Ref.Field(2).Value := 7;
        Ref.Field(3).Value := 'TARGET';
        if Ref.Insert(false) then
            Error('Expected a duplicate key.');
        Ref.Modify(false);
        Target.Get(2, 7, 'TARGET', '1');
        Target.TestField(Qty, 101);
    end;

    [Test]
    procedure FilteredFindSet_SetTable_SavesAfter25Writes()
    var
        Source: Record "REC Batch Copy Row";
        Target: Record "REC Batch Copy Row";
        Ref: RecordRef;
    begin
        Prepare(Source);
        Ref.GetTable(Source);
        Ref.SetTable(Target);
        SaveTarget(Target);
        Target.Get(2, 7, 'TARGET', '1');
        Target.TestField(Qty, 101);
    end;

    local procedure Prepare(var Source: Record "REC Batch Copy Row")
    var
        SlotNo: Integer;
    begin
        Source.DeleteAll();
        Commit();
        // 23 unrelated inserts and the two rows used by the copy.
        for SlotNo := 1 to 23 do
            AddRow(3, 0, 'OTHER', Format(SlotNo), SlotNo);
        AddRow(1, 4, 'SOURCE', '1', 101);
        AddRow(2, 7, 'TARGET', '1', 201);
        Source.SetRange(Kind, 1);
        Source.SetRange(Scope, 4);
        Source.SetRange(Bucket, 'SOURCE');
        if Source.Count() <> 1 then Error('Expected one source.');
        Source.FindSet();
        Source.TestField(Qty, 101);
    end;

    local procedure AddRow(Kind: Integer; Scope: Integer; Bucket: Code[20]; Slot: Code[10]; Quantity: Integer)
    var
        Row: Record "REC Batch Copy Row";
    begin
        Row.Kind := Kind;
        Row.Scope := Scope;
        Row.Bucket := Bucket;
        Row.Slot := Slot;
        Row.Qty := Quantity;
        Row.Insert(false);
    end;

    local procedure SaveByValue(Target: Record "REC Batch Copy Row")
    begin
        SaveTarget(Target);
    end;

    local procedure SaveTarget(var Target: Record "REC Batch Copy Row")
    begin
        Target.Kind := 2;
        Target.Scope := 7;
        Target.Bucket := 'TARGET';
        if Target.Insert(false) then
            Error('Expected a duplicate key.');
        Target.Modify(false);
    end;
}
