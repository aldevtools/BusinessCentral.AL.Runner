// BC Documentation: https://learn.microsoft.com/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-modify-method
// Scope: in-scope
// BC versions: 27, 28, 29
// Facts: A duplicate Insert and a following Modify can observe callback reads or changes to the RecordRef filter.
// Initialize clears both fixture tables and resets the observer.
// local object: the key order and scoped database observers define the measured behavior.

// local object: the Integer primary key and quantities distinguish the copied source from its target.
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

// local object: a separate table supplies the callback read control.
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

// local object: the observer selects and records one callback effect for this test codeunit.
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
        OtherRef: RecordRef;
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
            5, 6:
                begin
                    if Mode = 6 then begin
                        Row.Get(10);
                        Observed := Row.Qty;
                    end;
                    OtherRef.Open(Database::"REC Hook Effect Other Row");
                    if not OtherRef.GetBySystemId('{34a3951a-f8c0-4ba2-9519-a69a2184ac10}') then
                        Error('The seed row must be found by SystemId.');
                    RowId := OtherRef.Field(2).Value;
                    Observed += RowId;
                    OtherRef.Close();
                end;
            7:
                begin
                    RecRef.Ascending(false);
                    if not RecRef.Ascending() then
                        Observed := 1;
                end;
            8:
                begin
                    RecRef.MarkedOnly(true);
                    if RecRef.MarkedOnly() then
                        Observed := 1;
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
    // CLAIM: The target saves and the Insert callback reads the stored target quantity.
    begin
        Initialize();
        CheckCallback(false, 1, 20);
    end;

    [Test]
    procedure Record_Modify_DuplicateInsertCallbackReadsSource_Saves()
    // CLAIM: The target saves and the Insert callback reads the stored source quantity.
    begin
        Initialize();
        CheckCallback(false, 2, 10);
    end;

    [Test]
    procedure Record_Modify_DuplicateInsertCallbackReadsAnotherTable_Saves()
    // CLAIM: The target saves and the Insert callback reads the stored quantity from another table.
    begin
        Initialize();
        CheckCallback(false, 3, 123);
    end;

    [Test]
    procedure Record_Modify_DuplicateInsertCallbackChangesRefFilter_Saves()
    // CLAIM: The target saves after the Insert callback applies an equality range to the shared record.
    begin
        Initialize();
        CheckCallback(false, 4, 999);
    end;

    [Test]
    procedure Record_Modify_DuplicateModifyCallbackReadsTarget_Saves()
    // CLAIM: The target saves and the Modify callback reads the stored target quantity.
    begin
        Initialize();
        CheckCallback(true, 1, 20);
    end;

    [Test]
    procedure Record_Modify_DuplicateModifyCallbackReadsSource_Saves()
    // CLAIM: The target saves and the Modify callback reads the stored source quantity.
    begin
        Initialize();
        CheckCallback(true, 2, 10);
    end;

    [Test]
    procedure Record_Modify_DuplicateModifyCallbackReadsAnotherTable_Saves()
    // CLAIM: The target saves and the Modify callback reads the stored quantity from another table.
    begin
        Initialize();
        CheckCallback(true, 3, 123);
    end;

    [Test]
    procedure Record_Modify_DuplicateModifyCallbackChangesRefFilter_Saves()
    // CLAIM: The target saves after the Modify callback applies an equality range to the shared record.
    begin
        Initialize();
        CheckCallback(true, 4, 999);
    end;

    [Test]
    procedure Record_Modify_DuplicateCopyTargetBeforeSource_Saves()
    // CLAIM: The duplicate copy saves with the target before the source in primary-key order.
    begin
        Initialize();
        SeedPair(20, 10);
        InsertRow(30);
        CopyFromScan(20, 10, true, false);
        AssertSaved(10);
    end;

    [Test]
    procedure Record_Modify_DuplicateCopyInsertBetweenKeys_Saves()
    // CLAIM: The duplicate copy saves with the inserted row between the source and target.
    begin
        Initialize();
        SeedPair(10, 20);
        InsertRow(15);
        CopyFromScan(10, 20, false, false);
        AssertSaved(20);
    end;

    [Test]
    procedure Record_Modify_DuplicateCopySourceKeyAssignedBeforeNext_Saves()
    // CLAIM: The duplicate copy saves after assigning the source key before Next.
    begin
        Initialize();
        SeedPair(10, 20);
        InsertRow(5);
        CopyFromScan(10, 20, true, true);
        AssertSaved(20);
    end;

    [Test]
    procedure Record_Modify_DuplicateInsertCallbackReadsBySystemId_Saves()
    // CLAIM: The target saves when one RecordRef.GetBySystemId reads the other table.
    begin
        Initialize();
        CheckCallback(false, 5, 123);
    end;

    [Test]
    procedure Record_Modify_DuplicateInsertCallbackReadsBySystemIdAndGet_Saves()
    // CLAIM: The target saves when one Record.Get and one RecordRef.GetBySystemId each read an existing row.
    begin
        Initialize();
        CheckCallback(false, 6, 133);
    end;

    [Test]
    procedure Record_Modify_DuplicateInsertCallbackReversesOrder_Saves()
    // CLAIM: The target saves when the callback changes the shared RecordRef to descending order.
    begin
        Initialize();
        CheckCallback(false, 7, 1);
    end;

    [Test]
    procedure Record_Modify_DuplicateInsertCallbackSetsMarkedOnly_Saves()
    // CLAIM: The target saves when the callback enables MarkedOnly on the shared RecordRef.
    begin
        Initialize();
        CheckCallback(false, 8, 1);
    end;

    [Test]
    procedure Record_Modify_DuplicateModifyCallbackReadsBySystemId_Saves()
    // CLAIM: The target saves when one RecordRef.GetBySystemId reads the other table.
    begin
        Initialize();
        CheckCallback(true, 5, 123);
    end;

    [Test]
    procedure Record_Modify_DuplicateModifyCallbackReadsBySystemIdAndGet_Saves()
    // CLAIM: The target saves when one Record.Get and one RecordRef.GetBySystemId each read an existing row.
    begin
        Initialize();
        CheckCallback(true, 6, 133);
    end;

    [Test]
    procedure Record_Modify_DuplicateModifyCallbackReversesOrder_Saves()
    // CLAIM: The target saves when the callback changes the shared RecordRef to descending order.
    begin
        Initialize();
        CheckCallback(true, 7, 1);
    end;

    [Test]
    procedure Record_Modify_DuplicateModifyCallbackSetsMarkedOnly_Saves()
    // CLAIM: The target saves when the callback enables MarkedOnly on the shared RecordRef.
    begin
        Initialize();
        CheckCallback(true, 8, 1);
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
        Other.SystemId := '{34a3951a-f8c0-4ba2-9519-a69a2184ac10}';
        Other.Insert(false, true);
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
        CleanUp();
    end;

    local procedure CleanUp()
    var
        Row: Record "REC Hook Effect Row";
        Other: Record "REC Hook Effect Other Row";
        Observer: Codeunit "REC Hook Effect Observer";
    begin
        Observer.Observe(false, 0);
        Row.DeleteAll();
        Other.DeleteAll();
        Commit();
    end;
}
