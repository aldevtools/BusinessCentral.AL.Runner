// Scope: Cloud-compatible
// BC versions: 27.5+
table 69580 "FI Probe Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Qty; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 69581 "FI Probe Events"
{
    SingleInstance = true;
    var
        Modifies: Integer;

    internal procedure Reset()
    begin
        Modifies := 0;
    end;

    internal procedure ModifyCount(): Integer
    begin
        exit(Modifies);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Enable(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId <> Database::"FI Probe Row" then
            exit;

        OnDatabaseInsert := true;
        OnDatabaseModify := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure ObserveInsert(RecRef: RecordRef)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseModify', '', false, false)]
    local procedure ObserveModify(RecRef: RecordRef)
    begin
        if RecRef.Number = Database::"FI Probe Row" then
            Modifies += 1;
    end;
}

codeunit 69582 "FI Probe Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CopiedFindBufferBeforeTableWriteRemainsStale()
    // CLAIM: The equivalent FindSet before any write or lock retains the stale-version error.
    var
        Source: Record "FI Probe Row";
        Target: Record "FI Probe Row";
        ErrorCode: Text;
    begin
        Initialize();
        Source.FindSet();
        Source.TestField(Id, 10);
        Target := Source;
        Target.Id := 20;
        Target.Qty := 99;
        if Target.Insert(false) then
            Error('Probe Insert should report a duplicate.');
        asserterror Target.Modify(false);
        ErrorCode := GetLastErrorCode();
        if ErrorCode <> 'DB:RecordChanged' then
            Error('Unexpected stale-buffer error code <%1>.', ErrorCode);
        Target.Get(20);
        Target.TestField(Qty, 20);
    end;

    [Test]
    procedure CopiedFindBufferWritesAfterFailedInsertWithDatabaseHooks()
    // CLAIM: The table write before FindSet lets the moved buffer modify the existing target.
    var
        Seed: Record "FI Probe Row";
        Source: Record "FI Probe Row";
        Target: Record "FI Probe Row";
        Events: Codeunit "FI Probe Events";
    begin
        Initialize();
        Seed.Id := 5;
        Seed.Insert(false);
        Source.FindSet();
        if Source.Next() = 0 then
            Error('Probe did not reach the source row.');
        Source.TestField(Id, 10);
        Target := Source;
        Target.Id := 20;
        Target.Qty := 99;
        if Target.Insert(false) then
            Error('Probe Insert should report a duplicate.');
        Target.Modify(false);
        if Events.ModifyCount() <> 1 then
            Error('Expected exactly one database modify callback.');
        Target.Get(20);
        if Target.Qty <> 99 then
            Error('The saved target did not have the copied quantity.');
        Source.Get(10);
        Source.TestField(Qty, 10);
    end;

    [Test]
    procedure CopiedFindFirstBufferAfterFailedInsertWithDatabaseHooks()
    // A FindFirst read with a table write remains outside the measured FindSet/Next shape.
    var
        Seed: Record "FI Probe Row";
        Source: Record "FI Probe Row";
        Target: Record "FI Probe Row";
        Events: Codeunit "FI Probe Events";
    begin
        Initialize();
        Seed.Id := 5;
        Seed.Insert(false);
        Source.SetRange(Id, 10);
        Source.FindFirst();
        Source.TestField(Id, 10);
        Target := Source;
        Target.Id := 20;
        Target.Qty := 99;
        if Target.Insert(false) then
            Error('Probe Insert should report a duplicate.');
        Target.Modify(false);
        if Events.ModifyCount() <> 1 then
            Error('Expected exactly one database modify callback.');
        Target.Get(20);
        if Target.Qty <> 99 then
            Error('The saved target did not have the copied quantity.');
        Source.Get(10);
        Source.TestField(Qty, 10);
    end;

    local procedure Initialize()
    var
        Row: Record "FI Probe Row";
        Events: Codeunit "FI Probe Events";
    begin
        Row.DeleteAll();
        Row.Id := 10;
        Row.Qty := 10;
        Row.Insert(false);
        Row.Id := 20;
        Row.Qty := 20;
        Row.Insert(false);
        Commit();
        Events.Reset();
    end;
}
