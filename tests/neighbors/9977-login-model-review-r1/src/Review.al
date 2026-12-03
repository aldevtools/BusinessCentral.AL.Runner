// Review round 1 of the setup-ask cells (al-vm setup_ask_cells.rs): an app with a subscriber of GetGlobalTableTriggerMask
// and of OnDatabaseInsert. Corpus PR 1869 has neither, so every shape here keeps main's answer; each test asserts it.
table 52800 "NR MaskBoom" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 52801 "NR OnBoom" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 52802 "NR Target" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 52803 "NR EvLog" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }

codeunit 52810 "NR Counts"
{
    SingleInstance = true;

    var
        Counts: Dictionary of [Text, Integer];

    procedure Note(Key: Text)
    var
        N: Integer;
    begin
        if Counts.Get(Key, N) then;
        Counts.Set(Key, N + 1);
    end;

    procedure Count(Key: Text) N: Integer
    begin
        if Counts.Get(Key, N) then;
    end;
}

codeunit 52811 "NR Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetGlobalTableTriggerMask', '', false, false)]
    local procedure OnMask(TableID: Integer; var TableTriggerMask: Integer)
    var
        Counts: Codeunit "NR Counts";
    begin
        Counts.Note(StrSubstNo('mask %1', TableID));
        if TableID = Database::"NR MaskBoom" then
            Error('NR mask failed for %1', TableID);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure OnAskEventOn(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Log: Record "NR EvLog";
    begin
        if TableId in [Database::"NR OnBoom", Database::"NR EvLog"] then
            OnDatabaseInsert := true;
        if TableId = Database::"NR Target" then begin
            Log."No." := 1;
            Log.Insert();
        end;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure OnAskFails(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId = Database::"NR OnBoom" then
            Error('NR ask failed for %1', TableId);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure OnDbInsert(RecRef: RecordRef)
    var
        Counts: Codeunit "NR Counts";
    begin
        Counts.Note(StrSubstNo('insert %1', RecRef.Number));
    end;
}

codeunit 52820 "NR Ask Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure FailingMaskAsk_ThenInsert()
    var
        Boom: Record "NR MaskBoom";
        Counts: Codeunit "NR Counts";
    begin
        Boom."No." := 1;
        asserterror Boom.Insert();
        Boom."No." := 2;
        asserterror Boom.Insert();
        if Counts.Count(StrSubstNo('mask %1', Database::"NR MaskBoom")) <> 2 then
            Error('mask asks: %1', Counts.Count(StrSubstNo('mask %1', Database::"NR MaskBoom")));
    end;

    [Test]
    procedure FailingAsk_EventOnBefore()
    var
        Boom: Record "NR OnBoom";
        Counts: Codeunit "NR Counts";
    begin
        Boom."No." := 1;
        asserterror Boom.Insert();
        Boom."No." := 2;
        asserterror Boom.Insert();
        if Counts.Count(StrSubstNo('insert %1', Database::"NR OnBoom")) <> 0 then
            Error('events: %1', Counts.Count(StrSubstNo('insert %1', Database::"NR OnBoom")));
    end;

    [Test]
    procedure InsertInsideAsk_EventOnForLog()
    var
        Target: Record "NR Target";
        Counts: Codeunit "NR Counts";
    begin
        Target."No." := 1;
        Target.Insert();
        if Counts.Count(StrSubstNo('insert %1', Database::"NR EvLog")) <> 1 then
            Error('log events: %1', Counts.Count(StrSubstNo('insert %1', Database::"NR EvLog")));
    end;
}
