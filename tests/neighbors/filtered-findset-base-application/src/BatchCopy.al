// BC Documentation: https://learn.microsoft.com/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-findset-boolean-method
// Scope: Cloud-compatible
// BC versions: 27.5+
// local object: the four-field key and two database callbacks define the copy shape.
// The only application dependency is Base Application, whose global callbacks read the inactive integration setup.
table 59480 "Batch Copy Row"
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

codeunit 59481 "Batch Copy Hook Observer"
{
    SingleInstance = true;

    var
        Inserts: Integer;
        Modifies: Integer;

    internal procedure Reset()
    begin
        Inserts := 0;
        Modifies := 0;
    end;

    internal procedure AssertCounts(ExpectedInserts: Integer; ExpectedModifies: Integer)
    begin
        if Inserts <> ExpectedInserts then
            Error('Expected %1 insert callbacks, observed %2.', ExpectedInserts, Inserts);
        if Modifies <> ExpectedModifies then
            Error('Expected %1 modify callbacks, observed %2.', ExpectedModifies, Modifies);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Enable(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId <> Database::"Batch Copy Row" then
            exit;
        OnDatabaseInsert := true;
        OnDatabaseModify := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure ObserveInsert(RecRef: RecordRef)
    begin
        if RecRef.Number = Database::"Batch Copy Row" then
            Inserts += 1;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseModify', '', false, false)]
    local procedure ObserveModify(RecRef: RecordRef)
    begin
        if RecRef.Number = Database::"Batch Copy Row" then
            Modifies += 1;
    end;
}

codeunit 59482 "REC Filtered Batch Copy Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FilteredFindSetCopiesRowsWrittenInThisTransaction()
    var
        Observer: Codeunit "Batch Copy Hook Observer";
    begin
        Initialize();
        // [GIVEN] Five source rows and five target rows were created and modified in this transaction.
        WriteSourceRows(true);
        WriteTargetRows(true);
        Observer.Reset();

        // [WHEN] A filtered FindSet assigns each row to an existing target with the same final key field.
        CopyRows();

        // [THEN] Every target gets its source quantity and each duplicate fires both callbacks.
        AssertCopied();
        Observer.AssertCounts(5, 5);
    end;

    local procedure Initialize()
    var
        Row: Record "Batch Copy Row";
    begin
        Row.DeleteAll();
        Commit();
    end;

    local procedure WriteSourceRows(RunTrigger: Boolean)
    var
        Row: Record "Batch Copy Row";
        SlotNo: Integer;
    begin
        for SlotNo := 1 to 5 do begin
            InsertRow(1, 4, 'SOURCE', SlotNo, 0);
            Row.Get(1, 4, 'SOURCE', Format(SlotNo));
            Row.Qty := 50 + SlotNo;
            Row.Modify(RunTrigger);
        end;
        for SlotNo := 1 to 5 do begin
            Row.Get(1, 4, 'SOURCE', Format(SlotNo));
            Row.Qty := 100 + SlotNo;
            Row.Modify(RunTrigger);
        end;
    end;

    local procedure WriteTargetRows(RunTrigger: Boolean)
    var
        Row: Record "Batch Copy Row";
        SlotNo: Integer;
    begin
        for SlotNo := 1 to 5 do begin
            InsertRow(2, 7, 'TARGET', SlotNo, 0);
            Row.Get(2, 7, 'TARGET', Format(SlotNo));
            Row.Qty := 200 + SlotNo;
            Row.Modify(RunTrigger);
        end;
    end;

    local procedure InsertRow(Kind: Integer; Scope: Integer; Bucket: Code[20]; SlotNo: Integer; Qty: Integer)
    var
        Row: Record "Batch Copy Row";
    begin
        Row.Kind := Kind;
        Row.Scope := Scope;
        Row.Bucket := Bucket;
        Row.Slot := CopyStr(Format(SlotNo), 1, MaxStrLen(Row.Slot));
        Row.Qty := Qty;
        Row.Insert(false);
    end;

    local procedure CopyRows()
    begin
        CopyBetween(1, 4, 'SOURCE', 2, 7, 'TARGET');
    end;

    local procedure CopyBetween(SourceKind: Integer; SourceScope: Integer; SourceBucket: Code[20]; TargetKind: Integer; TargetScope: Integer; TargetBucket: Code[20])
    var
        Source: Record "Batch Copy Row";
        Target: Record "Batch Copy Row";
    begin
        Source.SetRange(Kind, SourceKind);
        Source.SetRange(Scope, SourceScope);
        Source.SetRange(Bucket, SourceBucket);
        if Source.FindSet() then
            repeat
                Target := Source;
                Target.Kind := TargetKind;
                Target.Scope := TargetScope;
                Target.Bucket := TargetBucket;
                if not Target.Insert(false) then
                    Target.Modify(false)
                else
                    Error('Expected each target to already exist.');
            until Source.Next() = 0;
    end;

    local procedure AssertCopied()
    begin
        AssertBatch(2, 7, 'TARGET');
    end;

    local procedure AssertBatch(Kind: Integer; Scope: Integer; Bucket: Code[20])
    begin
        AssertPair(1, 4, 'SOURCE', Kind, Scope, Bucket, 100);
    end;

    local procedure AssertPair(SourceKind: Integer; SourceScope: Integer; SourceBucket: Code[20]; TargetKind: Integer; TargetScope: Integer; TargetBucket: Code[20]; QtyBase: Integer)
    var
        Source: Record "Batch Copy Row";
        Target: Record "Batch Copy Row";
        SlotNo: Integer;
    begin
        for SlotNo := 1 to 5 do begin
            Source.Get(SourceKind, SourceScope, SourceBucket, Format(SlotNo));
            Target.Get(TargetKind, TargetScope, TargetBucket, Format(SlotNo));
            Source.TestField(Qty, QtyBase + SlotNo);
            Target.TestField(Qty, QtyBase + SlotNo);
        end;
    end;

}
