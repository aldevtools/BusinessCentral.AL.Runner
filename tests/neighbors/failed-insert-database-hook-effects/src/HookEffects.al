// BC Documentation: https://learn.microsoft.com/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-modify-method
// Scope: Cloud-compatible
// BC versions: 27, 28, 29
// Facts: A duplicate Insert and a following Modify can observe callback reads or changes to the RecordRef filter.
// Test isolation removes the committed fixture rows.
// local object: the key order and scoped database observers define the measured behavior.

table 59490 "REC Hook Effect Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Qty; Integer) { }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

table 59491 "REC Hook Effect Other Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Qty; Integer) { }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 59492 "REC Hook Effect Observer"
{
    SingleInstance = true;

    var
        Mode: Integer;
        ObserveModifyOnly: Boolean;
        Observed: Integer;
        Hits: Integer;

    internal procedure Observe(WhenModify: Boolean; Effect: Integer)
    begin
        Mode := Effect;
        ObserveModifyOnly := WhenModify;
        Observed := 0;
        Hits := 0;
    end;

    internal procedure AssertObserved(Expected: Integer)
    begin
        if (Hits <> 1) or (Observed <> Expected) then
            Error('Expected one callback with value %1. Observed %2 callbacks with value %3.', Expected, Hits, Observed);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Enable(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId <> Database::"REC Hook Effect Row" then
            exit;
        OnDatabaseInsert := true;
        OnDatabaseModify := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure ObserveInsert(RecRef: RecordRef)
    begin
        if not ObserveModifyOnly then
            Apply(RecRef);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseModify', '', false, false)]
    local procedure ObserveModify(RecRef: RecordRef)
    begin
        if ObserveModifyOnly then
            Apply(RecRef);
    end;

    local procedure Apply(RecRef: RecordRef)
    var
        Row: Record "REC Hook Effect Row";
        Other: Record "REC Hook Effect Other Row";
        KeyField: FieldRef;
        RowId: Integer;
    begin
        if (Mode = 0) or (RecRef.Number <> Database::"REC Hook Effect Row") then
            exit;
        Hits += 1;
        case Mode of
            1:
                begin
                    RowId := RecRef.Field(1).Value;
                    Row.Get(RowId);
                    Observed := Row.Qty;
                end;
            2:
                begin
                    Row.Get(10);
                    Observed := Row.Qty;
                end;
            3:
                begin
                    Other.Get(1);
                    Observed := Other.Qty;
                end;
            4:
                begin
                    KeyField := RecRef.Field(1);
                    KeyField.SetRange(999);
                    if KeyField.GetFilter() = '999' then
                        Observed := 999;
                end;
        end;
    end;
}

codeunit 59493 "REC Hook Effect Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Record_Modify_DuplicateInsertCallbackReadsTarget_Saves()
    begin
        Initialize();
        // [GIVEN] A measured Insert then FindSet/Next copy with a selected callback effect.
        // [WHEN] The Insert callback reads the existing target.
        // [THEN] The callback observed the expected value and the target stores the copied quantity.
        CheckCallback(false, 1, 20);
    end;

    [Test]
    procedure Record_Modify_DuplicateInsertCallbackReadsSource_Saves()
    begin
        Initialize();
        // [GIVEN] A measured Insert then FindSet/Next copy with a selected callback effect.
        // [WHEN] The Insert callback reads the source row.
        // [THEN] The callback observed the expected value and the target stores the copied quantity.
        CheckCallback(false, 2, 10);
    end;

    [Test]
    procedure Record_Modify_DuplicateInsertCallbackReadsAnotherTable_Saves()
    begin
        Initialize();
        // [GIVEN] A measured Insert then FindSet/Next copy with a selected callback effect.
        // [WHEN] The Insert callback reads a row from another table.
        // [THEN] The callback observed the expected value and the target stores the copied quantity.
        CheckCallback(false, 3, 123);
    end;

    [Test]
    procedure Record_Modify_DuplicateInsertCallbackChangesRefFilter_Saves()
    begin
        Initialize();
        // [GIVEN] A measured Insert then FindSet/Next copy with a selected callback effect.
        // [WHEN] The Insert callback applies an equality range to its RecordRef.
        // [THEN] The callback observed the expected value and the target stores the copied quantity.
        CheckCallback(false, 4, 999);
    end;

    [Test]
    procedure Record_Modify_DuplicateModifyCallbackReadsTarget_Saves()
    begin
        Initialize();
        // [GIVEN] A measured Insert then FindSet/Next copy with a selected callback effect.
        // [WHEN] The Modify callback reads the existing target.
        // [THEN] The callback observed the expected value and the target stores the copied quantity.
        CheckCallback(true, 1, 20);
    end;

    [Test]
    procedure Record_Modify_DuplicateModifyCallbackReadsSource_Saves()
    begin
        Initialize();
        // [GIVEN] A measured Insert then FindSet/Next copy with a selected callback effect.
        // [WHEN] The Modify callback reads the source row.
        // [THEN] The callback observed the expected value and the target stores the copied quantity.
        CheckCallback(true, 2, 10);
    end;

    [Test]
    procedure Record_Modify_DuplicateModifyCallbackReadsAnotherTable_Saves()
    begin
        Initialize();
        // [GIVEN] A measured Insert then FindSet/Next copy with a selected callback effect.
        // [WHEN] The Modify callback reads a row from another table.
        // [THEN] The callback observed the expected value and the target stores the copied quantity.
        CheckCallback(true, 3, 123);
    end;

    [Test]
    procedure Record_Modify_DuplicateModifyCallbackChangesRefFilter_Saves()
    begin
        Initialize();
        // [GIVEN] A measured Insert then FindSet/Next copy with a selected callback effect.
        // [WHEN] The Modify callback applies an equality range to its RecordRef.
        // [THEN] The callback observed the expected value and the target stores the copied quantity.
        CheckCallback(true, 4, 999);
    end;

    [Test]
    procedure Record_Modify_DuplicateCopyTargetBeforeSource_Saves()
    begin
        Initialize();
        // [GIVEN] The target has a newer version and sorts before the source.
        // [WHEN] FindSet/Next reaches the source after a new last row is written.
        // [THEN] The duplicate copy stores the source quantity in that target.
        SeedPair(20, 10);
        InsertRow(30);
        CopyFromScan(20, 10, true, false);
        AssertSaved(10);
    end;

    [Test]
    procedure Record_Modify_DuplicateCopyInsertBetweenKeys_Saves()
    begin
        Initialize();
        // [GIVEN] The inserted key sorts between the source and the newer target.
        SeedPair(10, 20);
        InsertRow(15);
        // [WHEN] The duplicate copy takes the first FindSet row.
        CopyFromScan(10, 20, false, false);
        // [THEN] The existing target stores the copied quantity.
        AssertSaved(20);
    end;

    [Test]
    procedure Record_Modify_DuplicateCopySourceKeyAssignedBeforeNext_Saves()
    begin
        Initialize();
        // [GIVEN] The source primary key is assigned after FindSet.
        SeedPair(10, 20);
        InsertRow(5);
        // [WHEN] The loop advances and the duplicate copy writes the target.
        CopyFromScan(10, 20, true, true);
        // [THEN] The target stores the copied quantity.
        AssertSaved(20);
    end;

    local procedure Initialize()
    var
        Row: Record "REC Hook Effect Row";
        Other: Record "REC Hook Effect Other Row";
        Observer: Codeunit "REC Hook Effect Observer";
    begin
        Observer.Observe(false, 0);
        Row.DeleteAll();
        Other.DeleteAll();
        Other.Id := 1;
        Other.Qty := 123;
        Other.Insert(false);
        Commit();
    end;

    local procedure SeedPair(SourceId: Integer; TargetId: Integer)
    begin
        InsertRow(SourceId);
        InsertRow(TargetId);
        Commit();
    end;

    local procedure InsertRow(Id: Integer)
    var
        Row: Record "REC Hook Effect Row";
    begin
        Row.Id := Id;
        Row.Qty := Id;
        Row.Insert(false);
    end;

    local procedure CheckCallback(WhenModify: Boolean; Mode: Integer; Expected: Integer)
    var
        Observer: Codeunit "REC Hook Effect Observer";
    begin
        SeedPair(10, 20);
        InsertRow(5);
        Observer.Observe(WhenModify, Mode);
        CopyFromScan(10, 20, true, false);
        Observer.AssertObserved(Expected);
        AssertSaved(20);
    end;

    local procedure CopyFromScan(SourceId: Integer; TargetId: Integer; Advance: Boolean; AssignKey: Boolean)
    var
        Source: Record "REC Hook Effect Row";
        Target: Record "REC Hook Effect Row";
    begin
        Source.FindSet();
        if AssignKey then
            Source.Id := 6;
        if Advance then
            if Source.Next() <> 1 then
                Error('The scan did not advance to the source.');
        Source.TestField(Id, SourceId);
        Target := Source;
        Target.Id := TargetId;
        Target.Qty := 99;
        if Target.Insert(false) then
            Error('Expected the target insert to find a duplicate.');
        Target.Modify(false);
    end;

    local procedure AssertSaved(Id: Integer)
    var
        Row: Record "REC Hook Effect Row";
    begin
        Row.Get(Id);
        Row.TestField(Qty, 99);
    end;
}
