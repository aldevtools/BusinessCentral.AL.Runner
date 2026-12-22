// BC Documentation: https://learn.microsoft.com/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-findset-boolean-method
// Scope: in-scope
// BC versions: 27, 28, 29
// Facts: On BC 27.5, 28.5 and 29.0 the five measured copies save after related writes to the same table in the open transaction.
// A commit with no later write, or writes only to other rows of the same table, leaves Modify raising DB:RecordChanged.
// Test isolation removes the committed fixture rows.
// Not measured: Other callback bodies, a used Modify result, RecordRef writes, and other transaction histories.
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
    procedure FilteredFindSetCopiesRowsWrittenInThisTransaction()
    // CLAIM: All five assigned copies save and invoke both hooks for each target.
    begin
        Initialize();
        CheckCopiesRowsWrittenInThisTransaction();
    end;

    [Test]
    procedure FilteredFindSetCopiesAnotherTargetBatchAfterFirstSave()
    // CLAIM: All five assigned copies save and invoke both hooks for each target.
    begin
        Initialize();
        CheckCopiesAnotherTargetBatchAfterFirstSave();
    end;

    [Test]
    procedure FilteredFindSetCopiesWithinSameHeaderKindAfterThirdBatch()
    // CLAIM: All five assigned copies save and invoke both hooks for each target.
    begin
        Initialize();
        CheckCopiesWithinSameHeaderKindAfterThirdBatch();
    end;

    [Test]
    procedure FilteredFindSetCopiesTwoHeaderPairsInOneTransaction()
    // CLAIM: All five assigned copies save and invoke both hooks for each target.
    begin
        Initialize();
        CheckCopiesTwoHeaderPairsInOneTransaction();
    end;

    [Test]
    procedure FilteredFindSetCopiesAfterTwoCompletedHeaderPairs()
    // CLAIM: All five assigned copies save and invoke both hooks for each target.
    begin
        Initialize();
        CheckCopiesAfterTwoCompletedHeaderPairs();
    end;

    [Test]
    procedure FilteredFindSetAfterWritesToOtherRowsRaises()
    var
        Target: Record "REC Batch Copy Row";
    begin
        Initialize();
        // [GIVEN] Only rows outside the committed source and target prefixes were written.
        SeedSources();
        SeedTargets();
        Commit();
        SeedWrites();

        // [WHEN] The filtered scan tries to update a duplicate.
        asserterror CopyRows();

        // [THEN] The stale-buffer error leaves the target unchanged.
        AssertRecordChanged();
        Target.Get(2, 7, 'TARGET', '1');
        Target.TestField(Qty, 201);
    end;

    [Test]
    procedure FilteredFindSetAfterCommitWithoutLaterWriteRaises()
    var
        Target: Record "REC Batch Copy Row";
    begin
        Initialize();
        // [GIVEN] The pairs are committed with no subsequent write to their table.
        SeedSources();
        SeedTargets();
        Commit();

        // [WHEN] A duplicate target is modified using the assigned source version.
        asserterror CopyRows();

        // [THEN] BC preserves the target and reports a stale buffer.
        AssertRecordChanged();
        Target.Get(2, 7, 'TARGET', '1');
        Target.TestField(Qty, 201);
    end;

    [Test]
    procedure FilteredFindSetOtherSeededSlotsSaves()
    // CLAIM: Only slots six to ten were written under the target prefix after committing the original targets. The duplicate save stores the source quantity.
    var
        Source: Record "REC Batch Copy Row";
    begin
        Initialize();
        SeedTargets();
        Commit();
        WriteSourceRows(true);
        WriteTargets(6, true);
        SelectFirstSource(Source);
        SaveSlot(Source, '1', 101);
    end;

    [Test]
    procedure FilteredFindSetRestartAfterTwoSavesSaves()
    // CLAIM: A new scan starts at the first source after saving the first two targets. The duplicate save stores the source quantity.
    var
        Source: Record "REC Batch Copy Row";
    begin
        Initialize();
        WriteSourceRows(true);
        WriteTargetRows(true);
        SelectFirstSource(Source);
        SaveSlot(Source, '1', 101);
        if Source.Next() <> 1 then
            Error('Expected the second source.');
        Source.TestField(Slot, '2');
        SaveSlot(Source, '2', 102);
        Source.FindSet();
        Source.TestField(Slot, '1');
        SaveSlot(Source, '1', 101);
    end;

    [Test]
    procedure FilteredFindSetRepeatedFirstTargetSaves()
    // CLAIM: The first target is copied twice without advancing the scan. The duplicate save stores the source quantity.
    var
        Source: Record "REC Batch Copy Row";
    begin
        Initialize();
        WriteSourceRows(true);
        WriteTargetRows(true);
        SelectFirstSource(Source);
        SaveSlot(Source, '1', 101);
        SaveSlot(Source, '1', 101);
    end;

    [Test]
    procedure FilteredFindSetOtherTableInsertSaves()
    // CLAIM: Another table receives an insert before the scan. The duplicate save stores the source quantity.
    var
        Source: Record "REC Batch Copy Row";
        Other: Record "REC Batch Copy Other";
    begin
        Initialize();
        WriteSourceRows(true);
        WriteTargetRows(true);
        Other.Id := 1;
        Other.Insert(false);
        SelectFirstSource(Source);
        SaveSlot(Source, '1', 101);
    end;

    [Test]
    procedure FilteredFindSetPartialSourceSaves()
    // CLAIM: The source explicitly loads only the quantity besides the key. The duplicate save stores the source quantity.
    var
        Source: Record "REC Batch Copy Row";
    begin
        Initialize();
        WriteSourceRows(true);
        WriteTargetRows(true);
        Source.SetLoadFields(Source.Qty);
        SelectFirstSource(Source);
        SaveSlot(Source, '1', 101);
    end;

    [Test]
    procedure FilteredFindSetReadCommittedSaves()
    // CLAIM: The source reads at ReadCommitted isolation. The duplicate save stores the source quantity.
    var
        Source: Record "REC Batch Copy Row";
    begin
        Initialize();
        WriteSourceRows(true);
        WriteTargetRows(true);
        Source.ReadIsolation := IsolationLevel::ReadCommitted;
        SelectFirstSource(Source);
        SaveSlot(Source, '1', 101);
    end;

    [Test]
    procedure FilteredFindSetFourSourcesSaves()
    // CLAIM: The source group has four rows. The duplicate save stores the source quantity.
    var
        Source: Record "REC Batch Copy Row";
    begin
        Initialize();
        WriteSources(4, true);
        WriteTargetRows(true);
        SelectFirstSource(Source);
        SaveSlot(Source, '1', 101);
    end;

    [Test]
    procedure FilteredFindSetSixSourcesSaves()
    // CLAIM: The source group has six rows. The duplicate save stores the source quantity.
    var
        Source: Record "REC Batch Copy Row";
    begin
        Initialize();
        WriteSources(6, true);
        WriteTargetRows(true);
        SelectFirstSource(Source);
        SaveSlot(Source, '1', 101);
    end;

    [Test]
    procedure FilteredFindSetChangedSlotSaves()
    // CLAIM: The first source is copied to the second target slot. The duplicate save stores the source quantity.
    var
        Source: Record "REC Batch Copy Row";
    begin
        Initialize();
        WriteSourceRows(true);
        WriteTargetRows(true);
        SelectFirstSource(Source);
        SaveSlot(Source, '2', 101);
    end;

    [Test]
    procedure FilteredFindSetFourthFilterSaves()
    // CLAIM: A fourth filter selects the same five slots. The duplicate save stores the source quantity.
    var
        Source: Record "REC Batch Copy Row";
    begin
        Initialize();
        WriteSourceRows(true);
        WriteTargetRows(true);
        Source.SetRange(Slot, '1', '5');
        SelectFirstSource(Source);
        SaveSlot(Source, '1', 101);
    end;

    [Test]
    procedure Record_FindSet_FirstKindOnly_ChecksCopy()
    // CLAIM: Changing only Kind in this batch lies outside the measured cross-header copy.
    begin
        Initialize();
        WriteSourceRows(true);
        WriteBatch(3, 4, 'SOURCE', 300);
        CopyBetween(1, 4, 'SOURCE', 3, 4, 'SOURCE');
        AssertBatch(3, 4, 'SOURCE');
    end;

    [Test]
    procedure Record_FindSet_FirstScopeOnly_ChecksCopy()
    // CLAIM: Changing only Scope in this batch lies outside the measured cross-header copy.
    begin
        Initialize();
        WriteSourceRows(true);
        WriteBatch(1, 7, 'SOURCE', 300);
        CopyBetween(1, 4, 'SOURCE', 1, 7, 'SOURCE');
        AssertBatch(1, 7, 'SOURCE');
    end;

    [Test]
    procedure Record_FindSet_FirstBucketOnly_ChecksCopy()
    // CLAIM: Changing only Bucket in this batch lies outside the measured cross-header copy.
    begin
        Initialize();
        WriteSourceRows(true);
        WriteBatch(1, 4, 'SECOND', 300);
        CopyBetween(1, 4, 'SOURCE', 1, 4, 'SECOND');
        AssertBatch(1, 4, 'SECOND');
    end;

    [Test]
    procedure Record_FindSet_SecondKindOnly_ChecksCopy()
    // CLAIM: Changing only Kind in this batch lies outside the measured cross-header copy.
    begin
        Initialize();
        WriteSourceRows(true);
        WriteTargetRows(true);
        CopyRows();
        WriteBatch(3, 4, 'SOURCE', 300);
        CopyBetween(1, 4, 'SOURCE', 3, 4, 'SOURCE');
        AssertBatch(3, 4, 'SOURCE');
    end;

    [Test]
    procedure Record_FindSet_SecondScopeOnly_ChecksCopy()
    // CLAIM: Changing only Scope in this batch lies outside the measured cross-header copy.
    begin
        Initialize();
        WriteSourceRows(true);
        WriteTargetRows(true);
        CopyRows();
        WriteBatch(1, 7, 'SOURCE', 300);
        CopyBetween(1, 4, 'SOURCE', 1, 7, 'SOURCE');
        AssertBatch(1, 7, 'SOURCE');
    end;

    [Test]
    procedure Record_FindSet_SecondBucketOnly_ChecksCopy()
    // CLAIM: Changing only Bucket in this batch lies outside the measured cross-header copy.
    begin
        Initialize();
        WriteSourceRows(true);
        WriteTargetRows(true);
        CopyRows();
        WriteBatch(1, 4, 'SECOND', 300);
        CopyBetween(1, 4, 'SOURCE', 1, 4, 'SECOND');
        AssertBatch(1, 4, 'SECOND');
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

    local procedure SelectFirstSource(var Source: Record "REC Batch Copy Row")
    begin
        Source.SetRange(Kind, 1);
        Source.SetRange(Scope, 4);
        Source.SetRange(Bucket, 'SOURCE');
        Source.FindSet();
        Source.TestField(Slot, '1');
    end;

    local procedure SaveSlot(var Source: Record "REC Batch Copy Row"; Slot: Code[10]; Expected: Integer)
    var
        Target: Record "REC Batch Copy Row";
    begin
        Target := Source;
        Target.Kind := 2;
        Target.Scope := 7;
        Target.Bucket := 'TARGET';
        Target.Slot := Slot;
        if Target.Insert(false) then
            Error('Expected a duplicate key.');
        Target.Modify(false);
        Target.Get(2, 7, 'TARGET', Slot);
        Target.TestField(Qty, Expected);
    end;

    local procedure AssertRecordChanged()
    begin
        if GetLastErrorCode() <> 'DB:RecordChanged' then
            Error('Expected DB:RecordChanged, observed %1.', GetLastErrorCode());
        // The corpus also checks the native message. This neighbor isolates the save decision and error code.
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
