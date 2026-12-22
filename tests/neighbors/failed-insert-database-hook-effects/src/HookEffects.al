// BC Documentation: https://learn.microsoft.com/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-modify-method
// Scope: in-scope
// BC versions: 27, 28, 29
// Facts: A duplicate Insert and a following Modify can observe callback reads or changes to the RecordRef filter.
// Initialize clears all fixture tables and resets the observer.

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
        field(3; "Total Qty"; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = sum("REC Hook Effect Other Row".Qty);
        }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

// local object: the declared Code key must differ from the Integer argument to Get.
table 59495 "REC Hook Effect Code Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Code[20]) { }
        field(2; Qty; Integer) { }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

// local object: a query reads the fixture quantity without using a Record method.
query 59494 "REC Hook Effect Read"
{
    OrderBy = ascending(Quantity);

    elements
    {
        dataitem(Other; "REC Hook Effect Other Row")
        {
            column(Quantity; Qty) { }
        }
    }
}

// local object: this list holds both quantities before the database hook advances to the second row.
page 59496 "REC Hook Held Quantities"
{
    PageType = List;
    SourceTable = "REC Hook Effect Other Row";
    SourceTableView = sorting(Id);
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }
}

// local object: the observer selects and records one callback effect for this test codeunit.
codeunit 59492 "REC Hook Effect Observer"
{
    SingleInstance = true;

    var
        Mode: Integer;
        ObserveModifyOnly: Boolean;
        Observed: Integer;
        ObservedText: Text;
        Hits: Integer;
        Held: TestPage "REC Hook Held Quantities";
        Prepared: Query "REC Hook Effect Read";

    internal procedure Observe(WhenModify: Boolean; Effect: Integer)
    begin
        Mode := Effect;
        ObserveModifyOnly := WhenModify;
        Observed := 0;
        ObservedText := '';
        Hits := 0;
    end;

    internal procedure PreparePage()
    begin
        Clear(Held);
        Held.OpenView();
        Held.Qty.AssertEquals(123);
    end;

    internal procedure ClosePage()
    begin
        Held.Close();
    end;

    internal procedure PrepareQuery(ReadFirst: Boolean)
    begin
        Prepared.Open();
        if ReadFirst then begin
            if not Prepared.Read() then
                Error('Expected the first query row before the duplicate Insert.');
            if Prepared.Quantity <> 123 then
                Error('Expected first quantity 123, observed %1.', Prepared.Quantity);
        end;
    end;

    internal procedure PositionPage()
    begin
        PreparePage();
        if not Held.Next() then
            Error('Expected the second list row before the duplicate Insert.');
        Held.Qty.AssertEquals(456);
    end;

    internal procedure CloseQuery()
    begin
        Prepared.Close();
    end;

    internal procedure AssertObserved(Expected: Integer)
    begin
        if Mode = 22 then begin
            if (Hits <> 1) or (ObservedText <> '456') then
                Error('Expected one callback reading 456. Observed %1 callbacks reading %2.', Hits, ObservedText);
            exit;
        end;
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
        CodeRow: Record "REC Hook Effect Code Row";
        Quantities: Query "REC Hook Effect Read";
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
            9:
                begin
                    Other.Id := 1;
                    OtherRef.Open(Database::"REC Hook Effect Other Row");
                    OtherRef.Get(Other.RecordId);
                    Observed := OtherRef.Field(2).Value;
                    OtherRef.Close();
                end;
            10, 11:
                begin
                    OtherRef.Open(Database::"REC Hook Effect Other Row");
                    if Mode = 10 then begin
                        KeyField := OtherRef.Field(2);
                        KeyField.CalcSum();
                    end else begin
                        KeyField := OtherRef.Field(3);
                        KeyField.CalcField();
                    end;
                    Observed := KeyField.Value;
                    OtherRef.Close();
                end;
            12:
                begin
                    if Other.CountApprox() >= 0 then
                        Observed := 1;
                end;
            13:
                begin
                    Quantities.Open();
                    if Quantities.Read() then
                        Observed := Quantities.Quantity;
                    Quantities.Close();
                end;
            14:
                begin
                    Other.SetLoadFields(Other.Id);
                    Other.Get(1);
                    Other.LoadFields(Other.Qty);
                    Observed := Other.Qty;
                end;
            15, 16:
                begin
                    if not Prepared.Read() then
                        Error('Expected a query row in the callback.');
                    Observed := Prepared.Quantity;
                    Prepared.Close();
                end;
            17:
                begin
                    Other.Get(123);
                    Observed := Other.Qty;
                end;
            18:
                begin
                    CodeRow.Get(123);
                    Observed := CodeRow.Qty;
                end;
            19:
                begin
                    if not Held.Next() then
                        Error('Expected the second list row in the database hook.');
                    Observed := Held.Qty.AsInteger();
                end;
            20:
                Observed := Held.Qty.AsInteger();
            21:
                Observed := Prepared.Quantity;
            22:
                ObservedText := Held.Qty.Value();
        end;
    end;
}

