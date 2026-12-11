// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-modify-method
// Scope: in-scope
// BC versions: 27, 28, 29
// Facts: observe duplicate Insert and the subsequent Modify, saved values, and database callback counts.
// Vary the earlier write's order and key, FindSet versus Next, and the enabled database callbacks.
// Not measured: callback table reads or locks, callback buffer changes, RecordRef writes, TryFunction, or a second Next.
// local object: each fixture table has a fixed hook setup, and its committed seed is isolated from other tests.
// Test methods delete their committed seed and pending rows on success. Initialize also clears rows from any interrupted test.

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

table 69572 "REC Unguarded Hook Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Qty; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 69574 "REC Insert Hook Only Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Qty; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 69575 "REC Modify Hook Only Row"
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
        Inserts: Integer;
        Modifies: Integer;

    internal procedure Reset()
    begin
        Inserts := 0;
        Modifies := 0;
    end;

    internal procedure InsertCount(): Integer
    begin
        exit(Inserts);
    end;

    internal procedure ModifyCount(): Integer
    begin
        exit(Modifies);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Enable(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        OnDatabaseInsert := OnDatabaseInsert or (TableId in [Database::"FI Probe Row", Database::"REC Insert Hook Only Row"]);
        OnDatabaseModify := OnDatabaseModify or (TableId in [Database::"FI Probe Row", Database::"REC Modify Hook Only Row"]);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure ObserveInsert(RecRef: RecordRef)
    begin
        if RecRef.Number in [Database::"FI Probe Row", Database::"REC Insert Hook Only Row"] then
            Inserts += 1;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseModify', '', false, false)]
    local procedure ObserveModify(RecRef: RecordRef)
    begin
        if RecRef.Number in [Database::"FI Probe Row", Database::"REC Modify Hook Only Row"] then
            Modifies += 1;
    end;
}

