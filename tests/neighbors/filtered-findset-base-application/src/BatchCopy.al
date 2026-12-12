// BC Documentation: https://learn.microsoft.com/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-findset-boolean-method
// Scope: in-scope
// BC versions: 27, 28, 29
// Facts: The direct Base Application dependency loads the stock callback subscribers for these five copies.
// local object: The four-field clustered key lets the scan select a source group while the copied row keeps its slot.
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

// local object: one unrelated table supplies the write outside the scanned table.
table 59484 "REC Batch Copy Other"
{
    DataClassification = SystemMetadata;

    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

// local object: This observer enables and counts the Insert and Modify callbacks on the fixture table.
codeunit 59481 "REC Batch Copy Hook Observer"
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
        if TableId <> Database::"REC Batch Copy Row" then
            exit;
        OnDatabaseInsert := true;
        OnDatabaseModify := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure ObserveInsert(RecRef: RecordRef)
    begin
        if RecRef.Number = Database::"REC Batch Copy Row" then
            Inserts += 1;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseModify', '', false, false)]
    local procedure ObserveModify(RecRef: RecordRef)
    begin
        if RecRef.Number = Database::"REC Batch Copy Row" then
            Modifies += 1;
    end;
}

// local object: This test codeunit owns the committed seed and the separate write histories.
codeunit 59482 "REC Filtered Batch Copy Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure BaseFilteredFindSetCopiesRowsWrittenInThisTransaction()
    // CLAIM: With Base Application loaded, all five assigned copies save and invoke both hooks.
    begin
        Initialize();
        RequireBaseApplication();
        CheckCopiesRowsWrittenInThisTransaction();
    end;

    [Test]
    procedure BaseFilteredFindSetCopiesAnotherTargetBatchAfterFirstSave()
    // CLAIM: With Base Application loaded, all five assigned copies save and invoke both hooks.
    begin
        Initialize();
        RequireBaseApplication();
        CheckCopiesAnotherTargetBatchAfterFirstSave();
    end;

    [Test]
    procedure BaseFilteredFindSetCopiesWithinSameHeaderKindAfterThirdBatch()
    // CLAIM: With Base Application loaded, all five assigned copies save and invoke both hooks.
    begin
        Initialize();
        RequireBaseApplication();
        CheckCopiesWithinSameHeaderKindAfterThirdBatch();
    end;

    [Test]
    procedure BaseFilteredFindSetCopiesTwoHeaderPairsInOneTransaction()
    // CLAIM: With Base Application loaded, all five assigned copies save and invoke both hooks.
    begin
        Initialize();
        RequireBaseApplication();
        CheckCopiesTwoHeaderPairsInOneTransaction();
    end;

    [Test]
    procedure BaseFilteredFindSetCopiesAfterTwoCompletedHeaderPairs()
    // CLAIM: With Base Application loaded, all five assigned copies save and invoke both hooks.
    begin
        Initialize();
        RequireBaseApplication();
        CheckCopiesAfterTwoCompletedHeaderPairs();
    end;

    local procedure RequireBaseApplication()
    var
        Info: ModuleInfo;
    begin
        NavApp.GetModuleInfo('437dbf0e-84ff-417a-965d-ed2bb9650972', Info);
        if Info.Name <> 'Base Application' then
            Error('This fixture requires Base Application.');
    end;

    local procedure CheckCopiesRowsWrittenInThisTransaction()
    var
        Observer: Codeunit "REC Batch Copy Hook Observer";
    begin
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

    local procedure CheckCopiesAnotherTargetBatchAfterFirstSave()
    var
        Observer: Codeunit "REC Batch Copy Hook Observer";
    begin
        // [GIVEN] Five source rows and a first batch already copied in the open transaction.
        WriteSourceRows(true);
        WriteTargetRows(true);
        CopyRows();
        WriteBatch(3, 7, 'SECOND', 300);
        Observer.Reset();

        // [WHEN] A fresh forward scan copies the same source group to a second existing batch.
        CopyBetween(1, 4, 'SOURCE', 3, 7, 'SECOND');

        // [THEN] Both groups have the source quantities and the second copy invoked both hooks.
        AssertCopied();
        AssertBatch(3, 7, 'SECOND');
        Observer.AssertCounts(5, 5);
    end;

    local procedure CheckCopiesWithinSameHeaderKindAfterThirdBatch()
    var
        Observer: Codeunit "REC Batch Copy Hook Observer";
    begin
        // [GIVEN] Another batch was created before two batches whose first two key fields match.
        WriteBatch(4, 0, 'OTHER', 400);
        WriteBatch(1, 4, 'SOURCE', 100);
        WriteBatch(1, 4, 'DEST', 200);
        Observer.Reset();

        // [WHEN] The scan copies each row to the existing batch under the other header.
        CopyBetween(1, 4, 'SOURCE', 1, 4, 'DEST');

        // [THEN] The destination holds the source quantities and both hooks ran for every row.
        AssertBatch(1, 4, 'DEST');
        Observer.AssertCounts(5, 5);
    end;

    local procedure CheckCopiesTwoHeaderPairsInOneTransaction()
    var
        Observer: Codeunit "REC Batch Copy Hook Observer";
    begin
        // [GIVEN] A first source and target were created and copied in this transaction.
        WriteBatch(4, 0, 'OTHER', 400);
        WriteBatch(1, 4, 'SOURCE', 100);
        WriteBatch(1, 4, 'DEST', 200);
        CopyBetween(1, 4, 'SOURCE', 1, 4, 'DEST');

        // [WHEN] A separate set of three header groups is created and its source is copied.
        WriteBatch(5, 0, 'UNRELATED', 500);
        WriteBatch(2, 8, 'ANOTHER', 300);
        WriteBatch(2, 8, 'FINAL', 600);
        Observer.Reset();
        CopyBetween(2, 8, 'ANOTHER', 2, 8, 'FINAL');

        // [THEN] Each new target has the source quantity and each duplicate fired both hooks.
        AssertBatch(1, 4, 'DEST');
        AssertPair(2, 8, 'ANOTHER', 2, 8, 'FINAL', 300);
        Observer.AssertCounts(5, 5);
    end;

    local procedure CheckCopiesAfterTwoCompletedHeaderPairs()
    var
        Observer: Codeunit "REC Batch Copy Hook Observer";
    begin
        // [GIVEN] Two distinct header pairs were copied in the open transaction.
        WriteBatch(4, 0, 'OTHER', 400);
        WriteBatch(1, 4, 'SOURCE', 100);
        WriteBatch(1, 4, 'DEST', 200);
        CopyBetween(1, 4, 'SOURCE', 1, 4, 'DEST');
        WriteBatch(5, 0, 'UNRELATED', 500);
        WriteBatch(2, 8, 'ANOTHER', 300);
        WriteBatch(2, 8, 'FINAL', 600);
        CopyBetween(2, 8, 'ANOTHER', 2, 8, 'FINAL');

        // [WHEN] A third pair is seeded directly and then copied in the same transaction.
        WriteBatch(3, 10, 'THIRD', 700);
        WriteBatch(3, 10, 'THIRD DEST', 800);
        Observer.Reset();
        CopyBetween(3, 10, 'THIRD', 3, 10, 'THIRD DEST');

        // [THEN] Each pair kept its source, and the third duplicate copy saved all five targets.
        AssertBatch(1, 4, 'DEST');
        AssertPair(2, 8, 'ANOTHER', 2, 8, 'FINAL', 300);
        AssertPair(3, 10, 'THIRD', 3, 10, 'THIRD DEST', 700);
        Observer.AssertCounts(5, 5);
    end;

    local procedure Initialize()
    var
        Other: Record "REC Batch Copy Other";
        Row: Record "REC Batch Copy Row";
    begin
        Row.DeleteAll();
        Other.DeleteAll();
        Commit();
    end;

    local procedure SeedSources()
    var
        SlotNo: Integer;
    begin
        for SlotNo := 1 to 5 do
            InsertRow(1, 4, 'SOURCE', SlotNo, 100 + SlotNo);
    end;

    local procedure SeedTargets()
    var
        SlotNo: Integer;
    begin
        for SlotNo := 1 to 5 do
            InsertRow(2, 7, 'TARGET', SlotNo, 200 + SlotNo);
    end;

    local procedure WriteSourceRows(RunTrigger: Boolean)
    begin
        WriteSources(5, RunTrigger);
    end;

    local procedure WriteSources(LastSlot: Integer; RunTrigger: Boolean)
    var
        Row: Record "REC Batch Copy Row";
        SlotNo: Integer;
    begin
        for SlotNo := 1 to LastSlot do begin
            InsertRow(1, 4, 'SOURCE', SlotNo, 0);
            Row.Get(1, 4, 'SOURCE', Format(SlotNo));
            Row.Qty := 50 + SlotNo;
            Row.Modify(RunTrigger);
        end;
        for SlotNo := 1 to LastSlot do begin
            Row.Get(1, 4, 'SOURCE', Format(SlotNo));
            Row.Qty := 100 + SlotNo;
            Row.Modify(RunTrigger);
        end;
    end;

    local procedure WriteTargetRows(RunTrigger: Boolean)
    begin
        WriteTargets(1, RunTrigger);
    end;

    local procedure WriteTargets(FirstSlot: Integer; RunTrigger: Boolean)
    var
        Row: Record "REC Batch Copy Row";
        SlotNo: Integer;
    begin
        for SlotNo := FirstSlot to FirstSlot + 4 do begin
            InsertRow(2, 7, 'TARGET', SlotNo, 0);
            Row.Get(2, 7, 'TARGET', Format(SlotNo));
            Row.Qty := 200 + SlotNo;
            Row.Modify(RunTrigger);
        end;
    end;

    local procedure SeedWrites()
    var
        Row: Record "REC Batch Copy Row";
        SlotNo: Integer;
    begin
        for SlotNo := 1 to 5 do
            InsertAndModify(Row, SlotNo);
        for SlotNo := 1 to 5 do begin
            Row.Get(3, 0, 'OTHER', Format(SlotNo));
            Row.Qty := SlotNo + 40;
            Row.Modify(false);
        end;
        for SlotNo := 6 to 10 do
            InsertAndModify(Row, SlotNo);
    end;

    local procedure InsertAndModify(var Row: Record "REC Batch Copy Row"; SlotNo: Integer)
    begin
        InsertRow(3, 0, 'OTHER', SlotNo, SlotNo);
        Row.Get(3, 0, 'OTHER', Format(SlotNo));
        Row.Qty := SlotNo + 30;
        Row.Modify(false);
    end;

    local procedure InsertRow(Kind: Integer; Scope: Integer; Bucket: Code[20]; SlotNo: Integer; Qty: Integer)
    var
        Row: Record "REC Batch Copy Row";
    begin
        Row.Kind := Kind;
        Row.Scope := Scope;
        Row.Bucket := Bucket;
        Row.Slot := CopyStr(Format(SlotNo), 1, MaxStrLen(Row.Slot));
        Row.Qty := Qty;
        Row.Insert(false);
    end;

    local procedure WriteBatch(Kind: Integer; Scope: Integer; Bucket: Code[20]; QtyBase: Integer)
    var
        Row: Record "REC Batch Copy Row";
        SlotNo: Integer;
    begin
        for SlotNo := 1 to 5 do begin
            InsertRow(Kind, Scope, Bucket, SlotNo, 0);
            Row.Get(Kind, Scope, Bucket, Format(SlotNo));
            Row.Qty := QtyBase + SlotNo;
            Row.Modify(true);
        end;
    end;

    local procedure CopyRows()
    begin
        CopyBetween(1, 4, 'SOURCE', 2, 7, 'TARGET');
    end;

    local procedure CopyBetween(SourceKind: Integer; SourceScope: Integer; SourceBucket: Code[20]; TargetKind: Integer; TargetScope: Integer; TargetBucket: Code[20])
    var
        Source: Record "REC Batch Copy Row";
        Target: Record "REC Batch Copy Row";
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
        Source: Record "REC Batch Copy Row";
        Target: Record "REC Batch Copy Row";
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