codeunit 59493 "REC Hook Effect Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Record_Modify_DuplicateInsertCallbackIntegerKeyGet_Saves()
    // CLAIM: The Insert callback gets Integer key 123 with the Integer argument 123 and the target saves.
    begin
        Initialize();
        CheckCallback(false, 17, 456);
    end;

    [Test]
    procedure Record_Modify_DuplicateModifyCallbackIntegerKeyGet_Saves()
    // CLAIM: The Modify callback gets Integer key 123 with the Integer argument 123 and the target saves.
    begin
        Initialize();
        CheckCallback(true, 17, 456);
    end;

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

    [Test]
    procedure Record_Modify_DuplicateInsertCallbackGetsByRecordId_Saves()
    // CLAIM: The target saves when RecordRef.Get reads the quantity by RecordId in the Insert callback.
    begin
        Initialize();
        CheckCallback(false, 9, 123);
    end;

    [Test]
    procedure Record_Modify_DuplicateInsertCallbackFieldRefCalcSum_Saves()
    // CLAIM: The target saves when FieldRef.CalcSum totals the quantity in the Insert callback.
    begin
        Initialize();
        CheckCallback(false, 10, 123);
    end;

    [Test]
    procedure Record_Modify_DuplicateInsertCallbackFieldRefCalcField_Saves()
    // CLAIM: The target saves when FieldRef.CalcField calculates the total in the Insert callback.
    begin
        Initialize();
        CheckCallback(false, 11, 123);
    end;

    [Test]
    procedure Record_Modify_DuplicateInsertCallbackCountApprox_Saves()
    // CLAIM: The target saves when CountApprox returns a nonnegative estimate in the Insert callback.
    begin
        Initialize();
        CheckCallback(false, 12, 1);
    end;

    [Test]
    procedure Record_Modify_DuplicateInsertCallbackReadsQuery_Saves()
    // CLAIM: The target saves when a query reads the quantity in the Insert callback.
    begin
        Initialize();
        CheckCallback(false, 13, 123);
    end;

    [Test]
    procedure Record_Modify_DuplicateInsertCallbackLoadsFields_Saves()
    // CLAIM: The target saves when LoadFields fetches the quantity after a partial Get in the Insert callback.
    begin
        Initialize();
        CheckCallback(false, 14, 123);
    end;

    [Test]
    procedure Record_Modify_DuplicateModifyCallbackGetsByRecordId_Saves()
    // CLAIM: The target saves when RecordRef.Get reads the quantity by RecordId in the Modify callback.
    begin
        Initialize();
        CheckCallback(true, 9, 123);
    end;

    [Test]
    procedure Record_Modify_DuplicateModifyCallbackFieldRefCalcSum_Saves()
    // CLAIM: The target saves when FieldRef.CalcSum totals the quantity in the Modify callback.
    begin
        Initialize();
        CheckCallback(true, 10, 123);
    end;

    [Test]
    procedure Record_Modify_DuplicateModifyCallbackFieldRefCalcField_Saves()
    // CLAIM: The target saves when FieldRef.CalcField calculates the total in the Modify callback.
    begin
        Initialize();
        CheckCallback(true, 11, 123);
    end;

    [Test]
    procedure Record_Modify_DuplicateModifyCallbackCountApprox_Saves()
    // CLAIM: The target saves when CountApprox returns a nonnegative estimate in the Modify callback.
    begin
        Initialize();
        CheckCallback(true, 12, 1);
    end;

    [Test]
    procedure Record_Modify_DuplicateModifyCallbackReadsQuery_Saves()
    // CLAIM: The target saves when a query reads the quantity in the Modify callback.
    begin
        Initialize();
        CheckCallback(true, 13, 123);
    end;

    [Test]
    procedure Record_Modify_DuplicateModifyCallbackLoadsFields_Saves()
    // CLAIM: The target saves when LoadFields fetches the quantity after a partial Get in the Modify callback.
    begin
        Initialize();
        CheckCallback(true, 14, 123);
    end;

    [Test]
    procedure Record_Modify_DuplicateInsertCallbackFirstQueryRead_Saves()
    // CLAIM: The Insert callback reads the first row of the previously opened query and the target saves.
    begin
        Initialize();
        CheckCallback(false, 15, 123);
    end;

    [Test]
    procedure Record_Modify_DuplicateInsertCallbackBufferedQueryRead_Saves()
    // CLAIM: The Insert callback reads the second row after the first was read before the duplicate Insert and the target saves.
    begin
        Initialize();
        CheckCallback(false, 16, 456);
    end;

    [Test]
    procedure Record_Modify_DuplicateInsertCallbackCodeKeyGet_Saves()
    // CLAIM: The Insert callback gets Code key 123 with the Integer argument 123 and the target saves.
    begin
        Initialize();
        CheckCallback(false, 18, 789);
    end;

    [Test]
    procedure Record_Modify_DuplicateModifyCallbackFirstQueryRead_Saves()
    // CLAIM: The Modify callback reads the first row of the previously opened query and the target saves.
    begin
        Initialize();
        CheckCallback(true, 15, 123);
    end;

    [Test]
    procedure Record_Modify_DuplicateModifyCallbackBufferedQueryRead_Saves()
    // CLAIM: The Modify callback reads the second row after the first was read before the duplicate Insert and the target saves.
    begin
        Initialize();
        CheckCallback(true, 16, 456);
    end;

    [Test]
    procedure Record_Modify_DuplicateModifyCallbackCodeKeyGet_Saves()
    // CLAIM: The Modify callback gets Code key 123 with the Integer argument 123 and the target saves.
    begin
        Initialize();
        CheckCallback(true, 18, 789);
    end;

    [Test]
    procedure Record_Modify_DuplicateInsertCallbackHeldPageNext_Saves()
    // CLAIM: Only the Insert hook advances the open list and reads 456. Modify saves 99 on the duplicate target.
    begin
        Initialize();
        CheckCallback(false, 19, 456);
    end;

    [Test]
    procedure Record_Modify_DuplicateModifyCallbackHeldPageNext_Saves()
    // CLAIM: Only the Modify hook advances the open list and reads 456. Modify saves 99 on the duplicate target.
    begin
        Initialize();
        CheckCallback(true, 19, 456);
    end;

    [Test]
    procedure Record_Modify_DuplicateInsertCallbackHeldPageInteger_Refuses()
    // CLAIM: Only the Insert hook reads Held.Qty.AsInteger() after positioning outside the callback. The save is unmeasured.
    begin
        Initialize();
        CheckCallback(false, 20, 456);
    end;

    [Test]
    procedure Record_Modify_DuplicateInsertCallbackHeldColumn_Refuses()
    // CLAIM: Only the Insert hook reads Prepared.Quantity after positioning outside the callback. The save is unmeasured.
    begin
        Initialize();
        CheckCallback(false, 21, 123);
    end;

    [Test]
    procedure Record_Modify_DuplicateInsertCallbackHeldPageValue_Refuses()
    // CLAIM: Only the Insert hook reads Held.Qty.Value() after positioning outside the callback. The save is unmeasured.
    begin
        Initialize();
        CheckCallback(false, 22, 456);
    end;

    [Test]
    procedure Record_Modify_DuplicateModifyCallbackHeldPageInteger_Refuses()
    // CLAIM: Only the Modify hook reads Held.Qty.AsInteger() after positioning outside the callback. The save is unmeasured.
    begin
        Initialize();
        CheckCallback(true, 20, 456);
    end;

    [Test]
    procedure Record_Modify_DuplicateModifyCallbackHeldColumn_Refuses()
    // CLAIM: Only the Modify hook reads Prepared.Quantity after positioning outside the callback. The save is unmeasured.
    begin
        Initialize();
        CheckCallback(true, 21, 123);
    end;

    [Test]
    procedure Record_Modify_DuplicateModifyCallbackHeldPageValue_Refuses()
    // CLAIM: Only the Modify hook reads Held.Qty.Value() after positioning outside the callback. The save is unmeasured.
    begin
        Initialize();
        CheckCallback(true, 22, 456);
    end;

    local procedure Initialize()
    var
        Row: Record "REC Hook Effect Row";
        Other: Record "REC Hook Effect Other Row";
        CodeRow: Record "REC Hook Effect Code Row";
        Observer: Codeunit "REC Hook Effect Observer";
    begin
        Observer.Observe(false, 0);
        Row.DeleteAll();
        Other.DeleteAll();
        CodeRow.DeleteAll();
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

    local procedure SeedCallbackRead(Mode: Integer)
    var
        Other: Record "REC Hook Effect Other Row";
        CodeRow: Record "REC Hook Effect Code Row";
    begin
        if Mode = 18 then begin
            CodeRow.Id := '123';
            CodeRow.Qty := 789;
            CodeRow.Insert(false);
        end else begin
            Other.Id := 123;
            Other.Qty := 456;
            Other.Insert(false);
        end;
        Commit();
    end;

    local procedure CheckCallback(WhenModify: Boolean; Mode: Integer; Expected: Integer)
    var
        Observer: Codeunit "REC Hook Effect Observer";
    begin
        if Mode in [15 .. 22] then
            SeedCallbackRead(Mode);
        SeedPair(10, 20);
        InsertRow(5);
        if Mode in [15, 16, 21] then
            Observer.PrepareQuery(Mode <> 15);
        if Mode in [20, 22] then
            Observer.PositionPage();
        if Mode = 19 then
            Observer.PreparePage();
        Observer.Observe(WhenModify, Mode);
        CopyFromScan(10, 20, true, false);
        if Mode in [19, 20, 22] then
            Observer.ClosePage();
        if Mode = 21 then
            Observer.CloseQuery();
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
        CodeRow: Record "REC Hook Effect Code Row";
        Observer: Codeunit "REC Hook Effect Observer";
    begin
        Observer.Observe(false, 0);
        Row.DeleteAll();
        Other.DeleteAll();
        CodeRow.DeleteAll();
        Commit();
    end;
}