codeunit 69582 "FI Probe Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Events: Codeunit "FI Probe Events";

    [Test]
    procedure Record_Modify_FailedInsertReadBeforeWrite_RaisesRecordChanged()
    // CLAIM: Reading before a write leaves the moved buffer stale.
    var
        Source: Record "FI Probe Row";
        Target: Record "FI Probe Row";
    begin
        Initialize();
        Events.Reset();
        Source.FindSet();
        Source.TestField(Id, 10);
        Target := Source;
        Target.Id := 20;
        Target.Qty := 99;
        if Target.Insert(false) then
            Error('The target key already exists.');
        asserterror Target.Modify(false);
        if GetLastErrorCode() <> 'DB:RecordChanged' then
            Error('Reading before a table write leaves the copied version stale.');
        Target.Get(20);
        Target.TestField(Qty, 20);
        if Events.InsertCount() <> 1 then
            Error('Database Insert callbacks for the duplicate attempt.');
        CleanUp();
    end;

    [Test]
    procedure Record_Modify_FailedInsertAfterInsertAndNext_Writes()
    // CLAIM: FindSet followed by Next sees an earlier same-table Insert.
    var
        Seed: Record "FI Probe Row";
        Source: Record "FI Probe Row";
        Target: Record "FI Probe Row";
    begin
        Initialize();
        Seed.Id := 5;
        Seed.Qty := 5;
        Seed.Insert(false);
        Events.Reset();
        Source.FindSet();
        if Source.Next() <> 1 then
            Error('Scan reached the next source row.');
        Source.TestField(Id, 10);
        Target := Source;
        Target.Id := 20;
        Target.Qty := 99;
        if Target.Insert(false) then
            Error('The target key already exists.');
        Target.Modify(false);
        Target.Get(20);
        Target.TestField(Qty, 99);
        if Events.InsertCount() <> 1 then
            Error('Database Insert callbacks for the duplicate attempt.');
        if Events.ModifyCount() <> 1 then
            Error('Database Modify callbacks for the save.');
        Source.Get(10);
        Source.TestField(Qty, 10);
        CleanUp();
    end;

    [Test]
    procedure Record_Modify_FailedInsertAfterInsertAndModifyAndFindSet_Writes()
    // CLAIM: The first FindSet row sees an earlier same-table Insert and Modify.
    var
        Seed: Record "FI Probe Row";
        Source: Record "FI Probe Row";
        Target: Record "FI Probe Row";
    begin
        Initialize();
        Seed.Id := 30;
        Seed.Qty := 30;
        Seed.Insert(false);
        Seed.Qty += 1;
        Seed.Modify(false);
        Events.Reset();
        Source.FindSet();
        Source.TestField(Id, 10);
        Target := Source;
        Target.Id := 20;
        Target.Qty := 99;
        if Target.Insert(false) then
            Error('The target key already exists.');
        Target.Modify(false);
        Target.Get(20);
        Target.TestField(Qty, 99);
        if Events.InsertCount() <> 1 then
            Error('Database Insert callbacks for the duplicate attempt.');
        if Events.ModifyCount() <> 1 then
            Error('Database Modify callbacks for the save.');
        Source.Get(10);
        Source.TestField(Qty, 10);
        CleanUp();
    end;

    [Test]
    procedure Record_Modify_FailedInsertOnSuccessiveFindSetRows_WritesBothTargets()
    // CLAIM: Next sees the version after the previous target is saved.
    var
        Seed: Record "FI Probe Row";
        Source: Record "FI Probe Row";
        Target: Record "FI Probe Row";
    begin
        Initialize();
        Seed.Id := 11;
        Seed.Qty := 11;
        Seed.Insert(false);
        Seed.Id := 21;
        Seed.Qty := 21;
        Seed.Insert(false);
        Commit();
        Seed.Id := 30;
        Seed.Qty := 30;
        Seed.Insert(false);
        Seed.Qty += 1;
        Seed.Modify(false);
        Events.Reset();
        Source.FindSet();
        Source.TestField(Id, 10);
        Target := Source;
        Target.Id := 20;
        Target.Qty := 99;
        if Target.Insert(false) then
            Error('The target key already exists.');
        Target.Modify(false);
        Target.Get(20);
        Target.TestField(Qty, 99);
        if Events.InsertCount() <> 1 then
            Error('Database Insert callbacks for the duplicate attempt.');
        if Events.ModifyCount() <> 1 then
            Error('Database Modify callbacks for the save.');
        if Source.Next() <> 1 then
            Error('Scan reached the second source row.');
        Source.TestField(Id, 11);
        Target := Source;
        Target.Id := 21;
        Target.Qty := 100;
        if Target.Insert(false) then
            Error('The target key already exists.');
        Target.Modify(false);
        Target.Get(21);
        Target.TestField(Qty, 100);
        if Events.InsertCount() <> 2 then
            Error('Database Insert callbacks for the duplicate attempt.');
        if Events.ModifyCount() <> 2 then
            Error('Database Modify callbacks for the save.');
        CleanUp();
    end;

    [Test]
    procedure Record_Modify_FailedInsertWithSecondTargetBeforeFirstTarget_WritesBothTargets()
    // CLAIM: Both saves complete with the second target before the first target.
    var
        Seed: Record "FI Probe Row";
        Source: Record "FI Probe Row";
        Target: Record "FI Probe Row";
    begin
        Initialize();
        Seed.Id := 11;
        Seed.Qty := 11;
        Seed.Insert(false);
        Seed.Id := 12;
        Seed.Qty := 12;
        Seed.Insert(false);
        Commit();
        Seed.Id := 30;
        Seed.Qty := 30;
        Seed.Insert(false);
        Seed.Qty += 1;
        Seed.Modify(false);
        Events.Reset();
        Source.FindSet();
        Source.TestField(Id, 10);
        Target := Source;
        Target.Id := 20;
        Target.Qty := 99;
        if Target.Insert(false) then
            Error('The target key already exists.');
        Target.Modify(false);
        Target.Get(20);
        Target.TestField(Qty, 99);
        if Events.InsertCount() <> 1 then
            Error('Database Insert callbacks for the duplicate attempt.');
        if Events.ModifyCount() <> 1 then
            Error('Database Modify callbacks for the save.');
        if Source.Next() <> 1 then
            Error('Scan reached the second source row.');
        Source.TestField(Id, 11);
        Target := Source;
        Target.Id := 12;
        Target.Qty := 100;
        if Target.Insert(false) then
            Error('The target key already exists.');
        Target.Modify(false);
        Target.Get(12);
        Target.TestField(Qty, 100);
        if Events.InsertCount() <> 2 then
            Error('Database Insert callbacks for the duplicate attempt.');
        if Events.ModifyCount() <> 2 then
            Error('Database Modify callbacks for the save.');
        CleanUp();
    end;

    [Test]
    procedure Record_Modify_FailedInsertWithSecondTargetBetweenFirstTargetAndInsert_WritesBothTargets()
    // CLAIM: Both saves complete with the second target between the first target and the inserted row.
    var
        Seed: Record "FI Probe Row";
        Source: Record "FI Probe Row";
        Target: Record "FI Probe Row";
    begin
        Initialize();
        Seed.Id := 11;
        Seed.Qty := 11;
        Seed.Insert(false);
        Seed.Id := 25;
        Seed.Qty := 25;
        Seed.Insert(false);
        Commit();
        Seed.Id := 30;
        Seed.Qty := 30;
        Seed.Insert(false);
        Seed.Qty += 1;
        Seed.Modify(false);
        Events.Reset();
        Source.FindSet();
        Source.TestField(Id, 10);
        Target := Source;
        Target.Id := 20;
        Target.Qty := 99;
        if Target.Insert(false) then
            Error('The target key already exists.');
        Target.Modify(false);
        Target.Get(20);
        Target.TestField(Qty, 99);
        if Events.InsertCount() <> 1 then
            Error('Database Insert callbacks for the duplicate attempt.');
        if Events.ModifyCount() <> 1 then
            Error('Database Modify callbacks for the save.');
        if Source.Next() <> 1 then
            Error('Scan reached the second source row.');
        Source.TestField(Id, 11);
        Target := Source;
        Target.Id := 25;
        Target.Qty := 100;
        if Target.Insert(false) then
            Error('The target key already exists.');
        Target.Modify(false);
        Target.Get(25);
        Target.TestField(Qty, 100);
        if Events.InsertCount() <> 2 then
            Error('Database Insert callbacks for the duplicate attempt.');
        if Events.ModifyCount() <> 2 then
            Error('Database Modify callbacks for the save.');
        CleanUp();
    end;

    [Test]
    procedure Record_Modify_FailedInsertWithSecondTargetAfterInsert_WritesBothTargets()
    // CLAIM: Both saves complete with the second target after the inserted row.
    var
        Seed: Record "FI Probe Row";
        Source: Record "FI Probe Row";
        Target: Record "FI Probe Row";
    begin
        Initialize();
        Seed.Id := 11;
        Seed.Qty := 11;
        Seed.Insert(false);
        Seed.Id := 40;
        Seed.Qty := 40;
        Seed.Insert(false);
        Commit();
        Seed.Id := 30;
        Seed.Qty := 30;
        Seed.Insert(false);
        Seed.Qty += 1;
        Seed.Modify(false);
        Events.Reset();
        Source.FindSet();
        Source.TestField(Id, 10);
        Target := Source;
        Target.Id := 20;
        Target.Qty := 99;
        if Target.Insert(false) then
            Error('The target key already exists.');
        Target.Modify(false);
        Target.Get(20);
        Target.TestField(Qty, 99);
        if Events.InsertCount() <> 1 then
            Error('Database Insert callbacks for the duplicate attempt.');
        if Events.ModifyCount() <> 1 then
            Error('Database Modify callbacks for the save.');
        if Source.Next() <> 1 then
            Error('Scan reached the second source row.');
        Source.TestField(Id, 11);
        Target := Source;
        Target.Id := 40;
        Target.Qty := 100;
        if Target.Insert(false) then
            Error('The target key already exists.');
        Target.Modify(false);
        Target.Get(40);
        Target.TestField(Qty, 100);
        if Events.InsertCount() <> 2 then
            Error('Database Insert callbacks for the duplicate attempt.');
        if Events.ModifyCount() <> 2 then
            Error('Database Modify callbacks for the save.');
        CleanUp();
    end;

    [Test]
    procedure Record_Modify_FailedInsertAfterDeleteAndInsertAndNext_Writes()
    // CLAIM: FindSet and Next see a third-row Delete before the Insert.
    var
        Seed: Record "FI Probe Row";
        Source: Record "FI Probe Row";
        Target: Record "FI Probe Row";
    begin
        Initialize();
        Seed.Id := 40;
        Seed.Qty := 40;
        Seed.Insert(false);
        Commit();
        Seed.Delete(false);
        Seed.Id := 5;
        Seed.Qty := 5;
        Seed.Insert(false);
        Events.Reset();
        Source.FindSet();
        if Source.Next() <> 1 then
            Error('Scan reached the next source row.');
        Source.TestField(Id, 10);
        Target := Source;
        Target.Id := 20;
        Target.Qty := 99;
        if Target.Insert(false) then
            Error('The target key already exists.');
        Target.Modify(false);
        Target.Get(20);
        Target.TestField(Qty, 99);
        if Events.InsertCount() <> 1 then
            Error('Database Insert callbacks for the duplicate attempt.');
        if Events.ModifyCount() <> 1 then
            Error('Database Modify callbacks for the save.');
        CleanUp();
    end;

    [Test]
    procedure Record_Modify_FailedInsertAfterEarlierTargetModify_Writes()
    // CLAIM: An earlier Modify of the target does not stop the stale copy from saving.
    var
        Seed: Record "FI Probe Row";
        Source: Record "FI Probe Row";
        Target: Record "FI Probe Row";
    begin
        Initialize();
        Seed.Id := 30;
        Seed.Qty := 30;
        Seed.Insert(false);
        Seed.Get(20);
        Seed.Qty += 1;
        Seed.Modify(false);
        Events.Reset();
        Source.FindSet();
        Source.TestField(Id, 10);
        Target := Source;
        Target.Id := 20;
        Target.Qty := 99;
        if Target.Insert(false) then
            Error('The target key already exists.');
        Target.Modify(false);
        Target.Get(20);
        Target.TestField(Qty, 99);
        if Events.InsertCount() <> 1 then
            Error('Database Insert callbacks for the duplicate attempt.');
        if Events.ModifyCount() <> 1 then
            Error('Database Modify callbacks for the save.');
        CleanUp();
    end;

    [Test]
    procedure Record_Modify_FailedInsertAfterEarlierSourceModify_Writes()
    // CLAIM: A source modified before the read remains older than the next target write.
    var
        Seed: Record "FI Probe Row";
        Source: Record "FI Probe Row";
        Target: Record "FI Probe Row";
    begin
        Initialize();
        Seed.Get(10);
        Seed.Qty += 1;
        Seed.Modify(false);
        Seed.Get(20);
        Seed.Qty += 1;
        Seed.Modify(false);
        Events.Reset();
        Source.FindSet();
        Source.TestField(Id, 10);
        Target := Source;
        Target.Id := 20;
        Target.Qty := 99;
        if Target.Insert(false) then
            Error('The target key already exists.');
        Target.Modify(false);
        Target.Get(20);
        Target.TestField(Qty, 99);
        if Events.InsertCount() <> 1 then
            Error('Database Insert callbacks for the duplicate attempt.');
        if Events.ModifyCount() <> 1 then
            Error('Database Modify callbacks for the save.');
        Source.Get(10);
        Source.TestField(Qty, 11);
        CleanUp();
    end;

    [Test]
    procedure Record_Modify_FailedInsertAfterInsertOfSource_Writes()
    // CLAIM: The inserted source is older than the target modified after that Insert.
    var
        Seed: Record "FI Probe Row";
        Source: Record "FI Probe Row";
        Target: Record "FI Probe Row";
    begin
        Initialize();
        Seed.Id := 5;
        Seed.Qty := 5;
        Seed.Insert(false);
        Seed.Get(20);
        Seed.Qty += 1;
        Seed.Modify(false);
        Events.Reset();
        Source.FindSet();
        Source.TestField(Id, 5);
        Target := Source;
        Target.Id := 20;
        Target.Qty := 99;
        if Target.Insert(false) then
            Error('The target key already exists.');
        Target.Modify(false);
        Target.Get(20);
        Target.TestField(Qty, 99);
        if Events.InsertCount() <> 1 then
            Error('Database Insert callbacks for the duplicate attempt.');
        if Events.ModifyCount() <> 1 then
            Error('Database Modify callbacks for the save.');
        CleanUp();
    end;

    [Test]
    procedure Record_Modify_FailedInsertAfterInsertOnlyAndFindSet_Writes()
    // CLAIM: The first FindSet row sees an earlier same-table Insert alone.
    var
        Seed: Record "FI Probe Row";
        Source: Record "FI Probe Row";
        Target: Record "FI Probe Row";
    begin
        Initialize();
        Seed.Id := 30;
        Seed.Qty := 30;
        Seed.Insert(false);
        Events.Reset();
        Source.FindSet();
        Source.TestField(Id, 10);
        Target := Source;
        Target.Id := 20;
        Target.Qty := 99;
        if Target.Insert(false) then
            Error('The target key already exists.');
        Target.Modify(false);
        Target.Get(20);
        Target.TestField(Qty, 99);
        if Events.InsertCount() <> 1 then
            Error('Database Insert callbacks for the duplicate attempt.');
        if Events.ModifyCount() <> 1 then
            Error('Database Modify callbacks for the save.');
        CleanUp();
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

    [Test]
    procedure NextAfterPlainModifyRemainsOutsideProbe()
    // A plain Modify has no relationship to the row FindSet read.
    var
        Seed: Record "FI Probe Row";
        Source: Record "FI Probe Row";
        Target: Record "FI Probe Row";
        Events: Codeunit "FI Probe Events";
    begin
        Initialize();
        Seed.Id := 11;
        Seed.Qty := 11;
        Seed.Insert(false);
        Seed.Id := 21;
        Seed.Qty := 21;
        Seed.Insert(false);
        Commit();
        Seed.Id := 30;
        Seed.Qty := 30;
        Seed.Insert(false);
        Seed.Qty := 31;
        Seed.Modify(false);
        Events.Reset();

        Source.FindSet();
        Source.TestField(Id, 10);
        Target.Get(20);
        Target.Qty := 99;
        Target.Modify(false);

        if Source.Next() = 0 then
            Error('The probe did not reach the next source row.');
        Source.TestField(Id, 11);
        Target := Source;
        Target.Id := 21;
        Target.Qty := 100;
        if Target.Insert(false) then
            Error('The second Insert should report a duplicate.');
        Target.Modify(false);

        Target.Get(21);
        Target.TestField(Qty, 100);
    end;

    [Test]
    procedure NextWithAnExtraCommittedRowRemainsOutsideProbe()
    // An extra committed row changes the native outcome for this otherwise identical case.
    var
        Seed: Record "FI Probe Row";
        Source: Record "FI Probe Row";
        Target: Record "FI Probe Row";
    begin
        InitializeExtraRow();
        Seed.Id := 5;
        Seed.Qty := 5;
        Seed.Insert(false);
        Events.Reset();
        Source.FindSet();
        if Source.Next() <> 1 then
            Error('Scan reached the next source row.');
        Source.TestField(Id, 10);
        Target := Source;
        Target.Id := 20;
        Target.Qty := 99;
        if Target.Insert(false) then
            Error('The target key already exists.');
        Target.Modify(false);
        Target.Get(20);
        Target.TestField(Qty, 99);
        if Events.InsertCount() <> 1 then
            Error('Database Insert callbacks for the duplicate attempt.');
        if Events.ModifyCount() <> 1 then
            Error('Database Modify callbacks for the save.');
        Source.Get(10);
        Source.TestField(Qty, 10);
        CleanUp();
    end;

    local procedure InitializeExtraRow()
    var
        Row: Record "FI Probe Row";
    begin
        Row.DeleteAll();
        Row.Id := 10;
        Row.Qty := 10;
        Row.Insert(false);
        Row.Id := 20;
        Row.Qty := 20;
        Row.Insert(false);
        Row.Id := 40;
        Row.Qty := 40;
        Row.Insert(false);
        Commit();
        Events.Reset();
    end;

    local procedure Initialize()
    var
        Row: Record "FI Probe Row";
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

    local procedure CleanUp()
    var
        Row: Record "FI Probe Row";
    begin
        Row.DeleteAll();
        Commit();
    end;
}
