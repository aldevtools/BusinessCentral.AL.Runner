// Neighbors of the SQL counter rule: ReadPermission of a database record in a Global Triggers setup ask, by code of the app
// under test, keeps the record method clean (al-vm sqlcount.rs `SqlCounters::leave`). Each test inserts into a table of its
// own, so its first Insert asks the setup and runs the bound subscriber.
table 50100 "NB SQ Probe" { DataClassification = CustomerContent; fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; Id) { Clustered = true; } } }
table 50101 "NB SQ T ReadPerm" { DataClassification = CustomerContent; fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; Id) { Clustered = true; } } }
table 50102 "NB SQ T WritePerm" { DataClassification = CustomerContent; fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; Id) { Clustered = true; } } }
table 50103 "NB SQ T Read" { DataClassification = CustomerContent; fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; Id) { Clustered = true; } } }
table 50104 "NB SQ T DbEvent" { DataClassification = CustomerContent; fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; Id) { Clustered = true; } } }
table 50105 "NB SQ T Mask" { DataClassification = CustomerContent; fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; Id) { Clustered = true; } } }
table 50106 "NB SQ T Plain" { DataClassification = CustomerContent; fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; Id) { Clustered = true; } } }

// The pinned shape: ReadPermission in the setup ask (XApp A asks it from Base Application's GlobalTriggerManagement, which
// a neighbor app cannot load; here a subscriber of the platform's ask).
codeunit 50110 "NB SQ Sub ReadPerm"
{
    EventSubscriberInstance = Manual;
    var
        Seen: Boolean;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Probe: Record "NB SQ Probe";
    begin
        Seen := Probe.ReadPermission();
    end;
}

// Neighbor: WritePermission in the setup ask (not measured).
codeunit 50111 "NB SQ Sub WritePerm"
{
    EventSubscriberInstance = Manual;
    var
        Seen: Boolean;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Probe: Record "NB SQ Probe";
    begin
        Seen := Probe.WritePermission();
    end;
}

// Neighbor: a read of a table of the app under test in the setup ask.
codeunit 50112 "NB SQ Sub Read"
{
    EventSubscriberInstance = Manual;
    var
        Seen: Boolean;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Probe: Record "NB SQ Probe";
    begin
        Seen := Probe.IsEmpty();
    end;
}

// Neighbor: ReadPermission in a database event (OnDatabaseInsert), not in the setup ask.
codeunit 50113 "NB SQ Sub DbEvent"
{
    EventSubscriberInstance = Manual;
    var
        Seen: Boolean;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId = Database::"NB SQ T DbEvent" then
            OnDatabaseInsert := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure DbInsert(RecRef: RecordRef)
    var
        Probe: Record "NB SQ Probe";
    begin
        Seen := Probe.ReadPermission();
    end;
}

// Neighbor: ReadPermission in the trigger mask ask (GetGlobalTableTriggerMask), the other muted setup event.
codeunit 50114 "NB SQ Sub Mask"
{
    EventSubscriberInstance = Manual;
    var
        Seen: Boolean;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetGlobalTableTriggerMask', '', false, false)]
    local procedure Mask(TableID: Integer; var TableTriggerMask: Integer)
    var
        Probe: Record "NB SQ Probe";
    begin
        Seen := Probe.ReadPermission();
    end;
}

// Every table's first write asks the setup (a static subscriber that answers nothing, like SbiFixtures.al:461-472).
codeunit 50116 "NB SQ Static Setup"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
    end;
}
