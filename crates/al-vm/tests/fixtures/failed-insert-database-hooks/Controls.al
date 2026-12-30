// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-modify-method
// Scope: in-scope
// BC versions: 27, 28, 29
// Facts: compare the stale buffer before and after a write when neither or only one database hook is enabled.
// Local fixture objects and the event observer are in FailedInsertDatabaseHooks.al.
// The test deletes its seeded rows after the assertions and on the next Initialize if interrupted.

codeunit 69573 "FI Probe Controls"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Events: Codeunit "FI Probe Events";

    [Test]
    procedure Record_Modify_NoHooksReadBeforeWrite_RaisesRecordChanged()
    // CLAIM: The stale-version error also occurs with both hooks disabled.
    var
        Source: Record "REC Unguarded Hook Row";
        Target: Record "REC Unguarded Hook Row";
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
        if Events.InsertCount() <> 0 then
            Error('Database Insert callbacks for the duplicate attempt.');
        CleanUp();
    end;

    [Test]
    procedure Record_Modify_NoHooksAfterInsertAndNext_Writes()
    // CLAIM: A write before the read lets the stale copy save with this hook setup.
    var
        Seed: Record "REC Unguarded Hook Row";
        Source: Record "REC Unguarded Hook Row";
        Target: Record "REC Unguarded Hook Row";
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
        if Events.InsertCount() <> 0 then
            Error('Database Insert callbacks for the duplicate attempt.');
        if Events.ModifyCount() <> 0 then
            Error('Database Modify callbacks for the save.');
        CleanUp();
    end;

    [Test]
    procedure Record_Modify_InsertHookOnlyAfterInsertAndNext_Writes()
    // CLAIM: A write before the read lets the stale copy save with this hook setup.
    var
        Seed: Record "REC Insert Hook Only Row";
        Source: Record "REC Insert Hook Only Row";
        Target: Record "REC Insert Hook Only Row";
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
        if Events.ModifyCount() <> 0 then
            Error('Database Modify callbacks for the save.');
        CleanUp();
    end;

    [Test]
    procedure Record_Modify_ModifyHookOnlyAfterInsertAndNext_Writes()
    // CLAIM: A write before the read lets the stale copy save with this hook setup.
    var
        Seed: Record "REC Modify Hook Only Row";
        Source: Record "REC Modify Hook Only Row";
        Target: Record "REC Modify Hook Only Row";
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
        if Events.InsertCount() <> 0 then
            Error('Database Insert callbacks for the duplicate attempt.');
        if Events.ModifyCount() <> 1 then
            Error('Database Modify callbacks for the save.');
        CleanUp();
    end;

    local procedure Initialize()
    var
        Plain: Record "REC Unguarded Hook Row";
        InsertOnly: Record "REC Insert Hook Only Row";
        ModifyOnly: Record "REC Modify Hook Only Row";
    begin
        Plain.DeleteAll();
        InsertOnly.DeleteAll();
        ModifyOnly.DeleteAll();

        Plain.Id := 10;
        Plain.Qty := 10;
        Plain.Insert(false);
        Plain.Id := 20;
        Plain.Qty := 20;
        Plain.Insert(false);

        InsertOnly.Id := 10;
        InsertOnly.Qty := 10;
        InsertOnly.Insert(false);
        InsertOnly.Id := 20;
        InsertOnly.Qty := 20;
        InsertOnly.Insert(false);

        ModifyOnly.Id := 10;
        ModifyOnly.Qty := 10;
        ModifyOnly.Insert(false);
        ModifyOnly.Id := 20;
        ModifyOnly.Qty := 20;
        ModifyOnly.Insert(false);
        Commit();
        Events.Reset();
    end;

    local procedure CleanUp()
    var
        Plain: Record "REC Unguarded Hook Row";
        InsertOnly: Record "REC Insert Hook Only Row";
        ModifyOnly: Record "REC Modify Hook Only Row";
    begin
        Plain.DeleteAll();
        InsertOnly.DeleteAll();
        ModifyOnly.DeleteAll();
        Commit();
    end;
}
